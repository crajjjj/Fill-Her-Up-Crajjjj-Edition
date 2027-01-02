#include "DebugPage.h"

#include "EngineState.h"
#include "Settings.h"
#include "Ui.h"

#include <cmath>

namespace DebugPage
{
	namespace
	{
		using Clock = std::chrono::steady_clock;

		constexpr auto kLookEvery = 250ms;  // how often the game is asked who is targeted
		constexpr auto kPatience = 3s;      // a change the scripts have not made by then was refused

		enum class Source
		{
			kNone,
			kCrosshair,
			kConsole,
		};

		struct Who
		{
			Core::ActorId id = 0;  // 0 = nobody
			std::string   name;
			bool          female = false;
			Source        source = Source::kNone;
		};

		// Read on the game thread, drawn on the framework's
		std::mutex        g_lock;
		Who               g_player;
		Who               g_target;
		std::atomic<bool> g_looking{ false };
		Clock::time_point g_looked{};

		// Everything on this page is in millilitres, as the store holds it. The scripts
		// count in steps of belly and turn the number of a sent change into them.
		struct Slot
		{
			float             value = 0.0f;  // what the slider holds while it is held, or waits for the scripts
			bool              active = false;
			bool              waiting = false;
			bool              refused = false;
			std::uint32_t     seq = 0;  // the actor's change counter when the change was sent
			Clock::time_point sent{};
		};

		std::map<std::pair<Core::ActorId, int>, Slot> g_slots;  // by actor and hole

		const Ui::ImVec4 kWarn{ 1.0f, 0.5f, 0.4f, 1.0f };
		const Ui::ImVec4 kHint{ 0.7f, 0.7f, 0.7f, 1.0f };

		void Colored(const Ui::ImVec4& a_color, const std::string& a_text)
		{
			Ui::PushStyleColor(Ui::ImGuiCol_Text, a_color);
			Ui::TextUnformatted(a_text.c_str());
			Ui::PopStyleColor();
		}

		// ---- the game thread ----------------------------------------------------------

		Who Describe(RE::Actor* a_actor, Source a_source)
		{
			Who who;
			who.id = a_actor->GetFormID();
			const char* name = a_actor->GetDisplayFullName();
			who.name = name && *name ? name : std::format("{:08X}", who.id);
			const auto* base = a_actor->GetActorBase();
			who.female = base && base->GetSex() == RE::SEX::kFemale;
			who.source = a_source;
			return who;
		}

		RE::Actor* Usable(RE::TESObjectREFR* a_ref)
		{
			auto* actor = a_ref ? a_ref->As<RE::Actor>() : nullptr;
			return actor && !actor->IsPlayerRef() && !actor->IsDead() && !actor->IsDeleted() && actor->Is3DLoaded() ? actor : nullptr;
		}

		void Look()
		{
			Who   player;
			Who   target;
			auto* pc = RE::PlayerCharacter::GetSingleton();
			if (pc && pc->Is3DLoaded()) {
				player = Describe(pc, Source::kNone);

				Who last;
				{
					const std::scoped_lock lock{ g_lock };
					last = g_target;
				}
				const auto* pick = RE::CrosshairPickData::GetSingleton();
				const auto  aimed = pick ? pick->GetActiveTarget().get() : RE::NiPointer<RE::TESObjectREFR>{};
				const auto  chosen = RE::Console::GetSelectedRef();
				if (auto* actor = Usable(aimed.get())) {
					target = Describe(actor, Source::kCrosshair);
				} else if (auto* before = last.source == Source::kCrosshair ? Usable(RE::TESForm::LookupByID<RE::Actor>(last.id)) : nullptr) {
					target = Describe(before, Source::kCrosshair);  // the open menu can take the crosshair away
				} else if (auto* selected = Usable(chosen.get())) {
					target = Describe(selected, Source::kConsole);
				}
			}
			const std::scoped_lock lock{ g_lock };
			g_player = std::move(player);
			g_target = std::move(target);
		}

		void AskGame()
		{
			const auto now = Clock::now();
			if (now - g_looked < kLookEvery || g_looking.exchange(true)) {
				return;
			}
			g_looked = now;
			if (const auto* tasks = SKSE::GetTaskInterface()) {
				tasks->AddTask([]() {
					Look();
					g_looking.store(false);
				});
			} else {
				g_looking.store(false);
			}
		}

		// ---- the page -----------------------------------------------------------------

		void Send(Core::ActorId a_actor, int a_hole, Slot& a_slot, std::uint32_t a_seq)
		{
			a_slot.waiting = true;
			a_slot.refused = false;
			a_slot.seq = a_seq;
			a_slot.sent = Clock::now();
			if (const auto* tasks = SKSE::GetTaskInterface()) {
				tasks->AddTask([a_actor, a_hole, amount = a_slot.value]() {
					auto* actor = RE::TESForm::LookupByID<RE::Actor>(a_actor);
					auto* source = SKSE::GetModCallbackEventSource();
					if (actor && source) {
						SKSE::ModCallbackEvent event{ "FHU_DebugSetPool", std::to_string(a_hole), amount, actor };
						source->SendEvent(&event);
					}
				});
			}
		}

		// Less than this counts as empty in the engine, so it does here
		float Settled(float a_value)
		{
			return a_value < Core::kEmptyBelow * Core::kLegacyMl ? 0.0f : a_value;
		}

		bool Differs(float a_left, float a_right)
		{
			return std::fabs(a_left - a_right) > 0.005f * EngineState::Unit();
		}

