#pragma once

// The natives of FHUNative.psc: the scripts' way to FillHerUp.toml and the race
// tables (Papyrus.cpp), and to the engine's pools and jobs (PapyrusEngine.cpp).
// All of them may run on any VM thread. The three Leak natives (Leaks.cpp) may not.

namespace Papyrus
{
	constexpr std::int32_t kVersion = 30012;  // 3.0.12 as major*10000 + minor*100 + patch; FHUNative.GetVersion() must match

	bool Register(RE::BSScript::IVirtualMachine* a_vm);
	void RegisterEngine(RE::BSScript::IVirtualMachine* a_vm);  // called by Register
}
