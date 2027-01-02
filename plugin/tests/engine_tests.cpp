// Tests of the engine core (src/core/Engine.h): the pool math against the
// formulas the scripts ran before 3.0.0, written out here the way the Papyrus
// read, and the job queue's promises under scripted and random use.

#include "core/Engine.h"

#include <algorithm>
#include <cmath>
#include <functional>
#include <map>
#include <memory>
#include <random>
#include <set>
#include <string>
#include <string_view>
#include <vector>

using namespace Core;

using CheckFn = std::function<void(bool, std::string_view, std::string_view)>;

namespace
{
	bool Near(float a_left, float a_right, float a_slack = 1e-5f)
	{
		return std::fabs(a_left - a_right) <= a_slack;
	}

	// ---- the 1.0.7 Papyrus, line for line -------------------------------------------

	// sr_inflateThread.Inflate() up to the ramp, without a belt
	void OldInflate(Pools& p, bool isVag, bool isAnal, bool isOral, float cum, float now, float max, float oralMax)
	{
		if (cum == 0.0f) {
			return;
		}
		float vag = p.vag, anal = p.anal, oral = p.oral;
		const float maxInflation = max * 1.2f;
		float       oralAmount = 0.0f;
		if (isOral) {
			if (isAnal && isVag) {
				oralAmount = cum / 3;
				cum = cum - oralAmount;
			} else if (isAnal || isVag) {
				oralAmount = cum / 2;
				cum = cum - oralAmount;
			} else {
				oralAmount = cum;
			}
			oralAmount = oralAmount * 0.75f;
		}
		if (isAnal && isVag) {
			cum /= 2;
		}
		float analToOral = 0.0f;
		if (isAnal) {
			anal += cum;
			if ((anal + vag) > maxInflation) {
				analToOral = (anal + vag) - maxInflation;
				anal = maxInflation - vag;
			}
			p.lastAnal = now;
			p.anal = anal;
		}
		if (isVag) {
			vag += cum;
			if ((anal + vag) > maxInflation) {
				vag = maxInflation - anal;
			}
			p.lastVag = now;
			p.vag = vag;
		}
		if (isOral || analToOral > 0) {
			if (isOral) {
				oral += oralAmount;
			}
			oral += analToOral;
			if (oral > oralMax) {
				p.overflow += oral - oralMax;
				oral = oralMax;
			}
			p.lastOral = now;
			p.oral = oral;
		}
	}

	// The Debug page sets one hole by hand
	void SetByHand(const CheckFn& Check)
	{
		constexpr float max = 6.0f;
		constexpr float oralMax = 2.0f;
		const auto near = [](float a, float b) { return a - b < 0.001f && b - a < 0.001f; };

		Pools p;
		bool  burst = SetPool(p, 1, 3.0f, 10.0f, max, oralMax);
		Check(!burst && near(p.vag, 3.0f) && near(p.shown, 3.0f) && p.lastVag == 10.0f && p.checked == 10.0f && p.anal == 0.0f && p.oral == 0.0f,
			"set by hand: an empty hole takes the amount and its timer starts", "");
		burst = SetPool(p, 1, 1.0f, 11.0f, max, oralMax);
		Check(!burst && near(p.vag, 1.0f) && near(p.shown, 1.0f) && p.lastVag == 10.0f && p.checked == 10.0f, "set by hand: less in it leaves the timer alone", "");
		burst = SetPool(p, 2, 50.0f, 12.0f, max, oralMax);
		Check(burst && near(p.anal, 6.2f) && near(p.shown, 7.2f) && p.lastAnal == 12.0f, "set by hand: both belly holes share the burst zone", "");
		burst = SetPool(p, 3, 50.0f, 13.0f, max, oralMax);
		Check(burst && near(p.oral, oralMax) && p.overflow == 0.0f && p.lastOral == 13.0f, "set by hand: the stomach takes what it holds and nothing waits", "");
		SetPool(p, 2, 0.0f, 14.0f, max, oralMax);
		SetPool(p, 3, 0.05f, 14.0f, max, oralMax);
		burst = SetPool(p, 1, 0.0f, 14.0f, max, oralMax);
		Check(!burst && p.Empty() && p.lastVag == 0.0f && p.lastAnal == 0.0f && p.lastOral == 0.0f, "set by hand: 0, or next to nothing, empties a hole and stops its timer", "");
		p = Pools{};
		p.anal = 9.0f;  // the pool size was lowered under what she holds
		SetPool(p, 1, 1.0f, 15.0f, max, oralMax);
		Check(p.vag == 0.0f && p.anal == 9.0f, "set by hand: no room leaves the hole empty, never below 0", "");
	}

	// sr_inflateQuest.FillGap
	float OldFillGap(const Pools& p, int h, float targetLevel, float max, float oralMax)
	{
		float current = p.oral;
		float limit = oralMax - 0.01f;
		if (h == 1) {
			current = p.vag;
			limit = max * 1.2f - p.anal;
		} else if (h == 2) {
			current = p.anal;
			limit = max * 1.2f - p.vag;
		}
		float full = max - p.vag - p.anal - p.oral + current - 0.01f;
		if (full > limit) {
			full = limit;
		}
		if (targetLevel <= 0.0f) {
			targetLevel = full;
		} else if (targetLevel > limit) {
			targetLevel = limit;
		}
		float amount = targetLevel - current;
		if (h == 3) {
			amount /= 0.75f;
		}
		return amount;
	}

	// sr_inflateQuest.DigestOral
	void OldDigest(Pools& p, float rate, float ratio, float now, float max)
	{
		float oral = p.oral;
		if (oral <= 0.0f) {
			return;
		}
		float digest = rate;
		if (digest > oral) {
			digest = oral;
		}
		float       toAnal = digest * ratio;
		const float absorbed = digest - toAnal;
		float       room = max - p.anal - p.vag;
		if (room < 0.0f) {
			room = 0.0f;
		}
		if (toAnal > room) {
			toAnal = room;
		}
		if (toAnal > 0.0f) {
			p.anal += toAnal;
			p.shown = p.anal + p.vag;
			if (p.lastAnal <= 0.0f) {
				p.lastAnal = now;
			}
		}
		const float removed = absorbed + toAnal;
		if (removed > 0.0f) {
			const float left = oral - removed;
			if (left < 0.1f) {
				p.oral = 0.0f;
				p.lastOral = 0.0f;
			} else {
				p.oral = left;
			}
		}
	}

	// sr_inflateQuest.GetDeflateChance, from GetInflationPercentage (0 to 100)
	int OldDeflateChance(float inflation, float max)
	{
		int chance = static_cast<int>(inflation / max * 100.0f + 0.5f);
		chance += 33;
		if (chance > 90) {
			chance = 90;
		}
		return chance;
	}

	// sr_inflateQuest.GetOralDeflateChance, from GetOralPercentage, which is a share (0 to 1)
	int OldOralDeflateChance(float oral, float max)
	{
		int chance = static_cast<int>(oral / max + 0.5f);
		chance += 33;
		if (chance > 90) {
			chance = 90;
		}
		return chance;
	}

	bool SamePools(const Pools& a, const Pools& b)
	{
		return a.vag == b.vag && a.anal == b.anal && a.oral == b.oral && a.overflow == b.overflow &&
		       a.lastVag == b.lastVag && a.lastAnal == b.lastAnal && a.lastOral == b.lastOral && a.shown == b.shown;
	}

	std::string Show(const Pools& p)
	{
		return "v " + std::to_string(p.vag) + " a " + std::to_string(p.anal) + " o " + std::to_string(p.oral) +
		       " over " + std::to_string(p.overflow) + " shown " + std::to_string(p.shown);
	}