		void HoleRow(Core::ActorId a_actor, int a_hole, const char* a_label, float a_held, float a_top, std::uint32_t a_seq)
		{
			auto& slot = g_slots[{ a_actor, a_hole }];
			if (slot.waiting) {
				if (a_seq != slot.seq) {
					slot.waiting = false;  // she was changed: show what she holds
				} else if (Clock::now() - slot.sent > kPatience) {
					slot.waiting = false;
					slot.refused = true;
				}
			}
			if (!slot.active && !slot.waiting) {
				slot.value = a_held;
			}

			Ui::PushID(a_hole);
			Ui::SetNextItemWidth(Ui::GetFontSize() * 11.0f);
			const float top = std::max(a_top, a_held);
			if (Ui::SliderFloat(a_label, &slot.value, 0.0f, top, "%.1f ml", Ui::ImGuiSliderFlags_AlwaysClamp)) {
				slot.refused = false;
			}
			const bool held = Ui::IsItemActive();
			if (slot.refused) {
				Ui::SameLine();
				Colored(kWarn, "not changed: no room, busy, or the scripts did not answer");
			}
			Ui::PopID();

			// sent once the slider is let go of
			const bool released = slot.active && !held;
			slot.active = held;
			if (released) {
				slot.value = Settled(slot.value);
				if (Differs(slot.value, a_held)) {
					Send(a_actor, a_hole, slot, a_seq);
				}
			}
		}

		void ActorBlock(int a_id, const Who& a_who, float a_poolMax, float a_oralMax)
		{
			Core::Pools   pools;
			std::uint32_t seq = 0;
			bool          busy = false;
			EngineState::With([&](Core::PoolStore& a_pools, Core::JobQueue& a_jobs) {
				pools = a_pools.Get(a_who.id);
				seq = a_pools.Seq(a_who.id);
				busy = a_jobs.IsBusy(a_who.id);
			});

			Ui::PushID(a_id);
			if (busy) {
				Colored(kHint, std::format("Busy with a fill or an expulsion. Vaginal {:.1f} ml, anal {:.1f} ml, oral {:.1f} ml", pools.vag, pools.anal, pools.oral));
			} else {
				const float belly = a_poolMax * Core::kBurstMult;
				if (a_who.female || pools.vag > 0.0f) {
					HoleRow(a_who.id, 1, "Vaginal", pools.vag, belly, seq);
				}
				HoleRow(a_who.id, 2, "Anal", pools.anal, belly, seq);
				HoleRow(a_who.id, 3, "Oral", pools.oral, a_oralMax, seq);
			}
			const float all = pools.vag + pools.anal + pools.oral;
			std::string line = std::format("All together {:.1f} ml", all);
			if (all > a_poolMax) {
				line += ", bursting";
			}
			if (pools.overflow > 0.0f) {
				line += std::format(". Waiting for the end of the scene: {:.1f} ml", pools.overflow);
			}
			Colored(kHint, line);
			Ui::PopID();
		}
	}

	void Draw()
	{
		AskGame();
		Who player;
		Who target;
		{
			const std::scoped_lock lock{ g_lock };
			player = g_player;
			target = g_target;
		}
		const float poolMax = static_cast<float>(Settings::GetFloat("inflation.capacity_ml", 180.0));
		const float oralMax = static_cast<float>(Settings::GetFloat("inflation.stomach_ml", 60.0));

		if (!Ui::CollapsingHeader("Fill values###fill", Ui::ImGuiTreeNodeFlags_DefaultOpen)) {
			return;
		}
		Ui::PushTextWrapPos(0.0f);
		if (Settings::GetInt("general.enabled", 1) == 0) {
			Colored(kWarn, "Fill Her Up is switched off (General page), so nobody can be filled.");
			Ui::PopTextWrapPos();
			return;
		}
		if (player.id == 0) {
			Colored(kHint, "Load a game first.");
			Ui::PopTextWrapPos();
			return;
		}
		Colored(kHint, std::format("Sets what an actor holds, in millilitres, at once and without an animation. 0 empties the hole. Vaginal and anal share {:.0f} ml; "
								   "an actor with more than {:.0f} ml in all bursts. The belly may only move once the menu is closed.",
						   poolMax * Core::kBurstMult, poolMax));
		Ui::Spacing();

		Ui::TextUnformatted(("Player: " + player.name).c_str());
		ActorBlock(1, player, poolMax, oralMax);
		Ui::Spacing();

		if (target.id == 0) {
			Ui::TextUnformatted("Target: nobody");
			Colored(kHint, "Look at somebody and open the menu again, or select them in the console.");
		} else {
			Ui::TextUnformatted(("Target: " + target.name + (target.source == Source::kConsole ? " (selected in the console)" : "")).c_str());
			ActorBlock(2, target, poolMax, oralMax);
		}
		Ui::PopTextWrapPos();
		Ui::Spacing();
	}

	void Reopened()
	{
		g_slots.clear();
		g_looked = {};
		const std::scoped_lock lock{ g_lock };
		g_target = {};
	}

	void Closed()
	{
		for (auto& [key, slot] : g_slots) {
			if (!slot.active) {
				continue;
			}
			slot.active = false;
			slot.value = Settled(slot.value);
			Core::Pools   pools;
			std::uint32_t seq = 0;
			bool          busy = false;
			EngineState::With([&](Core::PoolStore& a_pools, Core::JobQueue& a_jobs) {
				pools = a_pools.Get(key.first);
				seq = a_pools.Seq(key.first);
				busy = a_jobs.IsBusy(key.first);
			});
			const float held = key.second == 1 ? pools.vag : (key.second == 2 ? pools.anal : pools.oral);
			if (!busy && Differs(slot.value, held)) {
				Send(key.first, key.second, slot, seq);
			}
		}
	}
}
