#include "Papyrus.h"

#include "EngineState.h"

// The engine natives of FHUNative.psc: pools, jobs and the hourly plan. They only
// keep the books. Everything the player sees (ramps, animations, messages,
// callbacks) is still done by the scripts, which also copy every pool change to
// the StorageUtil keys other mods read.
//
// The store holds millilitres; the scripts, and the other mods that call them, count
// in steps of belly (core/Engine.h). So every amount a native takes or answers is in
// steps, and the store is read and written through PoolsOf and ChangeSteps, which
// turn one into the other with EngineState::Unit().
//
// A native that is not bound (the DLL is missing) answers 0, false, None or an
// empty array in Papyrus, so every "nothing" below is one of those: a script
// loop over NextWake or NextDropped ends at once without the DLL.

namespace Papyrus
{
	namespace
	{
		constexpr auto kScript = "FHUNative"sv;

		using Tag = RE::StaticFunctionTag;
		using EngineState::NowMs;
		using EngineState::With;

		Core::ActorId Id(const RE::Actor* a_actor)
		{
			return a_actor ? a_actor->GetFormID() : 0;
		}

		float Clean(float a_value)
		{
			return std::isfinite(a_value) ? a_value : 0.0f;
		}

		std::vector<float> Values(const Core::Pools& a_pools)
		{
			return { a_pools.vag, a_pools.anal, a_pools.oral, a_pools.shown, a_pools.lastVag, a_pools.lastAnal, a_pools.lastOral, a_pools.overflow };
		}

		// millilitres for one step
		float Unit()
		{
			return EngineState::Unit();
		}

		// what she holds, in steps
		Core::Pools PoolsOf(const RE::Actor* a_actor)
		{
			return Core::Divided(With([&](Core::PoolStore& a_pools, Core::JobQueue&) { return a_pools.Get(Id(a_actor)); }), Unit());
		}

		// PoolStore::Change on her pools in steps. What a_change leaves alone keeps its
		// millilitres to the last digit.
		template <class F>
		void ChangeSteps(Core::PoolStore& a_pools, Core::ActorId a_actor, F&& a_change)
		{
			const float unit = Unit();
			a_pools.Change(a_actor, [&](Core::Pools& a_ml) {
				const Core::Pools before = Core::Divided(a_ml, unit);
				Core::Pools       steps = before;
				a_change(steps);
				a_ml = Core::ScaledBack(a_ml, before, steps, unit);
			});
		}

		// ---- pools ------------------------------------------------------------------

		std::vector<float> GetPools(Tag*, RE::Actor* a_actor)
		{
			return Values(PoolsOf(a_actor));
		}

		float GetPool(Tag*, RE::Actor* a_actor, std::int32_t a_index)
		{
			const auto values = Values(PoolsOf(a_actor));
			return a_index >= 0 && a_index < static_cast<std::int32_t>(values.size()) ? values[a_index] : 0.0f;
		}

		std::int32_t GetPoolSeq(Tag*, RE::Actor* a_actor)
		{
			return With([&](Core::PoolStore& a_pools, Core::JobQueue&) {
				return static_cast<std::int32_t>(a_pools.Seq(Id(a_actor)) & 0x7FFFFFFF);
			});
		}

		bool KnowsActor(Tag*, RE::Actor* a_actor)
		{
			return With([&](Core::PoolStore& a_pools, Core::JobQueue&) { return a_pools.Knows(Id(a_actor)); });
		}

