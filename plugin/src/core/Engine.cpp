#include "core/Engine.h"

#include <algorithm>
#include <cctype>
#include <cstring>
#include <unordered_set>

namespace Core
{
	Pools Scaled(const Pools& a_pools, float a_factor)
	{
		Pools out = a_pools;
		for (float* value : { &out.vag, &out.anal, &out.oral, &out.shown, &out.overflow }) {
			*value *= a_factor;
		}
		return out;
	}

	Pools Divided(const Pools& a_pools, float a_divisor)
	{
		Pools out = a_pools;
		for (float* value : { &out.vag, &out.anal, &out.oral, &out.shown, &out.overflow }) {
			*value /= a_divisor;
		}
		return out;
	}

	Pools ScaledBack(const Pools& a_kept, const Pools& a_before, const Pools& a_after, float a_factor)
	{
		Pools out = a_after;  // the times as the change left them
		const auto amount = [&](float Pools::* a_field) {
			out.*a_field = a_after.*a_field == a_before.*a_field ? a_kept.*a_field : a_after.*a_field * a_factor;
		};
		amount(&Pools::vag);
		amount(&Pools::anal);
		amount(&Pools::oral);
		amount(&Pools::shown);
		amount(&Pools::overflow);
		return out;
	}

	// ---- pool math ------------------------------------------------------------------
	// Kept in float on purpose: these are the formulas the scripts ran in Papyrus
	// floats, and saves made by them hold the results. All of it counts in steps.

	FillResult Fill(Pools& a_pools, int a_mask, float a_amount, int a_belted, float a_now, float a_poolMax, float a_oralMax, int a_exits)
	{
		FillResult result;
		result.before = a_pools;
		const bool vag = (a_mask & kVaginal) != 0;
		const bool anal = (a_mask & kAnal) != 0;
		const bool oral = (a_mask & kOral) != 0;
		const float cap = a_poolMax * kBurstMult;

		if (a_amount > 0.0f && (vag || anal || oral)) {
			float amount = a_amount;
			float oralShare = 0.0f;
			if (oral) {
				if (anal && vag) {
					oralShare = amount / 3.0f;
					amount -= oralShare;
				} else if (anal || vag) {
					oralShare = amount / 2.0f;
					amount -= oralShare;
				} else {
					oralShare = amount;
				}
				oralShare *= kOralKept;
			}
			if (anal && vag) {
				amount /= 2.0f;
			}

			float backedUp = 0.0f;  // anal cum past the burst zone comes up
			if (anal && !(a_belted & kAnal)) {
				a_pools.anal += amount;
				if (a_pools.anal + a_pools.vag > cap) {
					if (cap - a_pools.vag >= 0.0f) {
						backedUp = (a_pools.anal + a_pools.vag) - cap;
						a_pools.anal = cap - a_pools.vag;
					} else {  // the pool size was lowered under what she already holds
						backedUp = a_pools.anal;
						a_pools.anal = 0.0f;
					}
				}
				a_pools.lastAnal = a_now;
				result.changed = true;
			}
			if (vag && !(a_belted & kVaginal)) {
				a_pools.vag += amount;
				if (a_pools.anal + a_pools.vag > cap) {
					a_pools.vag = std::max(cap - a_pools.anal, 0.0f);
				}
				a_pools.lastVag = a_now;
				result.changed = true;
			}
			if (backedUp > 0.0f && (a_exits & kOral)) {
				result.outMouth = backedUp;
				backedUp = 0.0f;
			}
			if (oral || backedUp > 0.0f) {
				a_pools.oral += oralShare;
				a_pools.oral += backedUp;
				if (a_pools.oral > a_oralMax) {
					(a_exits & kAnal ? result.outAnus : a_pools.overflow) += a_pools.oral - a_oralMax;
					a_pools.oral = a_oralMax;
				}
				a_pools.lastOral = a_now;
				result.changed = true;
			}
		}
		if (result.changed && (!result.before.HasCum() || a_pools.checked <= 0.0f)) {
			a_pools.checked = a_now;  // there was nothing to leave her before
		}

		result.target = std::min(a_pools.vag + a_pools.anal, cap);
		result.bursting = result.changed && (result.target + a_pools.oral) > a_poolMax;
		return result;
	}

	bool CommitFill(Pools& a_pools, float a_drawn, float a_poolMax)
	{
		a_pools.shown = std::min(a_pools.vag + a_pools.anal, a_poolMax * kBurstMult);
		return a_pools.shown > a_drawn + 0.001f || a_pools.shown < a_drawn - 0.001f;
	}

