#pragma once

// Leaks drawn by Accurate Penetration (AccuratePenetration.dll, optional): its cum system
// lets cum run out of a hole and down the skin. Reached through its C exports, so nothing
// here needs it, and an older version of it only counts as "cannot leak".
//
// Holes are numbered as everywhere in Fill Her Up: 1 vaginal, 2 anal, 3 oral.

namespace Leaks
{
	enum class State : std::int32_t
	{
		kMissing = 0,    // Accurate Penetration is not installed
		kTooOld = 1,     // installed, without the leak functions
		kNoOpening = 2,  // nothing on this actor to leak from right now
		kReady = 3
	};

	// kPostPostLoad: every plugin is loaded
	void Detect();

	// The rest reads the actor's meshes and Accurate Penetration's own books, which belong
	// to the main thread: call from there only.

	State Check(RE::Actor* a_actor, std::int32_t a_hole);

	// Accepted or not, nothing is reported back: ask Held() a few frames later
	void Pour(RE::Actor* a_actor, std::int32_t a_hole, float a_volume);

	// What is still in the hole. 0 also when its cum system is switched off
	float Held(RE::Actor* a_actor, std::int32_t a_hole);

	// The natives, called by Papyrus::Register
	void RegisterNatives(RE::BSScript::IVirtualMachine* a_vm);
}
