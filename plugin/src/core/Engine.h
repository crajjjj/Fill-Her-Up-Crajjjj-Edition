#pragma once

// The Fill Her Up engine without the game: what each actor holds (Pools, and the
// math that fills and drains them), the job queue that decides who animates when,
// the hourly plan, and the bytes both are saved as. No game types in here: an
// actor is its form ID and time is passed in, so all of it runs in core-tests.
//
// Nothing in here locks. The plugin calls it under one mutex (src/EngineState.cpp).
//
// Two ways to count cum. The store (PoolStore, JobQueue) and the co-save hold
// MILLILITRES. The pool math below counts in STEPS of belly, which is what the
// scripts count in and what other mods always passed and read: one step grows the
// belly by a tenth of its slider on a 3BA body. How many millilitres a step is
// (inflation.belly_ml, 30 by default) is the plugin's business: its natives turn
// what the store holds into steps, run the math, and turn the result back
// (src/PapyrusEngine.cpp). Until 3.2.0 the store held steps too.

#include <cstdint>
#include <functional>
#include <map>
#include <span>
#include <string>
#include <string_view>
#include <unordered_map>
#include <unordered_set>
#include <vector>

namespace Core
{
	using ActorId = std::uint32_t;

	// pool mask bits, as sr_inflateQuest names them
	constexpr int kVaginal = 1;
	constexpr int kAnal = 2;
	constexpr int kOral = 4;

	constexpr float kBurstMult = 1.2f;   // the two belly pools fill up to max * this
	constexpr float kEmptyBelow = 0.1f;  // a pool drained below this is empty: in steps of kLegacyMl, 3 ml (EmptyBelow)
	constexpr float kOralKept = 0.75f;   // the share of an oral fill that stays down
	constexpr float kLegacyMl = 30.0f;   // millilitres for one step in what 3.1.0 and older saved, and the default since

	// kEmptyBelow in steps of a_unit millilitres: always the same 3 ml. Left in steps, a
	// unit of 500 would call 50 ml nothing.
	constexpr float EmptyBelow(float a_unit) { return kEmptyBelow * (kLegacyMl / a_unit); }

	struct Pools
	{
		float vag = 0.0f;
		float anal = 0.0f;
		float oral = 0.0f;
		float shown = 0.0f;  // the vaginal + anal belly as last drawn; behind the pools while a fill ramps
		float lastVag = 0.0f;  // game days of the last fill, 0 = no timer running
		float lastAnal = 0.0f;
		float lastOral = 0.0f;
		float overflow = 0.0f;  // oral cum the mouth could not hold, moved on at scene end
		float checked = 0.0f;   // game days up to which the hourly plan has counted, 0 = not yet

		[[nodiscard]] bool Empty() const
		{
			return vag <= 0.0f && anal <= 0.0f && oral <= 0.0f && shown <= 0.0f && overflow <= 0.0f;
		}

		// something the hourly tick can take out of her
		[[nodiscard]] bool HasCum() const { return vag > 0.0f || anal > 0.0f || oral > 0.0f; }
	};

	// The same pools counted another way: every amount times a_factor (steps to
	// millilitres), or divided by a_divisor (millilitres to steps). The times stay as
	// they are.
	[[nodiscard]] Pools Scaled(const Pools& a_pools, float a_factor);
	[[nodiscard]] Pools Divided(const Pools& a_pools, float a_divisor);
	// a_after, with every amount that is the same as in a_before taken from a_kept. For a
	// change made on a scaled copy: what it did not touch keeps its exact value.
	[[nodiscard]] Pools ScaledBack(const Pools& a_kept, const Pools& a_before, const Pools& a_after, float a_factor);

	// ---- pool math ------------------------------------------------------------------

	struct FillResult
	{
		bool  changed = false;  // false: a blocked or empty fill, nothing to animate or report
		Pools before;
		float target = 0.0f;    // the vaginal + anal belly to ramp to
		bool  bursting = false; // the whole belly is past the pool size
		float outAnus = 0.0f;   // what left her by the other end (a_exits)
		float outMouth = 0.0f;
	};