	bool Drain(Pools& a_pools, int a_hole, float a_amount, float a_empty)
	{
		float& pool = a_hole == 1 ? a_pools.vag : (a_hole == 2 ? a_pools.anal : a_pools.oral);
		float& last = a_hole == 1 ? a_pools.lastVag : (a_hole == 2 ? a_pools.lastAnal : a_pools.lastOral);
		pool -= a_amount;
		bool emptied = false;
		if (pool < a_empty) {
			pool = 0.0f;
			last = 0.0f;
			emptied = true;
		}
		if (a_hole == 1 || a_hole == 2) {
			a_pools.shown = (a_pools.anal <= 0.0f && a_pools.vag <= 0.0f) ? 0.0f : a_pools.anal + a_pools.vag;
		}
		return emptied;
	}

	Pools Metered(const Pools& a_pools, int a_hole, float a_left)
	{
		Pools meter = a_pools;
		if (a_hole < 1 || a_hole > 3 || !(a_left > 0.0f)) {
			return meter;
		}
		float& pool = a_hole == 1 ? meter.vag : (a_hole == 2 ? meter.anal : meter.oral);
		pool = std::max(pool - a_left, 0.0f);
		if (a_hole != 3) {
			// in the burst zone the belly is drawn smaller than what she holds: it only
			// starts to move once the pools are below it
			meter.shown = std::min(meter.shown, meter.vag + meter.anal);
		}
		return meter;
	}

	bool SetPool(Pools& a_pools, int a_hole, float a_amount, float a_now, float a_poolMax, float a_oralMax, float a_empty)
	{
		const bool  hadCum = a_pools.HasCum();
		const float cap = a_poolMax * kBurstMult;
		float&      pool = a_hole == 1 ? a_pools.vag : (a_hole == 2 ? a_pools.anal : a_pools.oral);
		float&      last = a_hole == 1 ? a_pools.lastVag : (a_hole == 2 ? a_pools.lastAnal : a_pools.lastOral);
		const float room = a_hole == 1 ? cap - a_pools.anal : (a_hole == 2 ? cap - a_pools.vag : a_oralMax);
		const float before = pool;
		pool = std::min(a_amount, room);
		if (pool < a_empty) {
			pool = 0.0f;
			last = 0.0f;
		} else if (pool > before || last <= 0.0f) {
			last = a_now;
		}
		a_pools.shown = std::min(a_pools.vag + a_pools.anal, cap);
		if (a_pools.HasCum() && (!hadCum || a_pools.checked <= 0.0f)) {
			a_pools.checked = a_now;  // as in Fill
		}
		return a_pools.shown + a_pools.oral > a_poolMax;
	}

	OverflowResult ResolveOverflow(Pools& a_pools, float a_now, float a_poolMax)
	{
		OverflowResult result;
		result.pending = a_pools.overflow;
		if (result.pending <= 0.0f) {
			result.pending = 0.0f;
			a_pools.overflow = 0.0f;
			return result;
		}
		a_pools.overflow = 0.0f;
		const float room = a_poolMax * kBurstMult - a_pools.anal - a_pools.vag;
		if (room <= 0.0f) {
			return result;  // both holes are full: it has nowhere to go
		}
		result.moved = std::min(result.pending, room);
		a_pools.anal += result.moved;
		a_pools.shown = a_pools.anal + a_pools.vag;
		a_pools.lastAnal = a_now;
		return result;
	}

	DigestResult Digest(Pools& a_pools, float a_rate, float a_ratio, float a_now, float a_poolMax, float a_empty)
	{
		DigestResult result;
		if (a_pools.oral <= 0.0f) {
			return result;
		}
		result.done = true;
		const float amount = std::min(a_rate, a_pools.oral);
		float       toAnal = amount * a_ratio;
		const float absorbed = amount - toAnal;
		const float room = std::max(a_poolMax - a_pools.anal - a_pools.vag, 0.0f);
		toAnal = std::min(toAnal, room);

		if (toAnal > 0.0f) {
			a_pools.anal += toAnal;
			a_pools.shown = a_pools.anal + a_pools.vag;
			// digestion comes every hour: starting the timer again each time would
			// keep the anal pool from ever being due
			if (a_pools.lastAnal <= 0.0f) {
				a_pools.lastAnal = a_now;
			}
			result.toAnal = toAnal;
		}
		const float removed = absorbed + toAnal;
		if (removed > 0.0f) {
			const float left = a_pools.oral - removed;
			if (left < a_empty) {
				a_pools.oral = 0.0f;
				a_pools.lastOral = 0.0f;
			} else {
				a_pools.oral = left;
			}
			result.removed = removed;
		}
		return result;
	}