	void PoolMath(const CheckFn& Check)
	{
		const float max = 6.0f, oralMax = 3.0f, cap = max * kBurstMult;

		// a plain vaginal fill
		{
			Pools p;
			const auto r = Fill(p, kVaginal, 2.0f, 0, 10.0f, max, oralMax);
			Check(r.changed && p.vag == 2.0f && p.anal == 0.0f && p.oral == 0.0f, "vaginal fill lands in the vaginal pool", Show(p));
			Check(p.lastVag == 10.0f && p.lastAnal == 0.0f, "only the filled hole's timer starts", "");
			Check(p.shown == 0.0f && r.target == 2.0f && !r.bursting, "the drawn belly waits for the ramp", "");
			Check(!CommitFill(p, r.target, max) && p.shown == 2.0f, "commit moves the drawn belly up", "");
		}
		// all three holes: a third up, the rest halved
		{
			Pools p;
			Fill(p, kVaginal | kAnal | kOral, 3.0f, 0, 1.0f, max, oralMax);
			Check(Near(p.vag, 1.0f) && Near(p.anal, 1.0f) && Near(p.oral, 0.75f), "a fill of all three holes is split in thirds", Show(p));
		}
		// anal past the burst zone backs up into the mouth, and past that into the overflow
		{
			Pools p;
			p.vag = 3.0f;
			p.anal = 4.0f;
			const auto r = Fill(p, kAnal, 2.0f, 0, 1.0f, max, oralMax);
			Check(Near(p.anal, cap - 3.0f) && Near(p.oral, 3.0f + 4.0f + 2.0f - cap), "anal cum past the burst zone backs up", Show(p));
			Check(r.bursting && Near(r.target, cap), "that belly is bursting", "");
			Pools q;
			q.vag = 3.0f;
			q.anal = 4.0f;
			q.oral = 2.5f;
			Fill(q, kAnal, 4.0f, 0, 1.0f, max, oralMax);
			Check(q.oral == oralMax && Near(q.overflow, 2.5f + (3.0f + 8.0f - cap) - oralMax), "what the mouth cannot hold waits as overflow", Show(q));
		}
		// with an open end, what one pool cannot hold leaves by the other one
		{
			Pools p;
			p.oral = 2.5f;
			p.anal = 1.0f;
			auto r = Fill(p, kOral, 4.0f, 0, 1.0f, max, oralMax, kAnal | kOral);
			Check(p.oral == oralMax && p.overflow == 0.0f && p.anal == 1.0f, "a full stomach keeps its limit and queues nothing", Show(p));
			Check(Near(r.outAnus, 2.5f + 4.0f * kOralKept - oralMax) && r.outMouth == 0.0f, "the oral excess leaves by the anus", std::to_string(r.outAnus));
			Pools q;
			q.vag = 3.0f;
			q.anal = 4.0f;
			q.oral = 0.5f;
			r = Fill(q, kAnal, 2.0f, 0, 1.0f, max, oralMax, kAnal | kOral);
			Check(Near(q.anal, cap - 3.0f) && q.oral == 0.5f && q.lastOral == 0.0f && r.changed, "a full belly leaves the oral pool alone", Show(q));
			Check(Near(r.outMouth, 9.0f - cap) && r.outAnus == 0.0f, "the anal excess leaves by the mouth", std::to_string(r.outMouth));
			Pools plugged;
			plugged.oral = 2.5f;
			r = Fill(plugged, kOral, 4.0f, 0, 1.0f, max, oralMax, kOral);
			Check(r.outAnus == 0.0f && Near(plugged.overflow, 2.5f + 4.0f * kOralKept - oralMax), "a plugged anus: it waits, as before", Show(plugged));
			Pools gagged;
			gagged.anal = cap;
			r = Fill(gagged, kAnal, 1.0f, 0, 1.0f, max, oralMax, kAnal);
			Check(r.outMouth == 0.0f && Near(gagged.oral, 1.0f), "a gagged mouth: it backs up, as before", Show(gagged));
			Pools room;
			r = Fill(room, kVaginal | kAnal | kOral, 3.0f, 0, 1.0f, max, oralMax, kAnal | kOral);
			Check(r.outAnus == 0.0f && r.outMouth == 0.0f, "nothing leaves while there is room", "");
		}
		// a vaginal fill at the cap is cut off, not moved
		{
			Pools p;
			p.anal = 5.0f;
			Fill(p, kVaginal, 5.0f, 0, 1.0f, max, oralMax);
			Check(Near(p.vag, cap - 5.0f) && p.oral == 0.0f && p.overflow == 0.0f, "vaginal cum past the burst zone is lost", Show(p));
		}
		// belts
		{
			Pools p;
			auto  r = Fill(p, kAnal, 2.0f, kAnal, 1.0f, max, oralMax);
			Check(!r.changed && p.Empty() && p.lastAnal == 0.0f, "a belted hole takes nothing", Show(p));
			r = Fill(p, kVaginal | kAnal, 2.0f, kVaginal, 1.0f, max, oralMax);
			Check(r.changed && Near(p.anal, 1.0f) && p.vag == 0.0f, "the open hole still takes its half", Show(p));
			Pools q;
			r = Fill(q, kVaginal | kAnal | kOral, 3.0f, kVaginal | kAnal, 1.0f, max, oralMax);
			Check(r.changed && q.vag == 0.0f && q.anal == 0.0f && Near(q.oral, 0.75f), "fully belted, the oral share still lands", Show(q));
			Pools z;
			r = Fill(z, kVaginal, 0.0f, 0, 1.0f, max, oralMax);
			Check(!r.changed && z.Empty(), "a fill of nothing changes nothing", "");
		}
		// the pool size was lowered under what she holds: nothing goes negative
		{
			Pools p;
			p.vag = 9.0f;
			p.anal = 1.0f;
			Fill(p, kAnal, 1.0f, 0, 1.0f, max, oralMax);
			Check(p.anal == 0.0f && p.vag == 9.0f && p.oral >= 0.0f, "an over-full belly never drives a pool below zero", Show(p));
			Pools q;
			q.anal = 9.0f;
			Fill(q, kVaginal, 1.0f, 0, 1.0f, max, oralMax);
			Check(q.vag == 0.0f, "the same for the vaginal pool", Show(q));
		}

		// against the old script over random states inside the limits
		std::mt19937                          rng{ 20261224 };
		std::uniform_real_distribution<float> unit{ 0.0f, 1.0f };
		int                                   mismatches = 0;
		int                                   lost = 0;
		std::string                           first;
		for (int i = 0; i < 20000; ++i) {
			Pools p;
			p.vag = unit(rng) * cap;
			p.anal = unit(rng) * (cap - p.vag);
			p.oral = unit(rng) * oralMax;
			p.overflow = unit(rng) < 0.2f ? unit(rng) : 0.0f;
			p.shown = p.vag + p.anal;
			const int   mask = 1 + static_cast<int>(unit(rng) * 6.999f);
			const float amount = unit(rng) < 0.05f ? 0.0f : unit(rng) * 10.0f;
			const float now = 1.0f + unit(rng) * 100.0f;
			Pools       old = p;
			Pools       open = p;
			OldInflate(old, mask & kVaginal, mask & kAnal, mask & kOral, amount, now, max, oralMax);
			Fill(p, mask, amount, 0, now, max, oralMax);
			// open ends change where the excess goes, never how much there is
			const auto spilled = Fill(open, mask, amount, 0, now, max, oralMax, kAnal | kOral);
			const auto all = [](const Pools& a) { return a.vag + a.anal + a.oral + a.overflow; };
			if (std::abs(all(open) + spilled.outAnus + spilled.outMouth - all(p)) > 1e-3f || spilled.outAnus < 0.0f || spilled.outMouth < 0.0f || open.oral > oralMax) {
				++lost;
			}
			if (!SamePools(p, old)) {
				if (mismatches++ == 0) {
					first = "mask " + std::to_string(mask) + " amount " + std::to_string(amount) + ": " + Show(p) + " / old " + Show(old);
				}
			}
			const bool inside = p.vag >= 0.0f && p.anal >= 0.0f && p.oral >= 0.0f && p.overflow >= 0.0f &&
			                    p.vag + p.anal <= cap + 1e-4f && p.oral <= oralMax;
			if (!inside && mismatches++ == 0) {
				first = "outside the limits: " + Show(p);
			}
		}
		Check(mismatches == 0, "20000 random fills match the old script and stay inside the limits", first);
		Check(lost == 0, "the same fills with open ends lose nothing and add nothing", std::to_string(lost));

		// draining
		{
			Pools p;
			p.vag = 1.0f;
			p.anal = 2.0f;
			p.oral = 1.0f;
			p.shown = 3.0f;
			p.lastVag = p.lastAnal = p.lastOral = 5.0f;
			Check(!Drain(p, 2, 0.6f) && Near(p.anal, 1.4f) && Near(p.shown, 2.4f) && p.lastAnal == 5.0f, "an anal drain takes its amount", Show(p));
			Check(Drain(p, 1, 0.95f) && p.vag == 0.0f && p.lastVag == 0.0f && Near(p.shown, 1.4f), "under 0.1 the pool is empty and its timer stops", Show(p));
			Check(!Drain(p, 3, 0.4f) && Near(p.oral, 0.6f) && Near(p.shown, 1.4f), "an oral drain leaves the drawn belly alone", Show(p));
			Check(Drain(p, 2, 50.0f) && p.anal == 0.0f && p.shown == 0.0f, "the last belly pool empties the drawn belly", Show(p));
			Check(Drain(p, 3, 50.0f) && p.Empty(), "all three out: she holds nothing", Show(p));
		}

		// what a meter shows while an expulsion runs
		{
			Pools p;
			p.vag = 1.0f;
			p.anal = 2.0f;
			p.oral = 1.0f;
			p.shown = 3.0f;
			const auto same = [](const Pools& a_left, const Pools& a_right) {
				return a_left.vag == a_right.vag && a_left.anal == a_right.anal && a_left.oral == a_right.oral && a_left.shown == a_right.shown;
			};
			Check(same(Metered(p, 0, 0.5f), p) && same(Metered(p, 2, 0.0f), p) && same(Metered(p, 4, 0.5f), p), "nothing leaving: a meter shows the pools", "");
			const Pools anal = Metered(p, 2, 0.5f);
			Check(Near(anal.anal, 1.5f) && anal.vag == 1.0f && anal.oral == 1.0f && Near(anal.shown, 2.5f), "half a unit out of the anus so far: the pool and the belly read less by it", Show(anal));
			const Pools oral = Metered(p, 3, 0.4f);
			Check(Near(oral.oral, 0.6f) && oral.shown == 3.0f && oral.vag == 1.0f && oral.anal == 2.0f, "cum leaving the mouth does not move the belly", Show(oral));
			const Pools all = Metered(p, 1, 9.0f);
			Check(all.vag == 0.0f && Near(all.shown, 2.0f), "a meter never reads below empty", Show(all));
			Pools burst = p;
			burst.anal = 9.0f;
			burst.shown = 8.0f;
			const Pools zone = Metered(burst, 2, 1.0f);
			Check(Near(zone.anal, 8.0f) && zone.shown == 8.0f, "in the burst zone the belly only moves once the pools are below it", Show(zone));
			Check(p.vag == 1.0f && p.anal == 2.0f && p.oral == 1.0f && p.shown == 3.0f, "reading a meter changes no pool", Show(p));

			PoolStore store;
			store.Set(7, p);
			const std::uint32_t seq = store.Seq(7);
			store.SetLeaving(7, 2, 0.5f);
			Check(Near(store.Meter(7).anal, 1.5f) && same(store.Get(7), p) && store.Seq(7) == seq, "in the store: the meter falls, the pools and their counter stay", Show(store.Meter(7)));
			store.SetLeaving(7, 1, 0.25f);
			Check(Near(store.Meter(7).vag, 0.75f) && store.Meter(7).anal == 2.0f, "one hole at a time: the last one said counts", Show(store.Meter(7)));
			store.SetLeaving(7, 0, 0.0f);
			Check(same(store.Meter(7), p), "ended: the meter is the pool again", Show(store.Meter(7)));
			store.SetLeaving(7, 2, 0.5f);
			store.Reset(7);
			store.Set(7, p);
			Check(same(store.Meter(7), p), "a reset ends it", Show(store.Meter(7)));
			store.SetLeaving(8, 1, 0.5f);
			store.Set(8, p);
			Check(same(store.Meter(8), p), "nothing leaves an actor who holds nothing", Show(store.Meter(8)));
			store.SetLeaving(7, 2, 0.5f);
			store.Change(7, [](Pools& a_pools) { Drain(a_pools, 1, 50.0f); Drain(a_pools, 2, 50.0f); Drain(a_pools, 3, 50.0f); });
			store.Set(7, p);
			Check(same(store.Meter(7), p), "emptied: what was leaving is forgotten with her", Show(store.Meter(7)));
			store.SetLeaving(7, 2, 0.5f);
			std::vector<std::uint8_t> bytes;
			store.Save(bytes);
			PoolStore loaded;
			Check(loaded.Load(bytes, nullptr) && same(loaded.Meter(7), p), "it is not saved", Show(loaded.Meter(7)));
			Check(store.Load(bytes, nullptr) && same(store.Meter(7), p), "and a load ends it", Show(store.Meter(7)));
		}

		// the overflow at scene end
		{
			Pools p;
			p.vag = 2.0f;
			p.anal = 1.0f;
			p.overflow = 1.5f;
			auto r = ResolveOverflow(p, 7.0f, max);
			Check(Near(r.pending, 1.5f) && Near(r.moved, 1.5f) && Near(p.anal, 2.5f) && Near(p.shown, 4.5f) && p.lastAnal == 7.0f && p.overflow == 0.0f,
				"overflow moves down into the anal pool", Show(p));
			p.overflow = 9.0f;
			r = ResolveOverflow(p, 8.0f, max);
			Check(Near(r.moved, cap - 4.5f) && Near(p.anal + p.vag, cap) && p.overflow == 0.0f, "only as much as the burst zone has room for", Show(p));
			p.overflow = 1.0f;
			r = ResolveOverflow(p, 9.0f, max);
			Check(r.moved == 0.0f && Near(r.pending, 1.0f) && p.overflow == 0.0f && p.lastAnal == 8.0f, "a full belly loses the overflow", Show(p));
			r = ResolveOverflow(p, 9.0f, max);
			Check(r.pending == 0.0f && r.moved == 0.0f, "nothing waiting, nothing done", "");
		}

		// digestion and the fill gap against the old script
		int         digestMismatch = 0, gapMismatch = 0;
		std::string firstDigest, firstGap;
		for (int i = 0; i < 20000; ++i) {
			Pools p;
			p.vag = unit(rng) * cap;
			p.anal = unit(rng) * (cap - p.vag);
			p.oral = unit(rng) < 0.1f ? 0.0f : unit(rng) * oralMax;
			p.shown = p.vag + p.anal;
			p.lastAnal = unit(rng) < 0.5f ? 0.0f : 3.0f;
			p.lastOral = 2.0f;
			const float rate = unit(rng) * 1.5f, ratio = unit(rng), now = 50.0f;
			Pools       old = p;
			OldDigest(old, rate, ratio, now, max);
			Digest(p, rate, ratio, now, max);
			if (!SamePools(p, old) && digestMismatch++ == 0) {
				firstDigest = Show(p) + " / old " + Show(old);
			}
			const int   hole = 1 + i % 3;
			const float target = unit(rng) < 0.3f ? -1.0f : unit(rng) * 9.0f;
			const float gap = FillGap(old, hole, target, max, oralMax);
			if (gap != OldFillGap(old, hole, target, max, oralMax) && gapMismatch++ == 0) {
				firstGap = "hole " + std::to_string(hole) + " target " + std::to_string(target);
			}
		}
		Check(digestMismatch == 0, "20000 random digestion steps match the old script", firstDigest);
		Check(gapMismatch == 0, "20000 random fill gaps match the old script", firstGap);
		{
			Pools p;
			p.oral = 1.0f;
			p.vag = 3.5f;
			p.anal = 2.5f;  // the belly pools are at the pool size: no room
			p.lastOral = 1.0f;
			const auto r = Digest(p, 0.4f, 1.0f, 9.0f, max);
			Check(r.done && r.toAnal == 0.0f && r.removed == 0.0f && p.oral == 1.0f, "with the gut full and nothing absorbed, digestion stalls", Show(p));
			// a fill to "full" then a fill of the gap must not burst
			Pools q;
			q.anal = 2.0f;
			q.oral = 1.0f;
			const float gap = FillGap(q, 1, -1.0f, max, oralMax);
			const auto  f = Fill(q, kVaginal, gap, 0, 1.0f, max, oralMax);
			Check(gap > 0.0f && !f.bursting && Near(q.vag + q.anal + q.oral, max - 0.01f, 1e-4f), "a fill to full stops just short of bursting", Show(q));
		}
	}

