#pragma once

// The engine's live state: every actor's pools and the job queue (core/Engine.h),
// behind one lock, saved in the SKSE co-save. The scripts reach it through the
// natives in PapyrusEngine.cpp. Nothing in here runs on its own: no threads, no
// hooks, no timers. The scripts own time and everything the player sees.

#include "core/Engine.h"

namespace EngineState
{
	// Once, at plugin load: the co-save callbacks
	void Install();

	// Run a_use(pools, jobs) with the state locked. Natives come in on any VM
	// thread, the co-save callbacks on the main thread.
	std::mutex&      Lock();
	Core::PoolStore& PoolsUnlocked();
	Core::JobQueue&  JobsUnlocked();

	template <class F>
	auto With(F&& a_use)
	{
		const std::scoped_lock lock{ Lock() };
		return a_use(PoolsUnlocked(), JobsUnlocked());
	}

	// ---- millilitres and steps ------------------------------------------------------
	// The store holds millilitres, the scripts count in steps of belly (core/Engine.h).
	// Unit() is how many millilitres one step is: the setting inflation.belly_ml, as it
	// was when the scripts last took it over. A fill or an expulsion that is running
	// holds its numbers in steps, so the value only moves while nothing is on its way.

	constexpr float kMinUnit = 5.0f;
	constexpr float kMaxUnit = 500.0f;

	// Lock-free: natives read it inside With
	float Unit();

	// The scripts read their settings (sr_inflateConfig.ReadAmounts): the setting
	// becomes the unit if nobody is being filled or emptied right now, and stays
	// pending otherwise. Answers the unit the natives count with from here on.
	float AdoptUnit();

	// A game was loaded, or the plugin started: the setting is the unit
	void LatchUnit();

	// After everything that ends a fill or an expulsion. A pending unit whose time
	// has come sends FHU_SettingsChanged, and the scripts come for it (AdoptUnit).
	void UnitIdleCheck();

	// Milliseconds on a clock that only moves forward. The queue's timeouts are
	// real time on purpose: they only ever clean up after a script that is gone.
	std::uint64_t NowMs();

	// 0..99
	int Roll();
}