	DigestResult DigestSteps(Pools& a_pools, float a_rate, float a_ratio, float a_now, float a_poolMax, int a_steps, float a_empty)
	{
		DigestResult sum;
		for (int step = 0; step < a_steps; ++step) {
			const auto one = Digest(a_pools, a_rate, a_ratio, a_now, a_poolMax, a_empty);
			sum.done = sum.done || one.done;
			sum.toAnal += one.toAnal;
			sum.removed += one.removed;
			if (one.removed <= 0.0f) {
				break;  // the mouth is empty, or the belly is full
			}
		}
		return sum;
	}

	float FillGap(const Pools& a_pools, int a_hole, float a_target, float a_poolMax, float a_oralMax)
	{
		float current = a_pools.oral;
		float limit = a_oralMax - 0.01f;  // the overflow past it would be expelled
		if (a_hole == 1) {
			current = a_pools.vag;
			limit = a_poolMax * kBurstMult - a_pools.anal;
		} else if (a_hole == 2) {
			current = a_pools.anal;
			limit = a_poolMax * kBurstMult - a_pools.vag;
		}
		// as far as the belly goes without bursting: the pool size less the other
		// two pools, less 0.01 so rounding cannot tip it over
		float full = a_poolMax - a_pools.vag - a_pools.anal - a_pools.oral + current - 0.01f;
		full = std::min(full, limit);
		float target = a_target;
		if (target <= 0.0f) {
			target = full;
		} else if (target > limit) {
			target = limit;
		}
		float amount = target - current;
		if (a_hole == 3) {
			amount /= kOralKept;
		}
		return amount;
	}

	// ---- the hourly plan --------------------------------------------------------------

	namespace
	{
		// the fuller, the likelier: a third at empty, capped at 90
		int BellyLeaveChance(float a_held, float a_max)
		{
			if (a_max <= 0.0f) {
				return 90;
			}
			const float percent = std::min(a_held / a_max * 100.0f, 100.0f);
			return std::min(static_cast<int>(percent + 0.5f) + 33, 90);
		}

		// The mouth leaves at a flat third: 33, or 34 from half full on. The scripts
		// always had it so, because they put the share of the pool (0 to 1) where the
		// belly's formula has a percentage. Kept on purpose: with a chance that grows
		// like the belly's, swallowed cum would be gone more than twice as fast.
		int OralLeaveChance(float a_held, float a_max)
		{
			const float share = a_max > 0.0f ? std::min(a_held / a_max, 100.0f) : 0.0f;
			return std::min(static_cast<int>(share + 0.5f) + 33, 90);
		}
	}

	int PlanTick(const Pools& a_pools, int a_plugged, float a_now, const TickRules& a_rules, const std::function<int()>& a_roll)
	{
		// absorbing is the body taking cum up, not an expulsion: it works from the
		// first hour on and neither the minimum time nor the chance roll applies
		const bool absorbMode = a_rules.noDeflation && a_rules.absorb;
		const auto due = [&](float a_cum, float a_last, bool a_absorbs) {
			return a_cum > 0.0f && ((a_absorbs && absorbMode) || (a_last > 0.0f && (a_now - a_last) * 24.0f >= a_rules.minHours));
		};
		bool vag = due(a_pools.vag, a_pools.lastVag, true);
		bool anal = due(a_pools.anal, a_pools.lastAnal, true);
		bool oral = due(a_pools.oral, a_pools.lastOral, false);

		if (anal && vag) {  // one hole an hour
			const bool vagWins = a_roll() < 50;
			if (vagWins || a_plugged == 2) {
				anal = false;
			} else {
				vag = false;
			}
		}
		// one animated expulsion an hour, but digestion is silent and feeds the anal
		// pool: held behind the other two it would stall for as long as they are due
		if ((anal || vag) && !a_rules.digest) {
			oral = false;
		}

		int plan = 0;
		if (vag) {
			plan |= kTickFertility;
		}
		const int  chance = BellyLeaveChance(a_pools.shown, a_rules.poolMax);
		const auto hole = [&](bool a_due, bool a_isPlugged, int a_expel, int a_absorb, int a_notice) {
			if (!a_due || !(absorbMode || a_roll() < chance)) {
				return;
			}
			if (a_isPlugged) {
				if (a_roll() < 25) {
					plan |= a_notice;
				}
			} else if (!a_rules.noDeflation) {
				plan |= a_expel;
			} else if (a_rules.absorb) {
				plan |= a_absorb;
			}
		};
		hole(vag, a_plugged == 1 || a_plugged == 3, kTickExpelVag, kTickAbsorbVag, kTickPluggedVag);
		hole(anal, a_plugged == 2 || a_plugged == 3, kTickExpelAnal, kTickAbsorbAnal, kTickPluggedAnal);

		if (oral && a_roll() < OralLeaveChance(a_pools.oral, a_rules.oralMax)) {
			if (a_rules.digest) {
				plan |= kTickDigestOral;
			} else if (!a_rules.noDeflation) {
				plan |= kTickExpelOral;
			}
		}
		return plan;
	}