	// One fill. a_mask says which holes take a share (already settled for the
	// actor's sex), a_belted which of them a device blocks: a blocked hole takes
	// nothing and its share is lost, the oral share still lands. Anal cum past the
	// burst zone backs up into the mouth, oral cum past the oral pool is kept as
	// overflow. `shown` is left alone until CommitFill.
	// a_exits: the ends that let out what the other one cannot hold. With kAnal the oral
	// overflow leaves by the anus instead of waiting, with kOral the anal cum past the
	// burst zone leaves by the mouth instead of going into the oral pool.
	FillResult Fill(Pools& a_pools, int a_mask, float a_amount, int a_belted, float a_now, float a_poolMax, float a_oralMax, int a_exits = 0);

	// After the ramp: `shown` catches up with the pools. True when they moved while
	// it ran (overflow resolved at scene end, digestion, a reset), so the belly the
	// ramp drew to (a_drawn) is not what she holds and has to be drawn again.
	bool CommitFill(Pools& a_pools, float a_drawn, float a_poolMax);

	// Take a_amount out of one hole (1 vaginal, 2 anal, 3 oral). True when the pool
	// ended empty (below a_empty counts, and stops its timer).
	bool Drain(Pools& a_pools, int a_hole, float a_amount, float a_empty = kEmptyBelow);

	// What a meter of another mod shows while an expulsion runs. The pools lose what it takes
	// in one step at its end (Drain), so until then a_left of hole a_hole (1, 2, 3) is on its
	// way out: that pool is less by it, and the belly follows the two belly pools. Nothing in
	// the engine counts with the answer. a_hole 0 or a_left <= 0: the pools as they are.
	[[nodiscard]] Pools Metered(const Pools& a_pools, int a_hole, float a_left);

	// The Debug page: hole a_hole (1, 2, 3) holds a_amount from now on, as far as it fits
	// (vaginal and anal share the burst zone), and nothing below a_empty. No share is
	// lost and nothing backs up. The timer of the hole starts when it grows. True: the whole
	// belly is past the pool size.
	bool SetPool(Pools& a_pools, int a_hole, float a_amount, float a_now, float a_poolMax, float a_oralMax, float a_empty = kEmptyBelow);

	struct OverflowResult
	{
		float pending = 0.0f;  // what was waiting
		float moved = 0.0f;    // what the anal pool had room for; the rest is gone
	};
	OverflowResult ResolveOverflow(Pools& a_pools, float a_now, float a_poolMax);

	struct DigestResult
	{
		bool  done = false;   // false: nothing in the mouth pool
		float toAnal = 0.0f;
		float removed = 0.0f; // what left the oral pool: absorbed + toAnal
	};
	// One digestion step: a_rate of the oral pool is processed, a_ratio of that
	// moves on to the anal pool as far as it has room below the pool size (the
	// rest backs up), the remainder is absorbed.
	DigestResult Digest(Pools& a_pools, float a_rate, float a_ratio, float a_now, float a_poolMax, float a_empty = kEmptyBelow);
	// a_steps of them in a row, the results added up
	DigestResult DigestSteps(Pools& a_pools, float a_rate, float a_ratio, float a_now, float a_poolMax, int a_steps, float a_empty = kEmptyBelow);

	// How much hole a_hole (1, 2, 3) takes to reach a_target; a_target <= 0 = as far
	// as the belly goes without bursting. <= 0: it is there already.
	float FillGap(const Pools& a_pools, int a_hole, float a_target, float a_poolMax, float a_oralMax);

	// ---- the hourly plan --------------------------------------------------------------

	enum TickBits : int
	{
		kTickFertility = 1 << 0,    // vaginal cum is due: the fertility mods get their chance
		kTickExpelVag = 1 << 1,
		kTickAbsorbVag = 1 << 2,
		kTickPluggedVag = 1 << 3,   // due but plugged, and the notice roll passed
		kTickExpelAnal = 1 << 4,
		kTickAbsorbAnal = 1 << 5,
		kTickPluggedAnal = 1 << 6,
		kTickDigestOral = 1 << 7,
		kTickExpelOral = 1 << 8,
	};