		bool ImportPools(Tag*, RE::Actor* a_actor, float a_vag, float a_anal, float a_oral, float a_shown, float a_lastVag, float a_lastAnal, float a_lastOral, float a_overflow)
		{
			Core::Pools pools;
			pools.vag = std::max(Clean(a_vag), 0.0f);
			pools.anal = std::max(Clean(a_anal), 0.0f);
			pools.oral = std::max(Clean(a_oral), 0.0f);
			pools.shown = std::max(Clean(a_shown), 0.0f);
			pools.lastVag = std::max(Clean(a_lastVag), 0.0f);
			pools.lastAnal = std::max(Clean(a_lastAnal), 0.0f);
			pools.lastOral = std::max(Clean(a_lastOral), 0.0f);
			pools.overflow = std::max(Clean(a_overflow), 0.0f);
			pools = Core::Scaled(pools, Unit());  // StorageUtil holds steps
			const bool taken = With([&](Core::PoolStore& a_pools, Core::JobQueue&) { return a_pools.Import(Id(a_actor), pools); });
			if (taken) {
				logger::info("{:08X}: pools taken over from StorageUtil: vaginal {:.1f} ml, anal {:.1f} ml, oral {:.1f} ml", Id(a_actor), pools.vag, pools.anal, pools.oral);
			}
			return taken;
		}

		void ForgetActor(Tag*, RE::Actor* a_actor)
		{
			With([&](Core::PoolStore& a_pools, Core::JobQueue&) { a_pools.Reset(Id(a_actor)); });
			EngineState::UnitIdleCheck();
		}

		// The scripts can only reset an actor who is in memory. One who is not still
		// has her belly on her, so her cum stays with her: StorageUtil's copy is taken
		// over again when she is back, and leaves her the usual way.
		void ForgetAllActors(Tag*)
		{
			With([&](Core::PoolStore& a_pools, Core::JobQueue&) {
				for (const auto actor : a_pools.Actors()) {
					if (RE::TESForm::LookupByID<RE::Actor>(actor)) {
						a_pools.Reset(actor);
					} else {
						a_pools.Erase(actor);
					}
				}
			});
			EngineState::UnitIdleCheck();
		}

		// Without this the store would only ever grow: actors whose reference is gone
		// (deleted, or out of memory) leave it, the emptied ones at once, the others
		// 30 game days after their last fill. Nothing is lost with them. StorageUtil's
		// copy, which is wiped for the emptied, is taken over again should one return.
		std::int32_t PruneActors(Tag*, float a_now)
		{
			constexpr float kDays = 30.0f;
			return With([&](Core::PoolStore& a_pools, Core::JobQueue& a_jobs) {
				const auto gone = [&](Core::ActorId a_actor) {
					return !a_jobs.IsBusy(a_actor) && !RE::TESForm::LookupByID<RE::Actor>(a_actor);
				};
				std::int32_t pruned = 0;
				for (const auto actor : a_pools.Actors()) {
					const Core::Pools p = a_pools.Get(actor);
					const float       last = std::max({ p.lastVag, p.lastAnal, p.lastOral });
					if (last + kDays < a_now && gone(actor)) {
						a_pools.Erase(actor);
						++pruned;
					}
				}
				for (const auto actor : a_pools.Emptied()) {
					if (gone(actor)) {
						a_pools.Erase(actor);
					}
				}
				if (pruned > 0) {
					logger::info("forgot {} actors whose reference is gone", pruned);
				}
				return pruned;
			});
		}

		// The scripts' hourly list loses an actor when the game unloads her; these two are
		// how she gets back on it. Not somebody a job is on: the job lists her itself, or
		// takes her off.
		RE::Actor* NextFilled(Tag*, RE::Actor* a_after)
		{
			return With([&](Core::PoolStore& a_pools, Core::JobQueue& a_jobs) {
				const auto next = a_pools.NextFilled(Id(a_after), [&](Core::ActorId a_actor) {
					const auto* actor = RE::TESForm::LookupByID<RE::Actor>(a_actor);
					return actor && !actor->IsDisabled() && !actor->IsDeleted() && !actor->IsDead() && !a_jobs.IsBusy(a_actor);
				});
				return next != 0 ? RE::TESForm::LookupByID<RE::Actor>(next) : nullptr;
			});
		}