	HourPlan PlanHours(const Pools& a_pools, int a_plugged, float a_now, const TickRules& a_rules, const std::function<int()>& a_roll)
	{
		HourPlan plan;
		if (a_rules.skippedHours && a_pools.checked > 0.0f && a_now > a_pools.checked) {
			// whole hours, with 3 game minutes of slack: an update is never exactly on time
			const float passed = (a_now - a_pools.checked) * 24.0f + 0.05f;
			plan.hours = std::max(static_cast<int>(std::min(passed, static_cast<float>(kMaxSkippedHours))), 1);
		}
		Pools      left = a_pools;
		// what really left: an hour that finds less than its share must not take the rest
		// of it from what digestion brings in later
		const auto take = [&](int a_hole, const float& a_pool, float a_share, float& a_sum) {
			const float held = a_pool;
			Drain(left, a_hole, a_share, a_rules.emptyBelow);
			a_sum += held - a_pool;
		};
		for (int back = plan.hours - 1; back >= 0 && left.HasCum(); --back) {
			const float hour = a_now - static_cast<float>(back) / 24.0f;
			const int   bits = PlanTick(left, a_plugged, hour, a_rules, a_roll);
			plan.bits |= bits;
			if (bits & kTickDigestOral) {
				if (plan.digestSteps++ == 0) {
					plan.digestAt = hour;
				}
				Digest(left, a_rules.leaveOral, a_rules.digestRatio, hour, a_rules.poolMax, a_rules.emptyBelow);
			}
			if (bits & (kTickExpelVag | kTickAbsorbVag)) {
				take(1, left.vag, a_rules.leaveVag, plan.vag);
			}
			if (bits & (kTickExpelAnal | kTickAbsorbAnal)) {
				take(2, left.anal, a_rules.leaveAnal, plan.anal);
			}
			if (bits & kTickExpelOral) {
				take(3, left.oral, a_rules.leaveOral, plan.oral);
			}
		}
		return plan;
	}

	// ---- bytes ----------------------------------------------------------------------

	namespace
	{
		template <class T>
		void Put(std::vector<std::uint8_t>& a_out, const T& a_value)
		{
			const auto* bytes = reinterpret_cast<const std::uint8_t*>(&a_value);
			a_out.insert(a_out.end(), bytes, bytes + sizeof(T));
		}

		class Reader
		{
		public:
			explicit Reader(std::span<const std::uint8_t> a_bytes) :
				m_bytes(a_bytes) {}

			template <class T>
			bool Get(T& a_value)
			{
				if (m_bytes.size() - m_at < sizeof(T)) {
					m_ok = false;
					return false;
				}
				std::memcpy(&a_value, m_bytes.data() + m_at, sizeof(T));
				m_at += sizeof(T);
				return true;
			}

			bool GetText(std::string& a_text, std::size_t a_length)
			{
				if (m_bytes.size() - m_at < a_length) {
					m_ok = false;
					return false;
				}
				a_text.assign(reinterpret_cast<const char*>(m_bytes.data() + m_at), a_length);
				m_at += a_length;
				return true;
			}

			[[nodiscard]] bool Ok() const { return m_ok; }

		private:
			std::span<const std::uint8_t> m_bytes;
			std::size_t                   m_at = 0;
			bool                          m_ok = true;
		};

		constexpr std::uint32_t kMaxSavedActors = 100'000;  // a count past these is a damaged record
		constexpr std::uint32_t kMaxSavedJobs = 4'096;
		constexpr std::size_t   kMaxCallback = 512;
	}

	// ---- PoolStore ------------------------------------------------------------------

	Pools PoolStore::Get(ActorId a_actor) const
	{
		const auto it = m_entries.find(a_actor);
		return it != m_entries.end() ? it->second.pools : Pools{};
	}

	bool PoolStore::Has(ActorId a_actor) const
	{
		return m_entries.contains(a_actor);
	}

	bool PoolStore::Knows(ActorId a_actor) const
	{
		return m_entries.contains(a_actor) || m_emptied.contains(a_actor);
	}

	std::uint32_t PoolStore::Seq(ActorId a_actor) const
	{
		const auto it = m_entries.find(a_actor);
		return it != m_entries.end() ? it->second.seq : 0;
	}

	void PoolStore::Set(ActorId a_actor, const Pools& a_pools)
	{
		if (a_actor == 0) {
			return;
		}
		if (a_pools.Empty()) {
			// only somebody who was in here: nothing said about an unknown actor may
			// hide what StorageUtil holds for her
			if (m_entries.erase(a_actor) > 0) {
				m_emptied.insert(a_actor);
			}
			m_leaving.erase(a_actor);
			return;
		}
		if (++m_seq == 0) {
			m_seq = 1;  // 0 means "she holds nothing"
		}
		auto& entry = m_entries[a_actor];
		entry.pools = a_pools;
		entry.seq = m_seq;
		m_emptied.erase(a_actor);
	}