	struct TickRules
	{
		float minHours = 0.0f;     // a fill stays this long before it starts to leave
		bool  noDeflation = false; // nothing is expelled on its own
		bool  absorb = false;      // with noDeflation: the body takes the cum up instead
		bool  digest = false;      // swallowed cum is digested, not thrown up
		float poolMax = 1.0f;
		float oralMax = 1.0f;

		// PlanHours only
		bool  skippedHours = false;  // hours no check ran in count too
		float leaveVag = 0.0f;       // what one hour takes out of each hole
		float leaveAnal = 0.0f;
		float leaveOral = 0.0f;      // the digestion rate too
		float digestRatio = 0.0f;
		float emptyBelow = kEmptyBelow;
	};

	// What happens to one actor this hour. a_plugged: 0 none, 1 vaginal, 2 anal,
	// 3 both. a_roll answers 0..99.
	int PlanTick(const Pools& a_pools, int a_plugged, float a_now, const TickRules& a_rules, const std::function<int()>& a_roll);

	constexpr int kMaxSkippedHours = 24 * 31;

	struct HourPlan
	{
		int   bits = 0;         // everything PlanTick said in those hours
		int   hours = 1;        // how many were counted
		float vag = 0.0f;       // what they take out of each hole, all together
		float anal = 0.0f;
		float oral = 0.0f;
		int   digestSteps = 0;
		float digestAt = 0.0f;  // game days of the first step
	};

	// The game sends one update for a wait, a sleep or a journey, however long it was, and
	// none for an actor who is not there. With skippedHours every hour since her last check
	// is played through on a copy, each with its own time and dice, and the plan is the sum;
	// without it this is one PlanTick. The caller marks her as checked (PoolStore).
	HourPlan PlanHours(const Pools& a_pools, int a_plugged, float a_now, const TickRules& a_rules, const std::function<int()>& a_roll);

	// ---- every actor's pools --------------------------------------------------------

	// Maps a form ID read from a save to the one it has now, 0 = the form is gone
	using Resolver = std::function<ActorId(ActorId)>;

	// A save from before 3.0.0 has the pools in StorageUtil only; from then on
	// StorageUtil holds a copy of what is in here, for other mods to read. One rule
	// tells the two apart: for an actor the store knows, the store is right; for one
	// it does not know, StorageUtil is, and Import takes her over. That is why an
	// actor who was emptied stays known: the last copy of what she held can still be
	// in StorageUtil, or be written there late by a script that is behind.
	class PoolStore
	{
	public:
		[[nodiscard]] Pools         Get(ActorId a_actor) const;
		[[nodiscard]] bool          Has(ActorId a_actor) const;    // she holds something
		[[nodiscard]] bool          Knows(ActorId a_actor) const;  // she does, or did
		// Changes with every write to this actor's pools, 0 = she holds nothing
		[[nodiscard]] std::uint32_t Seq(ActorId a_actor) const;

		// Run a_change on the actor's pools. An entry that ends empty is dropped,
		// so the entries are only actors who hold something.
		template <class F>
		auto Change(ActorId a_actor, F&& a_change)
		{
			Pools pools = Get(a_actor);
			struct Commit
			{
				PoolStore& store;
				ActorId    actor;
				Pools&     pools;
				~Commit() { store.Set(actor, pools); }
			} commit{ *this, a_actor, pools };
			return a_change(pools);
		}

		void Set(ActorId a_actor, const Pools& a_pools);

		// Take over what StorageUtil holds for an actor. False: the store knows her
		// already, or there is nothing to take.
		bool Import(ActorId a_actor, const Pools& a_pools);

		// The hourly plan has counted up to a_now. She is not written to: Seq stays.
		void MarkChecked(ActorId a_actor, float a_now);
		// Her check could not run (combat, a scene): that hour is lost, as it always was,
		// but not the hours of a wait or a journey before it.
		void SkipHour(ActorId a_actor, float a_now);