		// Here, disabled or unloaded, only not dead: somebody to go on looking for.
		// PruneActors ends that for one whose reference is gone for good.
		bool AnyoneFilled(Tag*)
		{
			return With([&](Core::PoolStore& a_pools, Core::JobQueue&) {
				return a_pools.NextFilled(0, [](Core::ActorId a_actor) {
					const auto* actor = RE::TESForm::LookupByID<RE::Actor>(a_actor);
					return !actor || !actor->IsDead();
				}) != 0;
			});
		}

		std::vector<float> Fill(Tag*, RE::Actor* a_actor, std::int32_t a_mask, float a_amount, std::int32_t a_belted, float a_now, float a_poolMax, float a_oralMax)
		{
			std::vector<float> out(10, 0.0f);
			if (!a_actor) {
				return out;
			}
			With([&](Core::PoolStore& a_pools, Core::JobQueue&) {
				ChangeSteps(a_pools, Id(a_actor), [&](Core::Pools& p) {
					const auto r = Core::Fill(p, a_mask, Clean(a_amount), a_belted, Clean(a_now), Clean(a_poolMax), Clean(a_oralMax));
					out = { r.changed ? 1.0f : 0.0f, r.before.vag, r.before.anal, r.before.oral, p.vag, p.anal, p.oral, r.before.shown, r.target, r.bursting ? 1.0f : 0.0f };
				});
			});
			return out;
		}

		std::vector<float> FillSpill(Tag*, RE::Actor* a_actor, std::int32_t a_mask, float a_amount, std::int32_t a_belted, float a_now, float a_poolMax, float a_oralMax, std::int32_t a_exits)
		{
			std::vector<float> out(12, 0.0f);
			if (!a_actor) {
				return out;
			}
			With([&](Core::PoolStore& a_pools, Core::JobQueue&) {
				ChangeSteps(a_pools, Id(a_actor), [&](Core::Pools& p) {
					const auto r = Core::Fill(p, a_mask, Clean(a_amount), a_belted, Clean(a_now), Clean(a_poolMax), Clean(a_oralMax), a_exits);
					out = { r.changed ? 1.0f : 0.0f, r.before.vag, r.before.anal, r.before.oral, p.vag, p.anal, p.oral, r.before.shown, r.target, r.bursting ? 1.0f : 0.0f,
						r.outAnus, r.outMouth };
				});
			});
			return out;
		}

		std::vector<float> CommitFill(Tag*, RE::Actor* a_actor, float a_drawn, float a_poolMax)
		{
			std::vector<float> out(5, 0.0f);
			if (!a_actor) {
				return out;
			}
			With([&](Core::PoolStore& a_pools, Core::JobQueue&) {
				ChangeSteps(a_pools, Id(a_actor), [&](Core::Pools& p) {
					const bool redraw = Core::CommitFill(p, Clean(a_drawn), Clean(a_poolMax));
					out = { redraw ? 1.0f : 0.0f, p.vag, p.anal, p.oral, p.shown };
				});
			});
			return out;
		}

		std::vector<float> Drain(Tag*, RE::Actor* a_actor, std::int32_t a_hole, float a_amount)
		{
			std::vector<float> out(4, 0.0f);
			if (!a_actor || a_hole < 1 || a_hole > 3) {
				return out;
			}
			With([&](Core::PoolStore& a_pools, Core::JobQueue&) {
				ChangeSteps(a_pools, Id(a_actor), [&](Core::Pools& p) {
					const bool emptied = Core::Drain(p, a_hole, std::max(Clean(a_amount), 0.0f), Core::EmptyBelow(Unit()));
					out = { emptied ? 1.0f : 0.0f, p.vag, p.anal, p.oral };
				});
				// what the meters saw leaving has left: in the same step, so that no reading
				// in between takes it off twice
				a_pools.SetLeaving(Id(a_actor), 0, 0.0f);
			});
			EngineState::UnitIdleCheck();
			return out;
		}