	bool PoolStore::Import(ActorId a_actor, const Pools& a_pools)
	{
		if (a_actor == 0 || a_pools.Empty() || Knows(a_actor)) {
			return false;
		}
		Set(a_actor, a_pools);
		return true;
	}

	void PoolStore::MarkChecked(ActorId a_actor, float a_now)
	{
		const auto it = m_entries.find(a_actor);
		if (it != m_entries.end()) {
			it->second.pools.checked = a_now;
		}
	}

	void PoolStore::SkipHour(ActorId a_actor, float a_now)
	{
		const auto it = m_entries.find(a_actor);
		if (it != m_entries.end()) {
			float& checked = it->second.pools.checked;
			checked = checked > 0.0f ? std::min(checked + 1.0f / 24.0f, a_now) : a_now;
		}
	}

	void PoolStore::Reset(ActorId a_actor)
	{
		if (a_actor == 0) {
			return;
		}
		m_entries.erase(a_actor);
		m_emptied.insert(a_actor);
		m_leaving.erase(a_actor);
	}

	void PoolStore::Erase(ActorId a_actor)
	{
		m_entries.erase(a_actor);
		m_emptied.erase(a_actor);
		m_leaving.erase(a_actor);
	}

	void PoolStore::Clear()
	{
		m_entries.clear();
		m_emptied.clear();
		m_leaving.clear();
	}

	void PoolStore::SetLeaving(ActorId a_actor, int a_hole, float a_amount)
	{
		// only for somebody who holds something: nobody else has an expulsion to end it
		if (a_hole < 1 || a_hole > 3 || !(a_amount > 0.0f) || !m_entries.contains(a_actor)) {
			m_leaving.erase(a_actor);
			return;
		}
		m_leaving[a_actor] = Leaving{ a_hole, a_amount };
	}

	Pools PoolStore::Meter(ActorId a_actor) const
	{
		const Pools pools = Get(a_actor);
		const auto  it = m_leaving.find(a_actor);
		return it != m_leaving.end() ? Metered(pools, it->second.hole, it->second.amount) : pools;
	}

	std::vector<ActorId> PoolStore::Actors() const
	{
		std::vector<ActorId> actors;
		actors.reserve(m_entries.size());
		for (const auto& [actor, entry] : m_entries) {
			actors.push_back(actor);
		}
		std::sort(actors.begin(), actors.end());
		return actors;
	}

	std::vector<ActorId> PoolStore::Emptied() const
	{
		std::vector<ActorId> actors{ m_emptied.begin(), m_emptied.end() };
		std::sort(actors.begin(), actors.end());
		return actors;
	}

	ActorId PoolStore::NextFilled(ActorId a_after, const std::function<bool(ActorId)>& a_pick) const
	{
		for (const auto actor : Actors()) {
			if (actor > a_after && m_entries.at(actor).pools.HasCum() && a_pick(actor)) {
				return actor;
			}
		}
		return 0;
	}

	void PoolStore::Save(std::vector<std::uint8_t>& a_out) const
	{
		Put(a_out, static_cast<std::uint32_t>(m_entries.size()));
		for (const auto actor : Actors()) {
			const Pools& p = m_entries.at(actor).pools;
			Put(a_out, actor);
			for (const float value : { p.vag, p.anal, p.oral, p.shown, p.lastVag, p.lastAnal, p.lastOral, p.overflow, p.checked }) {
				Put(a_out, value);
			}
		}
		Put(a_out, static_cast<std::uint32_t>(m_emptied.size()));
		for (const auto actor : Emptied()) {
			Put(a_out, actor);
		}
	}

	bool PoolStore::Load(std::span<const std::uint8_t> a_bytes, const Resolver& a_resolve, std::uint32_t a_version)
	{
		Clear();
		Reader        in{ a_bytes };
		std::uint32_t count = 0;
		if (!in.Get(count) || count > kMaxSavedActors) {
			return false;
		}
		for (std::uint32_t i = 0; i < count; ++i) {
			ActorId saved = 0;
			Pools   p;
			in.Get(saved);
			for (float* value : { &p.vag, &p.anal, &p.oral, &p.shown, &p.lastVag, &p.lastAnal, &p.lastOral, &p.overflow }) {
				in.Get(*value);
			}
			if (a_version >= 2) {
				in.Get(p.checked);
			}
			if (!in.Ok()) {
				Clear();
				return false;
			}
			if (a_version < 3) {
				p = Scaled(p, kLegacyMl);
			}
			const ActorId actor = a_resolve ? a_resolve(saved) : saved;
			if (actor != 0) {
				Set(actor, p);
			}
		}
		if (!in.Get(count) || count > kMaxSavedActors) {
			Clear();
			return false;
		}
		for (std::uint32_t i = 0; i < count; ++i) {
			ActorId saved = 0;
			if (!in.Get(saved)) {
				Clear();
				return false;
			}
			const ActorId actor = a_resolve ? a_resolve(saved) : saved;
			if (actor != 0 && !m_entries.contains(actor)) {
				m_emptied.insert(actor);
			}
		}
		return true;
	}