	// rolls handed out in order, 99 after they run out (99 fails every chance)
	std::function<int()> Rolls(std::vector<int> a_rolls, int* a_used = nullptr)
	{
		auto state = std::make_shared<std::pair<std::vector<int>, std::size_t>>(std::move(a_rolls), 0);
		return [state, a_used]() {
			if (a_used) {
				++*a_used;
			}
			return state->second < state->first.size() ? state->first[state->second++] : 99;
		};
	}

	void Tick(const CheckFn& Check)
	{
		TickRules rules;
		rules.minHours = 6.0f;
		rules.poolMax = 6.0f;
		rules.oralMax = 3.0f;

		Pools p;
		p.vag = 3.0f;
		p.shown = 3.0f;
		p.lastVag = 10.0f;

		Check(PlanTick(p, 0, 10.0f + 5.0f / 24.0f, rules, Rolls({ 0 })) == 0, "nothing leaves before the minimum time", "");
		// 3 of 6 held = 50 percent + 33 = a chance of 83
		Check(PlanTick(p, 0, 11.0f, rules, Rolls({ 82 })) == (kTickFertility | kTickExpelVag), "due and the roll passes: expelled", "");
		Check(PlanTick(p, 0, 11.0f, rules, Rolls({ 83 })) == kTickFertility, "due and the roll fails: only the fertility chance", "");
		Check(PlanTick(p, 1, 11.0f, rules, Rolls({ 0, 24 })) == (kTickFertility | kTickPluggedVag), "plugged: the notice instead", "");
		Check(PlanTick(p, 3, 11.0f, rules, Rolls({ 0, 25 })) == kTickFertility, "plugged and the notice roll fails: silence", "");
		Check(PlanTick(p, 2, 11.0f, rules, Rolls({ 0 })) == (kTickFertility | kTickExpelVag), "an anal plug does not hold vaginal cum", "");

		rules.noDeflation = true;
		Check(PlanTick(p, 0, 11.0f, rules, Rolls({ 0 })) == kTickFertility, "no deflation and no absorbing: it stays", "");
		rules.absorb = true;
		int used = 0;
		Check(PlanTick(p, 0, 10.0f, rules, Rolls({}, &used)) == (kTickFertility | kTickAbsorbVag) && used == 0,
			"absorbing needs neither the minimum time nor a roll", "");
		rules.noDeflation = false;  // absorb alone is not absorb mode
		Check(PlanTick(p, 0, 10.0f, rules, Rolls({ 0 })) == 0, "absorb without no-deflation changes nothing", "");
		rules.absorb = false;

		// both belly pools due: one of them, by a coin
		p.anal = 2.0f;
		p.shown = 5.0f;
		p.lastAnal = 10.0f;
		Check(PlanTick(p, 0, 11.0f, rules, Rolls({ 49, 0 })) == (kTickFertility | kTickExpelVag), "both due, the coin picks the vaginal pool", "");
		Check(PlanTick(p, 0, 11.0f, rules, Rolls({ 50, 0 })) == kTickExpelAnal, "or the anal pool", "");
		Check(PlanTick(p, 2, 11.0f, rules, Rolls({ 50, 0 })) == (kTickFertility | kTickExpelVag), "an anal plug sends the turn to the vaginal pool", "");

		// the mouth waits behind the belly unless it digests
		p.oral = 1.0f;
		p.lastOral = 10.0f;
		Check((PlanTick(p, 0, 11.0f, rules, Rolls({ 0, 0, 0 })) & (kTickExpelOral | kTickDigestOral)) == 0, "the mouth waits while a belly pool is due", "");
		rules.digest = true;
		Check(PlanTick(p, 0, 11.0f, rules, Rolls({ 0, 0, 0 })) == (kTickFertility | kTickExpelVag | kTickDigestOral), "digestion does not wait", "");
		rules.digest = false;
		Pools o;
		o.oral = 1.5f;
		o.lastOral = 10.0f;
		Check(PlanTick(o, 0, 11.0f, rules, Rolls({ 33 })) == kTickExpelOral && PlanTick(o, 0, 11.0f, rules, Rolls({ 34 })) == 0,
			"the mouth alone: thrown up, at a flat third however full it is", "");
		rules.noDeflation = true;
		rules.absorb = true;
		Check(PlanTick(o, 0, 11.0f, rules, Rolls({ 0 })) == 0, "absorbing never takes the mouth pool", "");
		rules.digest = true;
		Check(PlanTick(o, 0, 11.0f, rules, Rolls({ 0 })) == kTickDigestOral, "digestion works with no deflation too", "");

		// a full belly is capped at 90
		Pools full;
		full.vag = 7.0f;
		full.shown = 7.0f;
		full.lastVag = 1.0f;
		TickRules plain;
		plain.poolMax = 6.0f;
		plain.oralMax = 3.0f;
		Check(PlanTick(full, 0, 11.0f, plain, Rolls({ 89 })) != kTickFertility && PlanTick(full, 0, 11.0f, plain, Rolls({ 90 })) == kTickFertility,
			"the chance never passes 90", "");

		// belly and mouth leave exactly as often as they did in the scripts
		std::mt19937                          rng{ 11 };
		std::uniform_real_distribution<float> any{ 0.0f, 1.5f };
		std::string                           wrong;
		for (int i = 0; i < 20'000 && wrong.empty(); ++i) {
			TickRules r;
			r.poolMax = 0.5f + any(rng) * 10.0f;
			r.oralMax = 0.5f + any(rng) * 5.0f;
			Pools belly;
			belly.vag = 0.01f + any(rng) * r.poolMax;
			belly.shown = belly.vag;
			belly.lastVag = 1.0f;
			Pools mouth;
			mouth.oral = 0.01f + any(rng) * r.oralMax;
			mouth.lastOral = 1.0f;
			const auto leaves = [&](const Pools& a_pools, int a_bit, int a_rolled) {
				return (PlanTick(a_pools, 0, 9.0f, r, Rolls({ a_rolled })) & a_bit) != 0;
			};
			const int chance = OldDeflateChance(belly.shown, r.poolMax);
			const int oralChance = OldOralDeflateChance(mouth.oral, r.oralMax);
			if (!leaves(belly, kTickExpelVag, chance - 1) || leaves(belly, kTickExpelVag, chance)) {
				wrong = "belly " + std::to_string(belly.shown) + " of " + std::to_string(r.poolMax) + ", expected " + std::to_string(chance);
			} else if (!leaves(mouth, kTickExpelOral, oralChance - 1) || leaves(mouth, kTickExpelOral, oralChance)) {
				wrong = "mouth " + std::to_string(mouth.oral) + " of " + std::to_string(r.oralMax) + ", expected " + std::to_string(oralChance);
			}
		}
		Check(wrong.empty(), "20000 random fills leave at the chances the scripts gave them", wrong);
	}