		// She holds nothing from here on, whatever StorageUtil still says
		void Reset(ActorId a_actor);

		// The store does not know her any more: StorageUtil's copy is right again
		void Erase(ActorId a_actor);
		void Clear();

		// An expulsion under way says how much of hole a_hole (1, 2, 3) has left so far. Any
		// other hole or a_amount <= 0 ends it, and so do Reset, Erase, Clear and Load; the
		// natives end it with the Drain that takes the amount out for good. Only Meter reads
		// it: Get, Seq and the hourly plan do not see it, and it is never saved.
		void                SetLeaving(ActorId a_actor, int a_hole, float a_amount);
		// Get, as a meter shows it (Metered)
		[[nodiscard]] Pools Meter(ActorId a_actor) const;
		// an expulsion is under way on somebody
		[[nodiscard]] bool  AnyLeaving() const { return !m_leaving.empty(); }

		[[nodiscard]] std::size_t          Size() const { return m_entries.size(); }
		[[nodiscard]] std::vector<ActorId> Actors() const;   // who holds something
		[[nodiscard]] std::vector<ActorId> Emptied() const;  // who did

		// Walks who has cum in her, by form ID: the first one after a_after (0 = from the
		// start) that a_pick accepts, 0 = no more. The ID only goes up, so a loop over it
		// ends, whatever changes in between.
		[[nodiscard]] ActorId NextFilled(ActorId a_after, const std::function<bool(ActorId)>& a_pick) const;

		// 2: Pools::checked. A record of version 1 loads with none, so nobody is charged
		// for the time before the first check.
		// 3: the amounts are millilitres. An older record holds steps: each loads as
		// kLegacyMl millilitres.
		static constexpr std::uint32_t kVersion = 3;

		void Save(std::vector<std::uint8_t>& a_out) const;
		// Replaces what the store holds. False: the bytes are not a pool record.
		bool Load(std::span<const std::uint8_t> a_bytes, const Resolver& a_resolve, std::uint32_t a_version = kVersion);

	private:
		struct Entry
		{
			Pools         pools;
			std::uint32_t seq = 0;
		};
		struct Leaving
		{
			int   hole = 0;
			float amount = 0.0f;
		};
		std::unordered_map<ActorId, Entry>   m_entries;
		std::unordered_set<ActorId>          m_emptied;  // known, and not in m_entries
		std::unordered_map<ActorId, Leaving> m_leaving;  // expulsions under way (SetLeaving), only actors in m_entries
		std::uint32_t                        m_seq = 0;
	};

	// ---- the job queue --------------------------------------------------------------

	enum class JobKind : std::uint8_t
	{
		kFill = 0,
		kExpel = 1,
		kAbsorb = 2,
	};

	enum class JobState : std::uint8_t
	{
		kQueued = 0,    // set up, waits for its start call (InflateQueued / AbsorptionQueued)
		kReady = 1,     // started, waits for its actor to be free and for an executor
		kAssigned = 2,  // an executor was woken for it
		kRunning = 3,   // the executor took it: the actor is this job's until FinishJob
		kDropped = 4,   // never ran; its callback is still owed
		kReported = 5,  // dropped and handed to the scripts, which forget it just before they send the callback
	};

	struct JobSpec
	{
		ActorId     actor = 0;
		JobKind     kind = JobKind::kFill;
		int         mask = 0;
		float       amount = 0.0f;
		float       time = 0.0f;
		int         animate = 0;
		bool        canWait = false;  // false: dropped when its actor is busy at its turn
		int         hole = 0;         // > 0: fill this hole up to target (measured when it starts)
		float       target = -1.0f;   // <= 0: as far as the belly goes without bursting
		std::string callback;
	};

	struct Job : JobSpec
	{
		std::uint32_t id = 0;
		JobState      state = JobState::kQueued;
		int           slot = -1;                // the executor, from kAssigned on
		bool          cancelRequested = false;  // Reset Actors hit a job its executor had already taken
		std::uint64_t stamp = 0;                // when it entered its state, ms
		std::uint64_t orphanSince = 0;          // see Reconcile
	};

