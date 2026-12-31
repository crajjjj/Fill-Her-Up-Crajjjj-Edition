#include "Weapon.h"

namespace Weapon
{
	namespace
	{
		constexpr auto kScript = "FHUNative"sv;

		const char* Text(std::int32_t a_state)
		{
			static constexpr std::array kTexts{ "unknown", "sheathed", "asked to draw", "drawing", "drawn", "asked to sheathe", "sheathing" };
			return kTexts[a_state >= 0 && a_state < static_cast<std::int32_t>(kTexts.size()) ? a_state : 0];
		}

		std::int32_t WeaponState(RE::StaticFunctionTag*, RE::Actor* a_actor)
		{
			return State(a_actor);
		}

		bool WeaponSettle(RE::StaticFunctionTag*, RE::Actor* a_actor)
		{
			return Settle(a_actor);
		}
	}

	std::int32_t State(RE::Actor* a_actor)
	{
		const auto* state = a_actor ? a_actor->AsActorState() : nullptr;
		return state ? static_cast<std::int32_t>(state->GetWeaponState()) + 1 : 0;
	}

	bool Settle(RE::Actor* a_actor)
	{
		auto* state = a_actor ? a_actor->AsActorState() : nullptr;
		if (!state || !a_actor->Is3DLoaded() || a_actor->IsDead()) {
			return false;
		}
		const auto was = State(a_actor);
		if (state->GetWeaponState() == RE::WEAPON_STATE::kSheathed) {
			return false;  // nothing to repair, and her animation graph is left alone
		}
		// The game's own forced sheathe (SkyrimSE 1.7.104, 0x14066FE00) begins the same way:
		// "asked to sheathe", then the request. From there the graph takes it, she is
		// "sheathing" and its animation ends that, or the graph refuses and the state stays.
		// A refusal is read as "nothing in her hands to sheathe", which is how a draw that
		// was cut off leaves her: it never put the weapon there.
		state->actorState2.weaponState = RE::WEAPON_STATE::kWantToSheathe;
		a_actor->DrawWeaponMagicHands(false);
		if (state->GetWeaponState() == RE::WEAPON_STATE::kWantToSheathe) {
			state->actorState2.weaponState = RE::WEAPON_STATE::kSheathed;
		}
		const auto  now = State(a_actor);
		const char* name = a_actor->GetDisplayFullName();
		logger::info("{} ({:08X}): weapon was {}, now {}", name ? name : "", a_actor->GetFormID(), Text(was), Text(now));
		return now != was;
	}

	void RegisterNatives(RE::BSScript::IVirtualMachine* a_vm)
	{
		// Both without the "callable from tasklets" flag: Papyrus then runs them on the main
		// thread. WeaponState so that it never reads a request halfway through (see State),
		// WeaponSettle because an actor's animation graph may be asked there
		a_vm->RegisterFunction("WeaponState"sv, kScript, WeaponState);
		a_vm->RegisterFunction("WeaponSettle"sv, kScript, WeaponSettle);
	}
}