	void Hours(const CheckFn& Check)
	{
		const auto always = [] { return 0; };
		const auto never = [] { return 99; };

		TickRules rules;
		rules.minHours = 12.0f;
		rules.poolMax = 6.0f;
		rules.oralMax = 2.0f;
		rules.skippedHours = true;
		rules.leaveVag = 0.2f;
		rules.leaveAnal = 0.6f;
		rules.leaveOral = 0.4f;
		rules.digestRatio = 0.5f;

		Pools p;
		p.vag = 5.0f;
		p.shown = 5.0f;
		p.lastVag = 10.0f;
		p.checked = 10.0f;

		// filled, then a wait of 24 hours: hours 12 to 24 take their share
		auto plan = PlanHours(p, 0, 11.0f, rules, always);
		Check(plan.hours == 24 && plan.bits == (kTickFertility | kTickExpelVag) && Near(plan.vag, 13 * 0.2f) && plan.anal == 0.0f && plan.oral == 0.0f,
			"a wait of 24 hours takes what 13 due hours take", std::to_string(plan.hours) + " hours, " + std::to_string(plan.vag));
		plan = PlanHours(p, 0, 11.0f, rules, never);
		Check(plan.bits == kTickFertility && plan.vag == 0.0f, "every hour rolls its own dice", "");
		plan = PlanHours(p, 1, 11.0f, rules, always);
		Check(plan.bits == (kTickFertility | kTickPluggedVag) && plan.vag == 0.0f, "a plug holds it for the whole wait", "");
		rules.skippedHours = false;
		plan = PlanHours(p, 0, 11.0f, rules, always);
		Check(plan.hours == 1 && plan.bits == (kTickFertility | kTickExpelVag) && Near(plan.vag, 0.2f), "switched off, a wait is one hour", "");
		rules.skippedHours = true;

		p.checked = 0.0f;
		Check(PlanHours(p, 0, 11.0f, rules, always).hours == 1, "nobody is charged for the time before the first check", "");
		p.checked = 12.0f;
		Check(PlanHours(p, 0, 11.0f, rules, always).hours == 1, "a clock that was turned back counts as one hour", "");
		p.checked = 11.0f - 1.97f / 24.0f;
		Check(PlanHours(p, 0, 11.0f, rules, always).hours == 2, "an update that comes a little early still counts its hour", "");
		p.checked = 11.0f - 1.8f / 24.0f;
		Check(PlanHours(p, 0, 11.0f, rules, always).hours == 1, "but not most of one", "");
		p.checked = 1.0f;
		p.lastVag = 1.0f;
		plan = PlanHours(p, 1, 5'000.0f, rules, never);
		Check(plan.hours == kMaxSkippedHours, "years away are capped", std::to_string(plan.hours));

		Pools little = p;
		little.vag = little.shown = 0.5f;
		little.checked = little.lastVag = 10.0f;
		plan = PlanHours(little, 0, 12.0f, rules, always);
		Check(plan.vag >= 0.5f - kEmptyBelow && plan.vag < 0.5f + 0.2f && !(Drain(little, 1, plan.vag), little.HasCum()), "it ends when she is empty", std::to_string(plan.vag));

		// absorbing works from the first hour on
		rules.noDeflation = rules.absorb = true;
		p.vag = p.shown = 5.0f;
		p.lastVag = p.checked = 10.0f;
		plan = PlanHours(p, 0, 10.0f + 5.0f / 24.0f, rules, never);
		Check(plan.hours == 5 && Near(plan.vag, 5 * 0.2f) && (plan.bits & kTickAbsorbVag), "absorbed hour by hour", "");
		rules.noDeflation = rules.absorb = false;

		// swallowed cum digests from hour 12 on, and what it becomes has its own 12 hours
		Pools mouth;
		mouth.oral = 2.0f;
		mouth.lastOral = mouth.checked = 10.0f;
		rules.digest = true;
		plan = PlanHours(mouth, 0, 11.5f, rules, always);
		Check(plan.digestSteps == 5 && Near(plan.digestAt, 10.5f) && Near(plan.anal, 1.0f) && plan.oral == 0.0f,
			"digested during the wait, and leaking later in the same wait", std::to_string(plan.digestSteps) + " steps, anal " + std::to_string(plan.anal));
		const auto digested = DigestSteps(mouth, rules.leaveOral, rules.digestRatio, plan.digestAt, rules.poolMax, plan.digestSteps);
		Check(mouth.oral == 0.0f && Near(mouth.anal, 1.0f) && Near(digested.toAnal, 1.0f) && Near(digested.removed, 2.0f) && mouth.lastAnal == plan.digestAt,
			"all the steps at once, and the anal timer runs from the first", "");
		Check(!(Drain(mouth, 2, plan.anal), mouth.HasCum()), "and the job takes the rest", "");
		Pools stuffed;
		stuffed.vag = stuffed.shown = 6.0f;
		stuffed.oral = 2.0f;
		Check(Near(DigestSteps(stuffed, 0.4f, 1.0f, 9.0f, 6.0f, 50).removed, 0.0f) && stuffed.oral == 2.0f, "a full belly takes no digestion, however many steps", "");
		rules.digest = false;

		// the sum is what the hours take one at a time, with the same dice
		std::mt19937                          rng{ 23 };
		std::uniform_real_distribution<float> any{ 0.0f, 1.0f };
		std::string                           wrong;
		for (int i = 0; i < 5'000 && wrong.empty(); ++i) {
			TickRules r = rules;
			r.minHours = std::floor(any(rng) * 20.0f);
			r.digest = any(rng) < 0.3f;
			r.noDeflation = any(rng) < 0.3f;
			r.absorb = any(rng) < 0.5f;
			Pools start;
			start.vag = any(rng) < 0.8f ? 0.1f + any(rng) * 3.0f : 0.0f;
			start.anal = any(rng) < 0.8f ? 0.1f + any(rng) * 3.0f : 0.0f;
			start.oral = any(rng) < 0.8f ? 0.1f + any(rng) * 1.9f : 0.0f;
			start.shown = start.vag + start.anal;
			start.checked = 20.0f;
			start.lastVag = start.vag > 0.0f ? 20.0f - any(rng) : 0.0f;
			start.lastAnal = start.anal > 0.0f ? 20.0f - any(rng) : 0.0f;
			start.lastOral = start.oral > 0.0f ? 20.0f - any(rng) : 0.0f;
			const int  waited = 1 + static_cast<int>(any(rng) * 40.0f);
			const int  plugged = any(rng) < 0.7f ? 0 : 1 + static_cast<int>(any(rng) * 2.99f);
			const auto now = 20.0f + static_cast<float>(waited) / 24.0f;
			const auto seed = static_cast<unsigned>(i);

			std::mt19937 diceA{ seed };
			const auto   sum = PlanHours(start, plugged, now, r, [&] { return static_cast<int>(diceA() % 100); });

			std::mt19937 diceB{ seed };
			Pools        slow = start;
			for (int back = waited - 1; back >= 0; --back) {
				const float hour = now - static_cast<float>(back) / 24.0f;
				const int   bits = PlanTick(slow, plugged, hour, r, [&] { return static_cast<int>(diceB() % 100); });
				if (bits & kTickDigestOral) {
					Digest(slow, r.leaveOral, r.digestRatio, hour, r.poolMax);
				}
				if (bits & (kTickExpelVag | kTickAbsorbVag)) {
					Drain(slow, 1, r.leaveVag);
				}
				if (bits & (kTickExpelAnal | kTickAbsorbAnal)) {
					Drain(slow, 2, r.leaveAnal);
				}
				if (bits & kTickExpelOral) {
					Drain(slow, 3, r.leaveOral);
				}
			}

			Pools fast = start;  // what the scripts do with the plan
			DigestSteps(fast, r.leaveOral, r.digestRatio, sum.digestAt, r.poolMax, sum.digestSteps);
			if (sum.vag > 0.0f) {
				Drain(fast, 1, sum.vag);
			}
			if (sum.anal > 0.0f) {
				Drain(fast, 2, sum.anal);
			}
			if (sum.oral > 0.0f) {
				Drain(fast, 3, sum.oral);
			}
			// a belly that was nearly full backs a little of the digestion up
			const float slack = start.shown + start.oral > r.poolMax ? 1.0f : 0.11f;
			if (sum.hours != waited || !Near(fast.vag, slow.vag, slack) || !Near(fast.anal, slow.anal, slack) || !Near(fast.oral, slow.oral, slack)) {
				wrong = "case " + std::to_string(i) + ": " + std::to_string(fast.vag) + "/" + std::to_string(fast.anal) + "/" + std::to_string(fast.oral) + " and " +
				        std::to_string(slow.vag) + "/" + std::to_string(slow.anal) + "/" + std::to_string(slow.oral);
			}
		}
		Check(wrong.empty(), "5000 random waits end where the same hours end one at a time", wrong);

		// when her time starts to count
		Pools fresh;
		Fill(fresh, kVaginal, 1.0f, kVaginal, 3.0f, 6.0f, 2.0f);
		Check(fresh.checked == 0.0f, "a blocked fill starts nothing", "");
		Fill(fresh, kVaginal, 1.0f, 0, 4.0f, 6.0f, 2.0f);
		Check(fresh.checked == 4.0f, "her time counts from the first fill", "");
		Fill(fresh, kAnal, 1.0f, 0, 5.0f, 6.0f, 2.0f);
		Check(fresh.checked == 4.0f, "a second fill does not move that", "");
		Drain(fresh, 1, 5.0f);
		Drain(fresh, 2, 5.0f);
		Fill(fresh, kOral, 1.0f, 0, 9.0f, 6.0f, 2.0f);
		Check(fresh.checked == 9.0f, "after she was empty it starts again", "");
		fresh.checked = 0.0f;  // from a save that did not have it
		Fill(fresh, kVaginal, 1.0f, 0, 10.0f, 6.0f, 2.0f);
		Check(fresh.checked == 10.0f, "and in one taken over from an older save", "");

		PoolStore store;
		store.Change(7, [](Pools& q) { q.vag = 1.0f; q.checked = 10.0f; });
		const auto seq = store.Seq(7);
		store.SkipHour(7, 10.0f + 1.0f / 24.0f);
		Check(Near(store.Get(7).checked, 10.0f + 1.0f / 24.0f, 0.0001f), "a check that could not run costs its hour", "");
		store.SkipHour(7, 11.0f);
		Check(Near(store.Get(7).checked, 10.0f + 2.0f / 24.0f, 0.0001f), "but not the journey before it", "");
		store.MarkChecked(7, 11.0f);
		store.SkipHour(7, 11.01f);
		Check(store.Get(7).checked == 11.01f && store.Seq(7) == seq, "and never runs ahead; her pools count as unchanged", "");
		store.MarkChecked(8, 11.0f);
		store.SkipHour(8, 11.0f);
		Check(!store.Has(8) && !store.Knows(8), "somebody the store does not know stays unknown", "");

		std::vector<std::uint8_t> now;
		store.Save(now);
		PoolStore loaded;
		Check(loaded.Load(now, nullptr) && loaded.Get(7).checked == 11.01f, "the time of the last check is saved", "");
		// version 1: one actor of eight values, one emptied
		std::vector<std::uint8_t> old;
		const auto                put = [&](const auto& a_value) {
			const auto* bytes = reinterpret_cast<const std::uint8_t*>(&a_value);
			old.insert(old.end(), bytes, bytes + sizeof(a_value));
		};
		put(std::uint32_t{ 1 });
		put(std::uint32_t{ 0x14 });
		for (const float value : { 4.0f, 1.0f, 0.5f, 5.0f, 0.59f, 0.58f, 0.57f, 0.25f }) {
			put(value);
		}
		put(std::uint32_t{ 1 });
		put(std::uint32_t{ 0x99 });
		const bool  read = loaded.Load(old, nullptr, 1);
		const Pools before = loaded.Get(0x14);
		Check(read && before.vag == 120.0f && before.lastOral == 0.57f && before.overflow == 7.5f && before.checked == 0.0f && loaded.Emptied() == (std::vector<ActorId>{ 0x99 }),
			"a save from the first build still loads, in millilitres, with no time to make up for", Show(before));
	}

	// the store holds millilitres, the math counts in steps of belly
	void Units(const CheckFn& Check)
	{
		Pools p;
		p.vag = 60.0f;
		p.anal = 45.0f;
		p.oral = 15.0f;
		p.shown = 105.0f;
		p.overflow = 3.0f;
		p.lastVag = 2.5f;
		p.lastAnal = 2.25f;
		p.lastOral = 2.125f;
		p.checked = 3.0f;
		const Pools steps = Divided(p, 30.0f);
		Check(steps.vag == 2.0f && steps.anal == 1.5f && steps.oral == 0.5f && steps.shown == 3.5f && steps.overflow == 0.1f, "millilitres count as steps of belly", Show(steps));
		Check(steps.lastVag == 2.5f && steps.lastAnal == 2.25f && steps.lastOral == 2.125f && steps.checked == 3.0f, "a time is no amount", "");
		const Pools back = Scaled(steps, 30.0f);
		Check(back.vag == 60.0f && back.anal == 45.0f && back.oral == 15.0f && back.shown == 105.0f && back.overflow == 3.0f && back.lastOral == 2.125f, "and steps as millilitres again",
			Show(back));

		// a change made in steps: what it did not touch keeps its millilitres to the bit
		Pools odd;
		odd.vag = 7.3f;
		odd.anal = 11.1f;
		odd.oral = 0.7f;
		odd.shown = 18.4f;
		for (const float unit : { 30.0f, 7.0f, 45.5f, 500.0f }) {
			const Pools before = Divided(odd, unit);
			Pools       after = before;
			after.anal += 1.0f;
			after.lastAnal = 4.0f;
			const Pools out = ScaledBack(odd, before, after, unit);
			Check(out.vag == odd.vag && out.oral == odd.oral && out.shown == odd.shown && out.overflow == odd.overflow, "a pool the change left alone is the same to the bit",
				std::to_string(unit));
			Check(Near(out.anal, odd.anal + unit, 0.001f * unit) && out.lastAnal == 4.0f, "the one it changed holds the new amount, and its time", std::to_string(unit));
		}

		// what counts as empty is 3 ml, whatever a step is
		Check(EmptyBelow(kLegacyMl) == kEmptyBelow, "at the default step nothing changed", "");
		for (const float unit : { 5.0f, 30.0f, 60.0f, 500.0f }) {
			const float empty = EmptyBelow(unit);
			const auto  held = [&](float a_ml) {
				Pools one;
				one.vag = one.oral = a_ml / unit;
				one.lastVag = one.lastOral = 1.0f;
				return one;
			};
			Pools some = held(20.0f);
			Check(!Drain(some, 1, 6.0f / unit, empty) && Near(some.vag * unit, 14.0f, 0.01f), "20 ml less 6 are 14", std::to_string(unit));
			Check(Drain(some, 1, 12.0f / unit, empty) && some.vag == 0.0f, "2 ml are nothing", std::to_string(unit));
			Digest(some, 12.0f / unit, 0.0f, 1.0f, 180.0f / unit, empty);
			Check(Near(some.oral * unit, 8.0f, 0.01f), "digestion leaves the rest in her too", std::to_string(unit));
			SetPool(some, 2, 4.0f / unit, 1.0f, 180.0f / unit, 60.0f / unit, empty);
			Check(Near(some.anal * unit, 4.0f, 0.01f), "4 ml can be set", std::to_string(unit));
			TickRules rules;
			rules.leaveVag = 6.0f / unit;
			rules.poolMax = 180.0f / unit;
			rules.oralMax = 60.0f / unit;
			rules.emptyBelow = empty;
			Pools start = held(20.0f);
			start.oral = 0.0f;
			Check(Near(PlanHours(start, 0, 9.0f, rules, [] { return 0; }).vag * unit, 6.0f, 0.01f), "an hour takes its 6 ml and no more", std::to_string(unit));
		}

		// one fill, counted the way the natives do: 20 ml a step, 45 ml into the anal pool
		PoolStore store;
		const float unit = 20.0f;
		store.Change(7, [&](Pools& a_ml) {
			const Pools before = Divided(a_ml, unit);
			Pools       now = before;
			Fill(now, kAnal, 45.0f / unit, 0, 1.0f, 6.0f, 2.0f);
			a_ml = ScaledBack(a_ml, before, now, unit);
		});
		Check(Near(store.Get(7).anal, 45.0f, 0.0001f) && store.Get(7).vag == 0.0f && store.Get(7).lastAnal == 1.0f, "a fill of 45 ml is 45 ml in the store", Show(store.Get(7)));
		Check(!store.AnyLeaving(), "no expulsion is under way", "");
		store.SetLeaving(7, 2, 10.0f);
		Check(store.AnyLeaving() && Near(store.Meter(7).anal, 35.0f, 0.0001f), "one that is shows in the meter, in millilitres too", "");
		store.Change(7, [](Pools& a_ml) { a_ml = Pools{}; });
		Check(!store.AnyLeaving(), "and ends with her last drop", "");

		// a record of 3.1.0 (version 2) holds steps: every step loads as 30 ml
		PoolStore saved;
		saved.Change(0x14, [](Pools& q) {
			q.vag = 2.0f;
			q.anal = 0.5f;
			q.oral = 0.25f;
			q.shown = 2.5f;
			q.overflow = 0.125f;
			q.lastVag = 7.5f;
			q.checked = 8.0f;
		});
		std::vector<std::uint8_t> bytes;
		saved.Save(bytes);
		PoolStore loaded;
		const bool  read = loaded.Load(bytes, nullptr, 2);
		const Pools q = loaded.Get(0x14);
		Check(read && q.vag == 60.0f && q.anal == 15.0f && q.oral == 7.5f && q.shown == 75.0f && q.overflow == 3.75f && q.lastVag == 7.5f && q.checked == 8.0f,
			"a save of 3.1.0 loads with 30 ml for every step, its times untouched", Show(q));
		const bool  same = loaded.Load(bytes, nullptr);
		Check(same && loaded.Get(0x14).vag == 2.0f && loaded.Get(0x14).shown == 2.5f, "a save of today loads as it is", Show(loaded.Get(0x14)));
	}

	void Store(const CheckFn& Check)
	{
		PoolStore store;
		Check(store.Seq(5) == 0 && store.Get(5).Empty() && !store.Has(5), "an unknown actor holds nothing", "");
		store.Change(5, [](Pools& p) { p.vag = 2.0f; });
		const auto seq = store.Seq(5);
		Check(store.Has(5) && seq != 0 && store.Get(5).vag == 2.0f, "a change is kept", "");
		store.Change(5, [](Pools& p) { p.anal = 1.0f; });
		Check(store.Seq(5) != seq, "every change moves the sequence number", "");
		store.Change(6, [](Pools& p) { p.oral = 1.0f; p.lastOral = 3.0f; });
		const bool emptied = store.Change(5, [](Pools& p) {
			Drain(p, 1, 9.0f);
			return Drain(p, 2, 9.0f);
		});
		Check(emptied && !store.Has(5) && store.Seq(5) == 0 && store.Size() == 1, "an emptied actor leaves the store", "");

		// who the store knows: for them it is right, for everybody else StorageUtil is
		Pools old;
		old.vag = 4.0f;
		old.shown = 4.0f;
		old.lastVag = 7.0f;
		Check(store.Knows(5) && store.Knows(6) && !store.Knows(7), "it knows who holds something and who did", "");
		Check(!store.Import(5, old) && !store.Import(6, old) && store.Get(6).vag == 0.0f, "what StorageUtil shows for somebody it knows is only a copy", "");
		store.Change(7, [](Pools& p) { return Drain(p, 1, 1.0f); });
		Check(!store.Knows(7), "nothing done to an unknown actor hides what StorageUtil has for her", "");
		Check(!store.Import(7, Pools{}) && !store.Knows(7) && !store.Import(0, old), "nothing to take, nothing taken", "");
		Check(store.Import(7, old) && SamePools(store.Get(7), old) && store.Seq(7) != 0 && !store.Import(7, old), "an unknown actor is taken over, once", "");
		store.Reset(7);
		store.Reset(8);
		Check(!store.Has(7) && !store.Import(7, old) && !store.Import(8, old), "after a reset she holds nothing, whatever StorageUtil still says", "");
		store.Change(7, [](Pools& p) { p.vag = 1.0f; });
		Check(store.Has(7) && store.Emptied() == (std::vector<ActorId>{ 5, 8 }), "a new fill counts again", "");
		store.Erase(7);
		store.Erase(8);
		Check(!store.Knows(7) && !store.Knows(8) && store.Import(7, old), "one it forgot is taken over again", "");
		store.Erase(7);

		// walking who has cum in her: in order, each once, only those the caller accepts
		PoolStore walk;
		walk.Change(0xFF000010, [](Pools& p) { p.anal = 1.0f; });
		walk.Change(0x30, [](Pools& p) { p.vag = 1.0f; });
		walk.Change(0x20, [](Pools& p) { p.oral = 1.0f; });
		walk.Change(0x28, [](Pools& p) { p.shown = 1.0f; });     // a belly still going down
		walk.Change(0x29, [](Pools& p) { p.overflow = 1.0f; });  // waiting for the scene to end
		walk.Reset(0x2A);
		const auto everybody = [](ActorId) { return true; };
		const auto walked = [&](const std::function<bool(ActorId)>& a_pick, bool a_drain) {
			std::vector<ActorId> seen;
			for (ActorId id = walk.NextFilled(0, a_pick); id != 0 && seen.size() < 10; id = walk.NextFilled(id, a_pick)) {
				seen.push_back(id);
				if (a_drain) {
					walk.Reset(id);  // she is emptied while the scripts are at it
				}
			}
			return seen;
		};
		Check(walked(everybody, false) == (std::vector<ActorId>{ 0x20, 0x30, 0xFF000010 }), "everybody with cum in her is found, once and in order", "");
		Check(walked([](ActorId a_id) { return a_id != 0x20; }, false) == (std::vector<ActorId>{ 0x30, 0xFF000010 }), "somebody who is not here is passed over", "");
		Check(walked(everybody, true).size() == 3 && walk.NextFilled(0, everybody) == 0, "the walk goes on when the one it stands on is emptied, and ends", "");

		store.Change(0x14, [](Pools& p) { p.vag = 1.25f; p.shown = 1.25f; p.lastVag = 2.5f; p.overflow = 0.5f; });
		store.Change(0xFF000123, [](Pools& p) { p.anal = 3.0f; });
		store.Reset(0x0A000009);
		store.Reset(0xFF000777);
		std::vector<std::uint8_t> bytes;
		store.Save(bytes);

		PoolStore loaded;
		// the plugin at index 0 moved, the temporary reference is gone
		const bool ok = loaded.Load(bytes, [](ActorId a_id) -> ActorId {
			return a_id >= 0xFF000000 ? 0 : (a_id == 6 || a_id == 0x0A000009 ? 0x0B000000 | (a_id & 0xFF) : a_id);
		});
		Check(ok && loaded.Size() == 2 && !loaded.Has(0xFF000123), "a form that is gone is dropped on load", "");
		Check(loaded.Get(0x0B000006).oral == 1.0f && loaded.Get(0x0B000006).lastOral == 3.0f, "a moved form keeps its pools under its new id", "");
		Check(loaded.Emptied() == (std::vector<ActorId>{ 5, 0x0B000009 }), "who was emptied is saved too, under the new ids, without those who are gone", "");
		const Pools player = loaded.Get(0x14);
		Check(player.vag == 1.25f && player.shown == 1.25f && player.lastVag == 2.5f && player.overflow == 0.5f, "every field survives the round trip", "");

		// a damaged record: the store must know nobody, so that StorageUtil's copy is
		// taken over again instead of everybody reading as empty
		bool nothing = true;
		for (std::size_t length = 0; length < bytes.size(); ++length) {
			PoolStore cut;
			cut.Change(5, [](Pools& p) { p.vag = 1.0f; });
			nothing = nothing && !cut.Load(std::span{ bytes }.first(length), nullptr) && cut.Size() == 0 && cut.Emptied().empty();
		}
		Check(nothing, "a record cut off anywhere loads nothing and knows nobody", "");
	}

	JobSpec Spec(ActorId a_actor, JobKind a_kind, bool a_canWait, std::string a_callback = {}, float a_amount = 1.0f, int a_mask = kVaginal)
	{
		JobSpec spec;
		spec.actor = a_actor;
		spec.kind = a_kind;
		spec.mask = a_mask;
		spec.amount = a_amount;
		spec.time = 3.0f;
		spec.canWait = a_canWait;
		spec.callback = std::move(a_callback);
		return spec;
	}

	std::vector<int> Wakes(JobQueue& a_queue)
	{
		std::vector<int> wakes;
		for (int slot = a_queue.NextWake(); slot >= 0; slot = a_queue.NextWake()) {
			wakes.push_back(slot);
		}
		return wakes;
	}

	void Queue(const CheckFn& Check)
	{
		const ActorId A = 0x14, B = 0x20;
		std::uint64_t now = 1'000'000;

		// one job, start to finish
		{
			JobQueue q;
			q.SetExecutors(2);
			const auto id = q.Enqueue(Spec(A, JobKind::kFill, true), false, now);
			Check(id != 0 && q.Find(id)->state == JobState::kQueued && Wakes(q).empty(), "a queued job waits for its start call", "");
			Check(q.StartQueued(1, now) == 0 && q.Find(id)->state == JobState::kQueued, "the absorption start does not start a fill", "");
			Check(q.StartQueued(0, now) == 1 && q.Find(id)->state == JobState::kAssigned && Wakes(q) == std::vector<int>{ 0 }, "the start call hands it to an executor", "");
			Check(q.IsBusy(A) && !q.IsBusy(B), "its actor is taken", "");
			Check(q.TakeJob(1, now) == 0 && q.TakeJob(0, now) == id && q.TakeJob(0, now) == 0, "only its executor takes it, and only once", "");
			q.FinishJob(0, id, now);
			Check(q.Size() == 0 && !q.IsBusy(A), "finishing frees the actor", "");
		}
		// two jobs for one actor run in order; another actor's job does not wait
		{
			JobQueue q;
			q.SetExecutors(3);
			const auto first = q.Enqueue(Spec(A, JobKind::kFill, true, "cb.one"), true, now);
			const auto second = q.Enqueue(Spec(A, JobKind::kExpel, true, "cb.two"), true, now);
			const auto other = q.Enqueue(Spec(B, JobKind::kFill, true), true, now);
			Check(q.Find(first)->state == JobState::kAssigned && q.Find(second)->state == JobState::kReady && q.Find(other)->state == JobState::kAssigned,
				"the second job for her waits, the other actor's does not", "");
			q.TakeJob(q.Find(first)->slot, now);
			q.FinishJob(q.Find(first)->slot, first, now);
			Check(q.Find(second) && q.Find(second)->state == JobState::kAssigned, "her next job gets its turn when the first ends", "");
		}
		// a job that cannot wait is dropped at a busy actor; its callback is still owed
		{
			JobQueue q;
			q.SetExecutors(3);
			const auto running = q.Enqueue(Spec(A, JobKind::kFill, true), true, now);
			const auto silent = q.Enqueue(Spec(A, JobKind::kExpel, false), true, now);
			Check(q.Find(silent) == nullptr, "a plain expulsion at a busy actor is forgotten", "");
			const auto owed = q.Enqueue(Spec(A, JobKind::kExpel, false, "cb.owed"), true, now);
			Check(q.Find(owed) && q.Find(owed)->state == JobState::kDropped, "one with a callback is kept for it", "");
			Check(q.NextDropped(now) == owed && q.NextDropped(now) == 0 && q.Find(owed)->callback == "cb.owed", "and reported once", "");
			q.Forget(owed);
			Check(q.Find(owed) == nullptr && q.Find(running) != nullptr, "then forgotten", "");
		}
		// fills sent faster than they play join the one that waits
		{
			JobQueue q;
			q.SetExecutors(3);
			q.Enqueue(Spec(A, JobKind::kFill, true, "cb", 1.0f), true, now);  // runs
			const auto waiting = q.Enqueue(Spec(A, JobKind::kFill, true, "cb", 1.0f), true, now);
			const auto joined = q.Enqueue(Spec(A, JobKind::kFill, true, "CB", 0.5f), true, now);
			Check(joined == waiting && Near(q.Find(waiting)->amount, 1.5f) && q.Size() == 2, "a fill of the same kind joins the waiting one", "");
			const auto otherHole = q.Enqueue(Spec(A, JobKind::kFill, true, "cb", 1.0f, kAnal), true, now);
			const auto otherCallback = q.Enqueue(Spec(A, JobKind::kFill, true, "cb2", 1.0f), true, now);
			JobSpec    toTarget = Spec(A, JobKind::kFill, true, "cb", 1.0f);
			toTarget.hole = 1;
			const auto targeted = q.Enqueue(toTarget, true, now);
			Check(otherHole != waiting && otherCallback != waiting && targeted != waiting && q.Size() == 5, "another hole, callback or a fill to a target does not", "");
			const auto notStarted = q.Enqueue(Spec(B, JobKind::kFill, true, "cb"), false, now);
			const auto notStarted2 = q.Enqueue(Spec(B, JobKind::kFill, true, "cb"), false, now);
			Check(notStarted != notStarted2, "two jobs set up before their start call stay two (two callbacks are owed)", "");
		}
		// a job nobody starts is dropped, and a late start call does not run it
		{
			JobQueue q;
			q.SetExecutors(2);
			const auto silent = q.Enqueue(Spec(A, JobKind::kExpel, false), false, now);
			const auto owed = q.Enqueue(Spec(A, JobKind::kFill, true, "cb"), false, now);
			const auto fresh = q.Enqueue(Spec(B, JobKind::kFill, true), false, now + JobQueue::kStartTimeoutMs);
			q.Dispatch(now + JobQueue::kStartTimeoutMs);
			Check(q.Size() == 3 && q.NextDropped(now) == 0, "until the time is up it waits for its start call", "");
			Check(q.StartQueued(0, now + JobQueue::kStartTimeoutMs + 1) == 1, "a start call that comes too late for two jobs starts the third", "");
			Check(q.Find(silent) == nullptr && q.Find(fresh)->state == JobState::kAssigned, "a stale one nobody waits for is gone", "");
			Check(q.NextDropped(now) == owed && q.NextDropped(now) == 0, "one with a callback still gets it", "");
		}
		// a script that dies between being told of a dropped job and sending its callback
		{
			JobQueue q;
			q.SetExecutors(1);
			const auto owed = q.Enqueue(Spec(A, JobKind::kFill, true, "cb"), true, now);
			q.Cancel(A, now);
			Check(q.NextDropped(now) == owed, "a cancelled job is reported", "");
			q.Dispatch(now + JobQueue::kReportTimeoutMs);
			Check(q.NextDropped(now + JobQueue::kReportTimeoutMs) == 0, "not twice while its script may still be at it", "");
			q.Dispatch(now + JobQueue::kReportTimeoutMs + 1);
			Check(q.NextDropped(now + JobQueue::kReportTimeoutMs + 1) == owed, "but again when it was never sent", "");
			q.Forget(owed);
			q.Dispatch(now + 3 * JobQueue::kReportTimeoutMs);
			Check(q.Size() == 0 && q.NextDropped(now) == 0, "and never after it was", "");
		}
		// more jobs than executors
		{
			JobQueue q;
			q.SetExecutors(2);
			std::vector<std::uint32_t> ids;
			for (ActorId actor = 1; actor <= 5; ++actor) {
				ids.push_back(q.Enqueue(Spec(actor, JobKind::kExpel, false), true, now));
			}
			int assigned = 0, ready = 0;
			for (const auto id : ids) {
				assigned += q.Find(id)->state == JobState::kAssigned;
				ready += q.Find(id)->state == JobState::kReady;
			}
			Check(assigned == 2 && ready == 3, "jobs past the executors wait, even ones that cannot wait for an actor", "");
			Check(Wakes(q) == (std::vector<int>{ 0, 1 }), "each executor is woken once", "");
			q.TakeJob(0, now);
			q.FinishJob(0, ids[0], now);
			Check(q.Find(ids[2])->state == JobState::kAssigned && q.Find(ids[2])->slot == 0 && Wakes(q) == std::vector<int>{ 0 }, "a freed executor gets the next one", "");
		}
		// an executor that does not come is woken again; one that does not exist is skipped
		{
			JobQueue q;
			q.SetExecutors(2);
			const auto id = q.Enqueue(Spec(A, JobKind::kFill, true), true, now);
			Wakes(q);
			q.Dispatch(now + JobQueue::kRewakeMs);
			Check(Wakes(q).empty(), "not woken again right away", "");
			q.Dispatch(now + JobQueue::kRewakeMs + 1);
			Check(Wakes(q) == std::vector<int>{ 0 }, "woken again after a while", "");
			q.DisableSlot(0, now);
			Check(q.Find(id)->state == JobState::kAssigned && q.Find(id)->slot == 1, "a missing executor's job moves to the next one", "");
			q.DisableSlot(1, now);
			Check(q.Find(id)->state == JobState::kReady, "with none left it waits", "");
			q.SetExecutors(2);
			q.Dispatch(now);
			Check(q.Find(id)->state == JobState::kAssigned, "until the executors are counted again", "");
		}
		// Reset Actors
		{
			JobQueue q;
			q.SetExecutors(1);
			const auto taken = q.Enqueue(Spec(A, JobKind::kFill, true, "cb"), true, now);
			q.TakeJob(0, now);
			const auto waiting = q.Enqueue(Spec(A, JobKind::kFill, true, "cb", 1.0f, kAnal), true, now);
			const auto elsewhere = q.Enqueue(Spec(B, JobKind::kFill, true, "cb"), true, now);
			Check(q.Cancel(A, now) == 2, "cancel reaches both of her jobs", "");
			Check(q.Find(taken)->cancelRequested && q.Find(taken)->state == JobState::kRunning, "the taken one is only marked", "");
			Check(q.Find(waiting)->state == JobState::kDropped && q.Find(elsewhere)->state == JobState::kReady, "the waiting one is dropped, the other actor's is not", "");
			Check(q.Cancel(0, now) == 2 && q.Find(elsewhere)->state == JobState::kDropped, "cancel for everybody", "");
		}
		// a job whose script is gone
		{
			JobQueue q;
			q.SetExecutors(1);
			const auto lost = q.Enqueue(Spec(A, JobKind::kFill, true), true, now);
			q.TakeJob(0, now);
			const auto next = q.Enqueue(Spec(A, JobKind::kFill, true, "", 1.0f, kAnal), true, now);
			q.Reconcile(0, lost, now);
			q.Reconcile(0, 0, now + 1);
			Check(q.Find(lost) != nullptr, "one denial is not proof", "");
			q.Reconcile(0, lost, now + 2);
			q.Reconcile(0, 0, now + 3);
			q.Reconcile(0, 0, now + JobQueue::kOrphanMs);
			Check(q.Find(lost) != nullptr, "an executor that confirmed it in between starts the count over", "");
			q.Reconcile(0, 0, now + 3 + JobQueue::kOrphanMs);
			Check(q.Find(lost) == nullptr && q.Find(next)->state == JobState::kAssigned, "denied twice, long enough apart: removed, and the next job runs", "");
		}
		// somebody has a job in hand: the moment the amount of a step may not change
		{
			JobQueue q;
			q.SetExecutors(1);
			Check(!q.AnyBusy(), "an empty queue keeps nobody busy", "");
			const auto waiting = q.Enqueue(Spec(A, JobKind::kFill, true), false, now);
			Check(waiting != 0 && !q.AnyBusy(), "nor does a job that waits for its start call", "");
			q.StartQueued(0, now);
			q.Dispatch(now);
			Check(q.AnyBusy(), "one an executor was woken for does", "");
			const auto taken = q.TakeJob(0, now);
			Check(taken == waiting && q.AnyBusy(), "and one that runs", "");
			q.FinishJob(0, taken, now);
			Check(!q.AnyBusy(), "until it is over", "");
		}
		// saved and loaded
		{
			JobQueue q;
			q.SetExecutors(2);
			JobSpec spec = Spec(A, JobKind::kFill, true, "some.callback", 2.5f, kVaginal | kOral);
			spec.time = 4.0f;
			spec.animate = -2;
			spec.hole = 2;
			spec.target = 3.5f;
			const auto running = q.Enqueue(spec, true, now);
			q.TakeJob(0, now);
			const auto assigned = q.Enqueue(Spec(B, JobKind::kAbsorb, false), true, now);
			const auto ready = q.Enqueue(Spec(A, JobKind::kExpel, true, "cb"), true, now);
			const auto queued = q.Enqueue(Spec(0x30, JobKind::kExpel, false), false, now);
			const auto gone = q.Enqueue(Spec(0xFF000001, JobKind::kFill, true), false, now);
			const auto reported = q.Enqueue(Spec(0x31, JobKind::kExpel, true, "cb.reported"), false, now);
			q.Cancel(0x31, now);
			q.NextDropped(now);  // the script that sends its callback is saved in the middle of it
			Wakes(q);
			std::vector<std::uint8_t> bytes;
			q.Save(bytes);

			JobQueue loaded;
			loaded.SetExecutors(2);
			const std::uint64_t later = now + 500'000;
			Check(loaded.Load(bytes, [](ActorId a_id) -> ActorId { return a_id == 0xFF000001 ? 0 : a_id; }, later), "the queue loads", "");
			Check(loaded.Size() == 5 && loaded.Find(gone) == nullptr, "a job for a form that is gone is dropped", "");
			Check(loaded.Find(reported) && loaded.Find(reported)->callback == "cb.reported" && loaded.NextDropped(later) == 0,
				"a job reported as the game saved is still there for its script, and not reported again yet", "");
			loaded.Forget(reported);
			Check(loaded.Find(reported) == nullptr, "which then forgets it as usual", "");
			const Job* job = loaded.Find(running);
			Check(job && job->state == JobState::kRunning && job->slot == 0 && job->actor == A && job->kind == JobKind::kFill &&
					  job->mask == (kVaginal | kOral) && job->amount == 2.5f && job->time == 4.0f && job->animate == -2 && job->canWait &&
					  job->hole == 2 && job->target == 3.5f && job->callback == "some.callback",
				"a running job keeps every field and its executor", "");
			Check(loaded.Find(assigned)->state == JobState::kAssigned && loaded.Find(ready)->state == JobState::kReady && loaded.Find(queued)->state == JobState::kQueued,
				"the others keep their place", "");
			loaded.Dispatch(later);
			Check(Wakes(loaded) == std::vector<int>{ 1 }, "an assigned job's executor is woken again after a load", "");
			Check(loaded.StartQueued(0, later + 1000) == 1, "a job queued before the save still gets its start call after it", "");
			const auto fresh = loaded.Enqueue(Spec(0x40, JobKind::kFill, true), false, later);
			Check(fresh > queued && fresh > gone && fresh > reported, "new ids go on after the saved ones", "");

			// a record of 3.1.0 (version 1): the amounts are steps, 30 ml each
			JobQueue old;
			old.SetExecutors(2);
			Check(old.Load(bytes, nullptr, later, 1), "the queue of an older save loads", "");
			const Job* was = old.Find(running);
			Check(was && was->amount == 75.0f && was->target == 105.0f && was->time == 4.0f && was->hole == 2, "a job from it keeps its amount, in millilitres", "");
			const Job* open = old.Find(ready);
			Check(open && open->amount == loaded.Find(ready)->amount * 30.0f && open->target == -1.0f, "and a target of \"as far as the belly goes\" stays one", "");
			Check(loaded.Find(running)->amount == 2.5f && loaded.Find(running)->target == 3.5f, "a record of today loads as it is", "");

			bytes.resize(bytes.size() / 2);
			Check(!loaded.Load(bytes, nullptr, later) && loaded.Size() == 0, "a cut-off record loads nothing", "");
		}
	}

	// Random use: scripts queue, start, take, finish and cancel in any order, as
	// they do when several scenes end at once, and the game saves and loads at any
	// moment. Whatever the order, an actor has one job at a time, an executor has
	// one job at a time, and every job ends exactly once: finished by its executor,
	// reported as dropped, or forgotten because nobody waited for its callback.
	void QueueInvariants(const CheckFn& Check)
	{
		std::mt19937 rng{ 7 };
		const auto   pick = [&](int a_count) { return static_cast<int>(rng() % static_cast<unsigned>(a_count)); };
		std::string  broken;
		const auto   fail = [&](std::string a_what) {
			if (broken.empty()) {
				broken = std::move(a_what);
			}
		};

		for (int round = 0; round < 200 && broken.empty(); ++round) {
			JobQueue q;
			q.SetExecutors(1 + pick(4));
			std::uint64_t                    now = 5'000'000;
			std::map<int, std::uint32_t>     running;   // executor -> the job its script is on
			std::set<std::uint32_t>          ended;     // finished or reported
			std::set<std::uint32_t>          owed;      // has a callback and did not end yet
			std::vector<int>                 pendingWakes;

			// the scripts are saved as they are; the wakes they have not fetched are lost
			const auto reload = [&]() {
				std::vector<std::uint8_t> bytes;
				q.Save(bytes);
				JobQueue loaded;
				loaded.SetExecutors(q.Executors());
				if (!loaded.Load(bytes, nullptr, now)) {
					fail("a queue did not load");
				}
				q = std::move(loaded);
			};

			const auto verify = [&]() {
				std::map<ActorId, int> perActor;
				std::map<int, int>     perSlot;
				for (const Job& job : q.Jobs()) {
					if (job.state == JobState::kAssigned || job.state == JobState::kRunning) {
						if (++perActor[job.actor] > 1) {
							fail("two jobs on one actor");
						}
						if (++perSlot[job.slot] > 1) {
							fail("two jobs on one executor");
						}
						if (job.slot < 0 || job.slot >= q.Executors()) {
							fail("a job on an executor that does not exist");
						}
					}
					if (ended.contains(job.id) && job.state != JobState::kReported) {
						fail("a job that ended is still in the queue");
					}
				}
			};
			const auto drain = [&]() {
				for (int slot = q.NextWake(); slot >= 0; slot = q.NextWake()) {
					pendingWakes.push_back(slot);
				}
				for (auto id = q.NextDropped(now); id != 0; id = q.NextDropped(now)) {
					if (!ended.insert(id).second) {
						fail("a job reported twice");
					}
					if (pick(10) == 0) {
						reload();
					}
					if (!q.Find(id)) {
						fail("a save lost a job that was being reported");
						break;
					}
					if (q.Find(id)->callback.empty()) {
						fail("a dropped job without a callback was reported");
					}
					q.Forget(id);
					owed.erase(id);
				}
			};

			for (int step = 0; step < 400 && broken.empty(); ++step) {
				now += static_cast<std::uint64_t>(pick(600));
				if (pick(40) == 0) {
					reload();
				}
				switch (pick(8)) {
				case 0:
				case 1: {  // a script queues a job
					JobSpec spec = Spec(1 + pick(4), static_cast<JobKind>(pick(3)), pick(2) == 0, pick(2) == 0 ? "cb" : "", 1.0f, 1 + pick(3));
					const auto id = q.Enqueue(spec, pick(4) == 0, now);
					if (id == 0) {
						fail("a job was refused");
					} else if (!spec.callback.empty()) {
						owed.insert(id);
					}
					break;
				}
				case 2:
					q.StartQueued(pick(2), now);
					break;
				case 3:
				case 4: {  // an executor wakes
					if (pendingWakes.empty()) {
						break;
					}
					const int index = pick(static_cast<int>(pendingWakes.size()));
					const int slot = pendingWakes[index];
					pendingWakes.erase(pendingWakes.begin() + index);
					if (running.contains(slot)) {
						break;  // busy: its script ignores the wake
					}
					if (const auto id = q.TakeJob(slot, now)) {
						running[slot] = id;
					}
					break;
				}
				case 5: {  // a running job ends
					if (running.empty()) {
						break;
					}
					auto it = running.begin();
					std::advance(it, pick(static_cast<int>(running.size())));
					if (!ended.insert(it->second).second) {
						fail("a job finished twice");
					}
					q.FinishJob(it->first, it->second, now);
					owed.erase(it->second);
					running.erase(it);
					break;
				}
				case 6:
					if (pick(10) == 0) {
						q.Cancel(pick(2) == 0 ? 0 : 1 + pick(4), now);
					}
					break;
				default:
					q.Dispatch(now);
					break;
				}
				drain();
				verify();
			}

			// let everything run out: every start call given, every wake answered
			for (int pass = 0; pass < 2000 && broken.empty(); ++pass) {
				now += JobQueue::kRewakeMs + 1;
				q.StartQueued(0, now);
				q.StartQueued(1, now);
				drain();
				for (const int slot : pendingWakes) {
					if (!running.contains(slot)) {
						if (const auto id = q.TakeJob(slot, now)) {
							running[slot] = id;
						}
					}
				}
				pendingWakes.clear();
				for (const auto& [slot, id] : std::map<int, std::uint32_t>{ running }) {
					if (!ended.insert(id).second) {
						fail("a job finished twice");
					}
					q.FinishJob(slot, id, now);
					owed.erase(id);
				}
				running.clear();
				drain();
				verify();
				if (q.Size() == 0) {
					break;
				}
			}
			if (q.Size() != 0) {
				fail("jobs were left in the queue: " + std::to_string(q.Size()));
			}
			if (!owed.empty()) {
				fail("callbacks nobody got: " + std::to_string(owed.size()));
			}
		}
		Check(broken.empty(), "200 rounds of random queue use keep one job per actor and per executor, and no callback is lost", broken);
	}
}

void EngineTests(const CheckFn& a_check)
{
	PoolMath(a_check);
	SetByHand(a_check);
	Tick(a_check);
	Hours(a_check);
	Store(a_check);
	Units(a_check);
	Queue(a_check);
	QueueInvariants(a_check);
}