	class JobQueue
	{
	public:
		static constexpr std::uint64_t kStartTimeoutMs = 60'000;   // a job nobody started is dropped
		static constexpr std::uint64_t kRewakeMs = 2'000;          // an executor that did not come for its job is woken again
		static constexpr std::uint64_t kReportTimeoutMs = 60'000;  // reported and never forgotten: its script died, report it again
		static constexpr std::uint64_t kOrphanMs = 30'000;         // see Reconcile
		static constexpr std::size_t   kMaxJobs = 512;

		void              SetExecutors(int a_count);
		[[nodiscard]] int Executors() const { return m_executors; }

		// Returns the job's id, or the id of the waiting fill it was added to;
		// 0 = refused (no actor, or the queue is full). a_started: no start call
		// is coming, it is ready at once.
		std::uint32_t Enqueue(const JobSpec& a_spec, bool a_started, std::uint64_t a_now);

		// The start call for every queued job of one group: 0 = fills and
		// expulsions, 1 = absorptions. Returns how many it started.
		int StartQueued(int a_group, std::uint64_t a_now);

		// Hand ready jobs to free executors, in the order they were queued and one
		// at a time per actor. Every call that can free an actor or an executor
		// runs it; calling it again is harmless.
		void Dispatch(std::uint64_t a_now);

		// The next executor to wake, -1 = none
		int NextWake();

		// The next dropped job whose callback has to be sent, 0 = none. The job
		// stays readable until Forget.
		std::uint32_t NextDropped(std::uint64_t a_now);
		void          Forget(std::uint32_t a_id);

		// The executor came: its assigned job becomes running. 0 = nothing for it.
		std::uint32_t TakeJob(int a_slot, std::uint64_t a_now);

		// The job is over, however it ended. Frees its actor and its executor.
		void FinishJob(int a_slot, std::uint32_t a_id, std::uint64_t a_now);

		// Jobs that have not been taken yet are dropped, taken ones are marked
		// (the executor drops them if they are still waiting). a_actor 0 = all.
		int Cancel(ActorId a_actor, std::uint64_t a_now);

		// An executor says which job it is on (0 = none). A job the queue holds as
		// running on that executor while the executor denies it, twice and at
		// least kOrphanMs apart, has lost its script: it is removed.
		void Reconcile(int a_slot, std::uint32_t a_running, std::uint64_t a_now);

		// The scripts have no executor at this index (a missing alias). It gets no
		// more jobs until SetExecutors is called again, and the job it was woken
		// for goes back to waiting.
		void DisableSlot(int a_slot, std::uint64_t a_now);

		[[nodiscard]] const Job*       Find(std::uint32_t a_id) const;
		[[nodiscard]] bool             IsBusy(ActorId a_actor) const;  // a job is assigned or running on it
		[[nodiscard]] bool             AnyBusy() const;                // on anybody
		[[nodiscard]] std::size_t      Size() const { return m_jobs.size(); }
		[[nodiscard]] std::vector<Job> Jobs() const;
		void                           Clear();

		// 2: amount and target are millilitres. A record of version 1 holds steps: each
		// loads as kLegacyMl millilitres.
		static constexpr std::uint32_t kVersion = 2;

		void Save(std::vector<std::uint8_t>& a_out) const;
		// Replaces the queue. Stamps start over at a_now. False: not a job record.
		bool Load(std::span<const std::uint8_t> a_bytes, const Resolver& a_resolve, std::uint64_t a_now, std::uint32_t a_version = kVersion);

	private:
		void              Drop(Job& a_job, std::uint64_t a_now);
		[[nodiscard]] int FreeSlot() const;
		void              Wake(int a_slot);

		std::map<std::uint32_t, Job> m_jobs;  // by id = in queueing order
		std::vector<int>             m_wake;
		std::vector<int>             m_dead;  // executors the scripts do not have
		std::uint32_t                m_nextId = 1;
		int                          m_executors = 0;
	};

	// Callback names are Papyrus strings: equal without regard to case
	[[nodiscard]] bool SameName(std::string_view a_left, std::string_view a_right);
}
