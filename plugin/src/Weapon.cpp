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

		void WeaponWatch(RE::StaticFunctionTag*, RE::Actor* a_actor)
		{
			Watch(a_actor);
		}

		// One watch, from the release to the verdict. The counters are only touched by Look,
		// which runs on the main thread
		struct Watcher
		{
			RE::ActorHandle   handle;
			std::int32_t      last{ 0 };
			int               seen{ 0 };   // looks in a row that found her in `last`
			int               looks{ 0 };  // looks while the game ran
			std::atomic<bool> done{ false };
		};

		constexpr auto kTick = std::chrono::milliseconds(500);
		constexpr int  kStuckLooks = 6;    // 3 s in one unfinished state: no draw or sheathe takes that long
		constexpr int  kMostLooks = 20;    // 10 s of play and nothing unfinished: she is fine
		constexpr int  kMostTicks = 1200;  // 10 minutes, paused or not: the thread ends

		// Drawing or sheathing: the two states only an animation's end leaves
		bool Unfinished(std::int32_t a_state)
		{
			return a_state == 3 || a_state == 6;
		}

		void Look(Watcher& a_watch)
		{
			if (a_watch.done) {
				return;
			}
			const auto actor = a_watch.handle.get();
			if (!actor || !actor->Is3DLoaded() || actor->IsDead()) {
				a_watch.done = true;
				return;
			}
			if (auto* ui = RE::UI::GetSingleton(); ui && ui->GameIsPaused()) {
				return;  // a draw the game holds still is not a draw that was cut off
			}
			const auto now = State(actor.get());
			if (!Unfinished(now)) {
				// away, out, or asked for: the game finishes those by itself. Asked to draw
				// now = a new draw, which no idle of ours can cut off any more
				a_watch.done = true;
				return;
			}
			if (now != a_watch.last) {
				a_watch.last = now;
				a_watch.seen = 0;
			}
			if (++a_watch.seen >= kStuckLooks) {
				const char* name = actor->GetDisplayFullName();
				logger::info("{} ({:08X}): still {} after the expel idle: repaired", name ? name : "", actor->GetFormID(), Text(now));
				Settle(actor.get());
				a_watch.done = true;
			} else if (++a_watch.looks >= kMostLooks) {
				a_watch.done = true;
			}
		}
	}

	void Watch(RE::Actor* a_actor)
	{
		if (!a_actor) {
			return;
		}
		auto watch = std::make_shared<Watcher>();
		watch->handle = a_actor->GetHandle();
		std::thread([watch]() {
			for (int tick = 0; tick < kMostTicks && !watch->done; ++tick) {
				std::this_thread::sleep_for(kTick);
				if (const auto* tasks = SKSE::GetTaskInterface()) {
					tasks->AddTask([watch]() { Look(*watch); });
				}
			}
		}).detach();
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
		a_vm->RegisterFunction("WeaponWatch"sv, kScript, WeaponWatch);  // main thread too: it takes her handle
	}
}