		// ---- for the meters of other mods ---------------------------------------------
		// A widget reads sr_inflateQuest's percentages, and the pools drop only at the end of
		// an expulsion. With these two it falls in between: the expulsion says how much has
		// left so far, and the percentages are read through GetMeter (Core::Metered). The
		// pools, and everything the scripts count with, stay as they are.

		void SetLeaving(Tag*, RE::Actor* a_actor, std::int32_t a_hole, float a_amount)
		{
			With([&](Core::PoolStore& a_pools, Core::JobQueue&) { a_pools.SetLeaving(Id(a_actor), a_hole, Clean(a_amount) * Unit()); });
			EngineState::UnitIdleCheck();
		}

		// GetPool for indexes 0 to 3, as a meter shows them
		float GetMeter(Tag*, RE::Actor* a_actor, std::int32_t a_index)
		{
			const auto values = Values(Core::Divided(With([&](Core::PoolStore& a_pools, Core::JobQueue&) { return a_pools.Meter(Id(a_actor)); }), Unit()));
			return a_index >= 0 && a_index < static_cast<std::int32_t>(values.size()) ? values[a_index] : 0.0f;
		}

		std::vector<float> SetPool(Tag*, RE::Actor* a_actor, std::int32_t a_hole, float a_amount, float a_now, float a_poolMax, float a_oralMax)
		{
			std::vector<float> out(5, 0.0f);
			if (!a_actor || a_hole < 1 || a_hole > 3) {
				return out;
			}
			With([&](Core::PoolStore& a_pools, Core::JobQueue& a_jobs) {
				if (a_jobs.IsBusy(Id(a_actor))) {
					return;
				}
				ChangeSteps(a_pools, Id(a_actor), [&](Core::Pools& p) {
					const bool bursting = Core::SetPool(p, a_hole, std::max(Clean(a_amount), 0.0f), Clean(a_now), Clean(a_poolMax), Clean(a_oralMax),
						Core::EmptyBelow(Unit()));
					out = { 1.0f, p.vag, p.anal, p.oral, bursting ? 1.0f : 0.0f };
				});
			});
			return out;
		}

		std::vector<float> ResolveOverflow(Tag*, RE::Actor* a_actor, float a_now, float a_poolMax)
		{
			std::vector<float> out(4, 0.0f);
			if (!a_actor) {
				return out;
			}
			With([&](Core::PoolStore& a_pools, Core::JobQueue&) {
				if (!a_pools.Has(Id(a_actor))) {
					return;
				}
				ChangeSteps(a_pools, Id(a_actor), [&](Core::Pools& p) {
					const auto r = Core::ResolveOverflow(p, Clean(a_now), Clean(a_poolMax));
					out = { r.pending, r.moved, p.anal, p.vag };
				});
			});
			return out;
		}

		std::vector<float> Digest(Tag*, RE::Actor* a_actor, float a_rate, float a_ratio, float a_now, float a_poolMax, std::int32_t a_steps)
		{
			std::vector<float> out(5, 0.0f);
			if (!a_actor) {
				return out;
			}
			With([&](Core::PoolStore& a_pools, Core::JobQueue&) {
				if (!a_pools.Has(Id(a_actor))) {
					return;
				}
				ChangeSteps(a_pools, Id(a_actor), [&](Core::Pools& p) {
					const auto r = Core::DigestSteps(p, std::max(Clean(a_rate), 0.0f), std::clamp(Clean(a_ratio), 0.0f, 1.0f), Clean(a_now), Clean(a_poolMax),
						std::min(a_steps, Core::kMaxSkippedHours), Core::EmptyBelow(Unit()));
					out = { r.done ? 1.0f : 0.0f, r.toAnal, r.removed, p.anal, p.oral };
				});
			});
			return out;
		}

