#pragma once

// Leaks poured by PourFX (PourFX.dll, optional): liquid that falls out of a hole in spurts,
// breaks into drops and leaves a puddle. Reached through its C exports, so nothing here needs it.
//
// Holes are numbered as everywhere in Fill Her Up: 1 vaginal, 2 anal, 3 oral.

namespace Pour
{
	// kPostPostLoad: every plugin is loaded
	void Detect();

	// The natives, called by Papyrus::Register. They run on the main thread, which keeps
	// the actor alive for the length of the call and the books below to one thread.
	void RegisterNatives(RE::BSScript::IVirtualMachine* a_vm);
}