	// ---- JobQueue -------------------------------------------------------------------

	bool SameName(std::string_view a_left, std::string_view a_right)
	{
		return a_left.size() == a_right.size() &&
		       std::equal(a_left.begin(), a_left.end(), a_right.begin(), [](unsigned char a, unsigned char b) {
				   return std::tolower(a) == std::tolower(b);
			   });
	}

	void JobQueue::SetExecutors(int a_count)
	{
		m_executors = std::clamp(a_count, 0, 128);
		m_dead.clear();
	}

	void JobQueue::DisableSlot(int a_slot, std::uint64_t a_now)
	{
		if (std::find(m_dead.begin(), m_dead.end(), a_slot) == m_dead.end()) {
			m_dead.push_back(a_slot);
		}
		for (auto& [id, job] : m_jobs) {
			if (job.state == JobState::kAssigned && job.slot == a_slot) {
				job.state = JobState::kReady;
				job.slot = -1;
				job.stamp = a_now;
			}
		}
		Dispatch(a_now);
	}

	std::uint32_t JobQueue::Enqueue(const JobSpec& a_spec, bool a_started, std::uint64_t a_now)
	{
		if (a_spec.actor == 0) {
			return 0;
		}
		// a mod that sends fills faster than they play: the amount joins the fill
		// that is already waiting for her instead of taking a place of its own
		if (a_spec.kind == JobKind::kFill && a_spec.canWait && a_spec.hole == 0) {
			for (auto& [id, job] : m_jobs) {
				if (job.state == JobState::kReady && job.actor == a_spec.actor && job.kind == JobKind::kFill &&
					job.hole == 0 && job.mask == a_spec.mask && SameName(job.callback, a_spec.callback)) {
					job.amount += a_spec.amount;
					return id;
				}
			}
		}
		if (m_jobs.size() >= kMaxJobs) {
			return 0;
		}
		Job job;
		static_cast<JobSpec&>(job) = a_spec;
		job.id = m_nextId++;
		if (m_nextId == 0) {
			m_nextId = 1;
		}
		job.state = a_started ? JobState::kReady : JobState::kQueued;
		job.stamp = a_now;
		const std::uint32_t id = job.id;
		m_jobs.insert_or_assign(id, std::move(job));
		if (a_started) {
			Dispatch(a_now);
		}
		return id;
	}

	int JobQueue::StartQueued(int a_group, std::uint64_t a_now)
	{
		int started = 0;
		for (auto& [id, job] : m_jobs) {
			const bool inGroup = (job.kind == JobKind::kAbsorb) == (a_group == 1);
			// one nobody started in time is left for Dispatch to drop
			if (job.state == JobState::kQueued && inGroup && a_now - job.stamp <= kStartTimeoutMs) {
				job.state = JobState::kReady;
				job.stamp = a_now;
				++started;
			}
		}
		Dispatch(a_now);
		return started;
	}

	void JobQueue::Dispatch(std::uint64_t a_now)
	{
		// Dropped, not forgotten: whoever waits for the callback gets it. A job that
		// was reported and is still here was not sent (the scripts forget it first).
		for (auto& [id, job] : m_jobs) {
			const std::uint64_t age = a_now - job.stamp;
			if ((job.state == JobState::kQueued && age > kStartTimeoutMs) || (job.state == JobState::kReported && age > kReportTimeoutMs)) {
				Drop(job, a_now);
			}
		}

		// actors a job is on, and actors an earlier job in the queue is waiting for
		std::unordered_set<ActorId> taken;
		for (const auto& [id, job] : m_jobs) {
			if (job.state == JobState::kAssigned || job.state == JobState::kRunning) {
				taken.insert(job.actor);
			}
		}
		for (auto& [id, job] : m_jobs) {
			if (job.state != JobState::kReady) {
				continue;
			}
			if (taken.contains(job.actor)) {
				if (!job.canWait && IsBusy(job.actor)) {
					Drop(job, a_now);
				}
				continue;
			}
			taken.insert(job.actor);  // whoever comes after waits behind this one
			const int slot = FreeSlot();
			if (slot < 0) {
				continue;
			}
			job.state = JobState::kAssigned;
			job.slot = slot;
			job.stamp = a_now;
			Wake(slot);
		}
		std::erase_if(m_jobs, [](const auto& a_entry) {
			return a_entry.second.state == JobState::kDropped && a_entry.second.callback.empty();
		});

		for (auto& [id, job] : m_jobs) {
			if (job.state == JobState::kAssigned && a_now - job.stamp > kRewakeMs) {
				job.stamp = a_now;
				Wake(job.slot);
			}
		}
	}