		float FillGap(Tag*, RE::Actor* a_actor, std::int32_t a_hole, float a_target, float a_poolMax, float a_oralMax)
		{
			return Core::FillGap(PoolsOf(a_actor), a_hole, Clean(a_target), Clean(a_poolMax), Clean(a_oralMax));
		}

		std::vector<float> PlanHours(Tag*, RE::Actor* a_actor, std::int32_t a_plugged, float a_now, float a_minHours, std::int32_t a_mode, float a_poolMax, float a_oralMax,
			float a_leaveVag, float a_leaveAnal, float a_leaveOral, float a_digestRatio)
		{
			std::vector<float> out(7, 0.0f);
			if (!a_actor) {
				return out;
			}
			Core::TickRules rules;
			rules.minHours = Clean(a_minHours);
			rules.noDeflation = (a_mode & 1) != 0;
			rules.absorb = (a_mode & 2) != 0;
			rules.digest = (a_mode & 4) != 0;
			rules.skippedHours = (a_mode & 8) != 0;
			rules.poolMax = Clean(a_poolMax);
			rules.oralMax = Clean(a_oralMax);
			rules.leaveVag = std::max(Clean(a_leaveVag), 0.0f);
			rules.leaveAnal = std::max(Clean(a_leaveAnal), 0.0f);
			rules.leaveOral = std::max(Clean(a_leaveOral), 0.0f);
			rules.emptyBelow = Core::EmptyBelow(Unit());
			rules.digestRatio = std::clamp(Clean(a_digestRatio), 0.0f, 1.0f);
			const float now = Clean(a_now);
			With([&](Core::PoolStore& a_pools, Core::JobQueue&) {
				if (!a_pools.Has(Id(a_actor))) {
					return;
				}
				const auto plan = Core::PlanHours(Core::Divided(a_pools.Get(Id(a_actor)), Unit()), a_plugged, now, rules, EngineState::Roll);
				a_pools.MarkChecked(Id(a_actor), now);
				out = { static_cast<float>(plan.bits), static_cast<float>(plan.hours), plan.vag, plan.anal, plan.oral, static_cast<float>(plan.digestSteps), plan.digestAt };
			});
			return out;
		}

		// No check now. One actor: this hour is lost. Nobody named: everyone, up to now.
		void SkipHours(Tag*, RE::Actor* a_actor, float a_now)
		{
			const float now = Clean(a_now);
			With([&](Core::PoolStore& a_pools, Core::JobQueue&) {
				if (a_actor) {
					a_pools.SkipHour(Id(a_actor), now);
					return;
				}
				for (const auto actor : a_pools.Actors()) {
					a_pools.MarkChecked(actor, now);
				}
			});
		}

		// ---- jobs -------------------------------------------------------------------

		const char* Name(Core::JobKind a_kind)
		{
			switch (a_kind) {
			case Core::JobKind::kFill:
				return "fill";
			case Core::JobKind::kExpel:
				return "expel";
			default:
				return "absorb";
			}
		}

		const char* Name(Core::JobState a_state)
		{
			switch (a_state) {
			case Core::JobState::kQueued:
				return "queued";
			case Core::JobState::kReady:
				return "waiting";
			case Core::JobState::kAssigned:
				return "assigned";
			case Core::JobState::kRunning:
				return "running";
			case Core::JobState::kDropped:
				return "dropped";
			default:
				return "reported";
			}
		}

		void SetExecutors(Tag*, std::int32_t a_count)
		{
			With([&](Core::PoolStore&, Core::JobQueue& a_jobs) {
				a_jobs.SetExecutors(a_count);
				a_jobs.Dispatch(NowMs());
			});
		}

