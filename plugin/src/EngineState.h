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

	// Milliseconds on a clock that only moves forward. The queue's timeouts are
	// real time on purpose: they only ever clean up after a script that is gone.
	std::uint64_t NowMs();

	// 0..99
	int Roll();

	// The loaded save had this plugin's pool record. False on a save from before
	// 1.1.0 (or one whose co-save is lost): the scripts then hand over what
	// StorageUtil holds, and call MarkSaveData.
	bool HasSaveData();
	void MarkSaveData();
}