	int JobQueue::NextWake()
	{
		if (m_wake.empty()) {
			return -1;
		}
		const int slot = m_wake.front();
		m_wake.erase(m_wake.begin());
		return slot;
	}

	std::uint32_t JobQueue::NextDropped(std::uint64_t a_now)
	{
		for (auto& [id, job] : m_jobs) {
			if (job.state == JobState::kDropped) {
				job.state = JobState::kReported;
				job.stamp = a_now;
				return id;
			}
		}
		return 0;
	}

	void JobQueue::Forget(std::uint32_t a_id)
	{
		const auto it = m_jobs.find(a_id);
		if (it != m_jobs.end() && (it->second.state == JobState::kReported || it->second.state == JobState::kDropped)) {
			m_jobs.erase(it);
		}
	}

	std::uint32_t JobQueue::TakeJob(int a_slot, std::uint64_t a_now)
	{
		for (auto& [id, job] : m_jobs) {
			if (job.state == JobState::kAssigned && job.slot == a_slot) {
				job.state = JobState::kRunning;
				job.stamp = a_now;
				job.orphanSince = 0;
				return id;
			}
		}
		return 0;
	}

	void JobQueue::FinishJob(int a_slot, std::uint32_t a_id, std::uint64_t a_now)
	{
		const auto it = m_jobs.find(a_id);
		if (it != m_jobs.end() && it->second.slot == a_slot &&
			(it->second.state == JobState::kRunning || it->second.state == JobState::kAssigned)) {
			m_jobs.erase(it);
		}
		Dispatch(a_now);
	}

	int JobQueue::Cancel(ActorId a_actor, std::uint64_t a_now)
	{
		int hit = 0;
		for (auto& [id, job] : m_jobs) {
			if (a_actor != 0 && job.actor != a_actor) {
				continue;
			}
			switch (job.state) {
			case JobState::kQueued:
			case JobState::kReady:
			case JobState::kAssigned:
				Drop(job, a_now);
				++hit;
				break;
			case JobState::kRunning:
				job.cancelRequested = true;
				++hit;
				break;
			default:
				break;
			}
		}
		Dispatch(a_now);  // forgets the dropped ones nobody waits for, and uses the executors they freed
		return hit;
	}

	void JobQueue::Reconcile(int a_slot, std::uint32_t a_running, std::uint64_t a_now)
	{
		const std::uint64_t now = std::max<std::uint64_t>(a_now, 1);
		bool                removed = false;
		for (auto it = m_jobs.begin(); it != m_jobs.end();) {
			Job& job = it->second;
			if (job.state != JobState::kRunning || job.slot != a_slot) {
				++it;
			} else if (job.id == a_running) {
				job.orphanSince = 0;
				++it;
			} else if (job.orphanSince == 0) {
				// once is not proof: the executor may be between taking the job and
				// noting its id
				job.orphanSince = now;
				++it;
			} else if (now - job.orphanSince >= kOrphanMs) {
				it = m_jobs.erase(it);
				removed = true;
			} else {
				++it;
			}
		}
		if (removed) {
			Dispatch(a_now);
		}
	}

	const Job* JobQueue::Find(std::uint32_t a_id) const
	{
		const auto it = m_jobs.find(a_id);
		return it != m_jobs.end() ? &it->second : nullptr;
	}

	bool JobQueue::IsBusy(ActorId a_actor) const
	{
		return std::any_of(m_jobs.begin(), m_jobs.end(), [&](const auto& a_entry) {
			const Job& job = a_entry.second;
			return job.actor == a_actor && (job.state == JobState::kAssigned || job.state == JobState::kRunning);
		});
	}

	bool JobQueue::AnyBusy() const
	{
		return std::any_of(m_jobs.begin(), m_jobs.end(), [](const auto& a_entry) {
			return a_entry.second.state == JobState::kAssigned || a_entry.second.state == JobState::kRunning;
		});
	}

	std::vector<Job> JobQueue::Jobs() const
	{
		std::vector<Job> jobs;
		jobs.reserve(m_jobs.size());
		for (const auto& [id, job] : m_jobs) {
			jobs.push_back(job);
		}
		return jobs;
	}

	void JobQueue::Clear()
	{
		m_jobs.clear();
		m_wake.clear();
		m_dead.clear();
		m_nextId = 1;
	}