		std::int32_t Enqueue(Tag*, RE::Actor* a_actor, std::int32_t a_kind, std::int32_t a_mask, float a_amount, float a_time, RE::BSFixedString a_callback,
			std::int32_t a_animate, bool a_canWait, std::int32_t a_hole, float a_target, bool a_started)
		{
			if (!a_actor || a_kind < 0 || a_kind > 2) {
				return 0;
			}
			Core::JobSpec spec;
			spec.actor = Id(a_actor);
			spec.kind = static_cast<Core::JobKind>(a_kind);
			spec.mask = a_mask;
			// a job waits in millilitres: what it brings or takes is the same cum whatever
			// a step is by the time it runs
			const float unit = Unit();
			spec.amount = Clean(a_amount) * unit;
			spec.time = Clean(a_time);
			spec.animate = a_animate;
			spec.canWait = a_canWait;
			spec.hole = a_hole;
			spec.target = Clean(a_target);
			if (spec.target > 0.0f) {
				spec.target *= unit;
			}
			spec.callback = a_callback.c_str() ? a_callback.c_str() : "";
			const auto id = With([&](Core::PoolStore&, Core::JobQueue& a_jobs) { return a_jobs.Enqueue(spec, a_started, NowMs()); });
			if (id == 0) {
				logger::warn("a {} for {:08X} was refused: the queue is full", Name(spec.kind), spec.actor);
			} else {
				logger::debug("job {}: {} for {:08X}, mask {}, {:.1f} ml", id, Name(spec.kind), spec.actor, spec.mask, spec.amount);
			}
			return static_cast<std::int32_t>(id);
		}

		std::int32_t StartQueued(Tag*, std::int32_t a_group)
		{
			return With([&](Core::PoolStore&, Core::JobQueue& a_jobs) { return a_jobs.StartQueued(a_group, NowMs()); });
		}

		void DispatchJobs(Tag*)
		{
			With([&](Core::PoolStore&, Core::JobQueue& a_jobs) { a_jobs.Dispatch(NowMs()); });
		}

		// executor index + 1, 0 = nobody to wake
		std::int32_t NextWake(Tag*)
		{
			return With([&](Core::PoolStore&, Core::JobQueue& a_jobs) { return a_jobs.NextWake() + 1; });
		}

		std::int32_t NextDropped(Tag*)
		{
			// the scripts come here after everything that can free an actor or an executor
			EngineState::UnitIdleCheck();
			const auto id = With([&](Core::PoolStore&, Core::JobQueue& a_jobs) { return a_jobs.NextDropped(NowMs()); });
			if (id != 0) {
				logger::debug("job {} was dropped, its callback goes out", id);
			}
			return static_cast<std::int32_t>(id);
		}

		void ForgetJob(Tag*, std::int32_t a_job)
		{
			With([&](Core::PoolStore&, Core::JobQueue& a_jobs) { a_jobs.Forget(static_cast<std::uint32_t>(a_job)); });
		}

		std::int32_t TakeJob(Tag*, std::int32_t a_slot)
		{
			return With([&](Core::PoolStore&, Core::JobQueue& a_jobs) { return static_cast<std::int32_t>(a_jobs.TakeJob(a_slot, NowMs())); });
		}

		void FinishJob(Tag*, std::int32_t a_slot, std::int32_t a_job)
		{
			With([&](Core::PoolStore&, Core::JobQueue& a_jobs) { a_jobs.FinishJob(a_slot, static_cast<std::uint32_t>(a_job), NowMs()); });
			EngineState::UnitIdleCheck();
		}

		std::int32_t CancelJobs(Tag*, RE::Actor* a_actor)
		{
			const int hit = With([&](Core::PoolStore&, Core::JobQueue& a_jobs) { return a_jobs.Cancel(Id(a_actor), NowMs()); });
			EngineState::UnitIdleCheck();
			return hit;
		}

		void ReconcileSlot(Tag*, std::int32_t a_slot, std::int32_t a_job)
		{
			With([&](Core::PoolStore&, Core::JobQueue& a_jobs) {
				const auto before = a_jobs.Size();
				a_jobs.Reconcile(a_slot, static_cast<std::uint32_t>(a_job), NowMs());
				if (a_jobs.Size() < before) {
					logger::warn("the job on executor {} had lost its script and was removed", a_slot);
				}
			});
			EngineState::UnitIdleCheck();
		}

		void DisableSlot(Tag*, std::int32_t a_slot)
		{
			logger::warn("executor {} does not exist in the scripts", a_slot);
			With([&](Core::PoolStore&, Core::JobQueue& a_jobs) { a_jobs.DisableSlot(a_slot, NowMs()); });
		}

		std::optional<Core::Job> JobById(std::int32_t a_job)
		{
			return With([&](Core::PoolStore&, Core::JobQueue& a_jobs) -> std::optional<Core::Job> {
				const auto* job = a_jobs.Find(static_cast<std::uint32_t>(a_job));
				return job ? std::optional<Core::Job>{ *job } : std::nullopt;
			});
		}

		RE::Actor* GetJobActor(Tag*, std::int32_t a_job)
		{
			const auto job = JobById(a_job);
			return job ? RE::TESForm::LookupByID<RE::Actor>(job->actor) : nullptr;
		}

		RE::BSFixedString GetJobCallback(Tag*, std::int32_t a_job)
		{
			const auto job = JobById(a_job);
			return RE::BSFixedString{ job ? job->callback : std::string{} };
		}

		// [0] kind (0 fill, 1 expel, 2 absorb) [1] mask [2] amount [3] seconds
		// [4] animate [5] can wait [6] hole [7] target. Always 8 values.
		std::vector<float> GetJobData(Tag*, std::int32_t a_job)
		{
			std::vector<float> out(8, 0.0f);
			if (const auto job = JobById(a_job)) {
				const float unit = Unit();
				out = { static_cast<float>(job->kind), static_cast<float>(job->mask), job->amount / unit, job->time,
					static_cast<float>(job->animate), job->canWait ? 1.0f : 0.0f, static_cast<float>(job->hole), job->target > 0.0f ? job->target / unit : job->target };
			}
			return out;
		}

		// ---- millilitres and steps ------------------------------------------------------

		float GetUnit(Tag*)
		{
			return Unit();
		}

		float AdoptUnit(Tag*)
		{
			return EngineState::AdoptUnit();
		}

		bool IsJobCancelled(Tag*, std::int32_t a_job)
		{
			const auto job = JobById(a_job);
			return job && job->cancelRequested;
		}

		bool IsActorBusy(Tag*, RE::Actor* a_actor)
		{
			return With([&](Core::PoolStore&, Core::JobQueue& a_jobs) { return a_jobs.IsBusy(Id(a_actor)); });
		}

		std::int32_t GetJobCount(Tag*)
		{
			return With([&](Core::PoolStore&, Core::JobQueue& a_jobs) { return static_cast<std::int32_t>(a_jobs.Size()); });
		}

		// ---- for the console harness (no percent sign: the console prints these
		// through a format call) -------------------------------------------------------

		RE::BSFixedString DescribeJobs(Tag*)
		{
			std::vector<Core::Job> jobs;
			int                    executors = 0;
			std::size_t            actors = 0;
			With([&](Core::PoolStore& a_pools, Core::JobQueue& a_jobs) {
				jobs = a_jobs.Jobs();
				executors = a_jobs.Executors();
				actors = a_pools.Size();
			});
			std::string out = std::format("{} jobs, {} executors, {} actors hold cum", jobs.size(), executors, actors);
			std::size_t shown = 0;
			for (const auto& job : jobs) {
				if (++shown > 12) {
					out += " | ...";
					break;
				}
				out += std::format(" | #{} {} {:08X} {}", job.id, Name(job.kind), job.actor, Name(job.state));
				if (job.slot >= 0) {
					out += std::format(" on {}", job.slot);
				}
			}
			return RE::BSFixedString{ out };
		}