	void JobQueue::Drop(Job& a_job, std::uint64_t a_now)
	{
		a_job.state = JobState::kDropped;
		a_job.slot = -1;
		a_job.stamp = a_now;
	}

	int JobQueue::FreeSlot() const
	{
		for (int slot = 0; slot < m_executors; ++slot) {
			if (std::find(m_dead.begin(), m_dead.end(), slot) != m_dead.end()) {
				continue;
			}
			const bool used = std::any_of(m_jobs.begin(), m_jobs.end(), [&](const auto& a_entry) {
				const Job& job = a_entry.second;
				return job.slot == slot && (job.state == JobState::kAssigned || job.state == JobState::kRunning);
			});
			if (!used) {
				return slot;
			}
		}
		return -1;
	}

	void JobQueue::Wake(int a_slot)
	{
		if (std::find(m_wake.begin(), m_wake.end(), a_slot) == m_wake.end()) {
			m_wake.push_back(a_slot);
		}
	}

	void JobQueue::Save(std::vector<std::uint8_t>& a_out) const
	{
		Put(a_out, m_nextId);
		Put(a_out, static_cast<std::uint32_t>(m_jobs.size()));
		// a reported job too: the script that is about to send its callback is saved
		// in the middle of it, and asks for the job by its id when it goes on
		for (const auto& [id, job] : m_jobs) {
			Put(a_out, job.id);
			Put(a_out, job.actor);
			Put(a_out, static_cast<std::uint8_t>(job.kind));
			Put(a_out, static_cast<std::uint8_t>(job.state));
			Put(a_out, static_cast<std::uint8_t>(job.canWait));
			Put(a_out, static_cast<std::uint8_t>(job.cancelRequested));
			Put(a_out, static_cast<std::int32_t>(job.mask));
			Put(a_out, static_cast<std::int32_t>(job.slot));
			Put(a_out, static_cast<std::int32_t>(job.animate));
			Put(a_out, static_cast<std::int32_t>(job.hole));
			Put(a_out, job.amount);
			Put(a_out, job.time);
			Put(a_out, job.target);
			const auto length = static_cast<std::uint16_t>(std::min(job.callback.size(), kMaxCallback));
			Put(a_out, length);
			a_out.insert(a_out.end(), job.callback.begin(), job.callback.begin() + length);
		}
	}

	bool JobQueue::Load(std::span<const std::uint8_t> a_bytes, const Resolver& a_resolve, std::uint64_t a_now, std::uint32_t a_version)
	{
		Clear();
		Reader        in{ a_bytes };
		std::uint32_t nextId = 1;
		std::uint32_t count = 0;
		if (!in.Get(nextId) || !in.Get(count) || count > kMaxSavedJobs) {
			return false;
		}
		for (std::uint32_t i = 0; i < count; ++i) {
			Job           job;
			std::uint8_t  kind = 0, state = 0, canWait = 0, cancel = 0;
			std::int32_t  mask = 0, slot = -1, animate = 0, hole = 0;
			std::uint16_t length = 0;
			in.Get(job.id);
			in.Get(job.actor);
			in.Get(kind);
			in.Get(state);
			in.Get(canWait);
			in.Get(cancel);
			in.Get(mask);
			in.Get(slot);
			in.Get(animate);
			in.Get(hole);
			in.Get(job.amount);
			in.Get(job.time);
			in.Get(job.target);
			in.Get(length);
			if (!in.Ok() || length > kMaxCallback || !in.GetText(job.callback, length)) {
				Clear();
				return false;
			}
			if (kind > static_cast<std::uint8_t>(JobKind::kAbsorb) || state > static_cast<std::uint8_t>(JobState::kReported) || job.id == 0) {
				continue;
			}
			job.actor = a_resolve ? a_resolve(job.actor) : job.actor;
			if (job.actor == 0) {
				continue;  // her form is gone, and with it whoever waited for the callback
			}
			job.kind = static_cast<JobKind>(kind);
			job.state = static_cast<JobState>(state);
			job.canWait = canWait != 0;
			job.cancelRequested = cancel != 0;
			job.mask = mask;
			job.slot = slot;
			job.animate = animate;
			job.hole = hole;
			if (a_version < 2) {
				job.amount *= kLegacyMl;
				if (job.target > 0.0f) {
					job.target *= kLegacyMl;
				}
			}
			// an assigned job's wake is saved with the scripts, but if it is not,
			// the first Dispatch sends another (stamp 0 = long overdue)
			job.stamp = job.state == JobState::kAssigned ? 0 : a_now;
			const std::uint32_t id = job.id;
			nextId = std::max(nextId, id + 1);
			m_jobs.insert_or_assign(id, std::move(job));
		}
		m_nextId = std::max<std::uint32_t>(nextId, 1);
		return true;
	}
}