		RE::BSFixedString DescribePools(Tag*, RE::Actor* a_actor)
		{
			if (!a_actor) {
				return RE::BSFixedString{ "no actor" };
			}
			Core::Pools p;
			Core::Pools meter;
			bool        busy = false;
			bool        known = false;
			With([&](Core::PoolStore& a_pools, Core::JobQueue& a_jobs) {
				p = a_pools.Get(Id(a_actor));
				meter = a_pools.Meter(Id(a_actor));
				busy = a_jobs.IsBusy(Id(a_actor));
				known = a_pools.Knows(Id(a_actor));
			});
			// no percent sign in here: ConsoleUtil prints the answer as a format string
			std::string leaving;
			if (meter.vag != p.vag || meter.anal != p.anal || meter.oral != p.oral || meter.shown != p.shown) {
				leaving = std::format(", leaving now, meters read: vaginal {:.1f}, anal {:.1f}, oral {:.1f}, belly {:.1f}", meter.vag, meter.anal, meter.oral, meter.shown);
			}
			return RE::BSFixedString{ std::format(
				"{:08X}, in ml: vaginal {:.1f}, anal {:.1f}, oral {:.1f}, belly drawn {:.1f}, overflow {:.1f} (one step of belly is {} ml), last fills (game days) {:.2f} / {:.2f} / {:.2f}, last check {:.2f}, job running: {}{}{}",
				a_actor->GetFormID(), p.vag, p.anal, p.oral, p.shown, p.overflow, Unit(), p.lastVag, p.lastAnal, p.lastOral, p.checked, busy ? "yes" : "no",
				known ? "" : ", never had anything here", leaving) };
		}
	}

	void RegisterEngine(RE::BSScript::IVirtualMachine* a_vm)
	{
#define FHU_NATIVE(func) a_vm->RegisterFunction(#func##sv, kScript, func, true)
		FHU_NATIVE(GetPools);
		FHU_NATIVE(GetPool);
		FHU_NATIVE(GetPoolSeq);
		FHU_NATIVE(KnowsActor);
		FHU_NATIVE(ImportPools);
		FHU_NATIVE(ForgetActor);
		FHU_NATIVE(ForgetAllActors);
		FHU_NATIVE(PruneActors);
		FHU_NATIVE(NextFilled);
		FHU_NATIVE(AnyoneFilled);
		FHU_NATIVE(Fill);
		FHU_NATIVE(FillSpill);
		FHU_NATIVE(CommitFill);
		FHU_NATIVE(Drain);
		FHU_NATIVE(SetLeaving);
		FHU_NATIVE(GetMeter);
		FHU_NATIVE(SetPool);
		FHU_NATIVE(ResolveOverflow);
		FHU_NATIVE(Digest);
		FHU_NATIVE(FillGap);
		FHU_NATIVE(PlanHours);
		FHU_NATIVE(SkipHours);
		FHU_NATIVE(SetExecutors);
		FHU_NATIVE(Enqueue);
		FHU_NATIVE(StartQueued);
		FHU_NATIVE(DispatchJobs);
		FHU_NATIVE(NextWake);
		FHU_NATIVE(NextDropped);
		FHU_NATIVE(ForgetJob);
		FHU_NATIVE(TakeJob);
		FHU_NATIVE(FinishJob);
		FHU_NATIVE(CancelJobs);
		FHU_NATIVE(ReconcileSlot);
		FHU_NATIVE(DisableSlot);
		FHU_NATIVE(GetJobActor);
		FHU_NATIVE(GetJobCallback);
		FHU_NATIVE(GetJobData);
		FHU_NATIVE(IsJobCancelled);
		FHU_NATIVE(IsActorBusy);
		FHU_NATIVE(GetJobCount);
		FHU_NATIVE(GetUnit);
		FHU_NATIVE(AdoptUnit);
		FHU_NATIVE(DescribeJobs);
		FHU_NATIVE(DescribePools);
#undef FHU_NATIVE
	}
}
