#include "Pour.h"

#include "API/PourFXAPI.h"
#include "Settings.h"
#include "core/Spurts.h"

namespace Pour
{
	namespace
	{
		constexpr auto kScript = "FHUNative"sv;

		constexpr std::int32_t kNodeSpace = 1;
		constexpr float        kLeast = 1.0f;      // ml/s; a leak that still runs never stops for being small
		constexpr float        kMost = 2000.0f;    // PourFX's own limit
		constexpr float        kLongest = 600.0f;  // seconds, for a leak whose script died

		decltype(&PourFX_PourEx)    g_pour = nullptr;
		decltype(&PourFX_SetFlow)   g_setFlow = nullptr;
		decltype(&PourFX_Stop)      g_stop = nullptr;
		decltype(&PourFX_IsPouring) g_isPouring = nullptr;

		// Null in the first builds of PourFX 0.1.0: those always leave puddles
		decltype(&PourFX_SetPuddles) g_setPuddles = nullptr;

		// Where the cum leaves, in the bone's own axes: x right, y forward, z up, game units.
		// The two openings are a little outside the skin, between the places Accurate
		// Penetration uses for 3BA and for UBE bodies; the mouth is kHumanLips and kMuzzleLips below.
		struct Mouth
		{
			const char*  node;
			RE::NiPoint3 offset;
			RE::NiPoint3 direction;
		};
		constexpr std::int32_t     kOral = 3;
		const std::array<Mouth, 3> kMouths{ {
			{ "NPC Pelvis [Pelv]", { 0.0f, -1.2f, -4.2f }, { 0.0f, 0.25f, -1.0f } },
			{ "NPC Pelvis [Pelv]", { 0.0f, -5.0f, -2.5f }, { 0.0f, -0.6f, -0.8f } },
			{ "NPC Head [Head]", { 0.0f, 9.85f, -2.4f }, { 0.0f, 0.6f, -0.8f } },
		} };

		// The mouth by head and sex: at the height of the lower lip's crest and 0.15 to 0.3 in
		// front of the lip, so that the cum falls in front of lip and chin. A point behind the
		// skin, where it was up to 3.0.10 (two thirds down the chin), let it fall inside the
		// chin and show only where it came out of it.
		// Measured on the vanilla head meshes in head-bone coordinates, as the mean of the ten
		// faces FHU holds while a leak runs (MouthOpen without a tongue, EmotionWhenLeakage);
		// between those faces the lip moves by 0.4 either way on a human, 0.9 on a muzzle.
		// High Poly Head's and UBE's female lips lie within 0.25 of the vanilla ones.
		// A beast has the head bone of a human, in the same place, with a muzzle on it.
		enum class Muzzle : std::uint8_t
		{
			kKhajiit,
			kArgonian
		};
		constexpr std::array<RE::NiPoint3, 2> kHumanLips{ {
			{ 0.0f, 9.85f, -2.4f },   // female
			{ 0.0f, 10.35f, -1.9f },  // male
		} };
		constexpr std::array<std::array<RE::NiPoint3, 2>, 2> kMuzzleLips{ {
			{ { { 0.0f, 12.2f, -3.25f }, { 0.0f, 12.2f, -2.7f } } },
			{ { { 0.0f, 14.4f, -1.45f }, { 0.0f, 14.4f, -1.45f } } },
		} };

		// a_word in lower case
		bool Names(const char* a_text, std::string_view a_word)
		{
			if (!a_text) {
				return false;
			}
			const std::string_view text{ a_text };
			return std::search(text.begin(), text.end(), a_word.begin(), a_word.end(), [](char a, char b) {
				return std::tolower(static_cast<unsigned char>(a)) == b;
			}) != text.end();
		}

		std::optional<Muzzle> MuzzleNamed(const char* a_text)
		{
			if (Names(a_text, "argonian")) {
				return Muzzle::kArgonian;
			}
			if (Names(a_text, "khajiit")) {
				return Muzzle::kKhajiit;
			}
			return std::nullopt;
		}

		// By the face she wears, whose files name the head they shape (FemaleHeadKhajiit.tri, or
		// High Poly Head's copy of it): a custom race with a human head keeps the human mouth.
		// The race's editor ID only when her record lists no face. The list is read directly:
		// TESNPC::GetCurrentHeadPartByType dereferences what it finds. Null = a human mouth.
		std::optional<Muzzle> MuzzleOf(RE::Actor* a_actor)
		{
			const auto* npc = a_actor->GetActorBase();
			if (npc && npc->headParts) {
				for (std::int8_t i = 0; i < npc->numHeadParts; ++i) {
					const auto* part = npc->headParts[i];
					if (!part || part->type != RE::BGSHeadPart::HeadPartType::kFace) {
						continue;
					}
					for (const auto& morph : part->morphs) {
						if (const auto found = MuzzleNamed(morph.GetModel())) {
							return found;
						}
					}
					return MuzzleNamed(part->GetModel());
				}
			}
			const auto* race = a_actor->GetRace();
			return race ? MuzzleNamed(race->formEditorID.c_str()) : std::nullopt;
		}

		using Mean = std::shared_ptr<std::atomic<float>>;

		struct Running
		{
			std::int32_t handle{ 0 };
			Mean         mean;  // for one in spurts: what runs out of the pool, ml/s
		};

		// What runs, by actor and hole. Every pour ends when a game is loaded and handles are
		// never used twice, so an entry left over does no harm; the next start drops it.
		std::map<std::pair<RE::FormID, std::int32_t>, Running> g_running;

		bool Usable()
		{
			return g_pour && g_setFlow && g_stop && g_isPouring;
		}

		bool IsHole(std::int32_t a_hole)
		{
			return a_hole >= 1 && a_hole <= static_cast<std::int32_t>(kMouths.size());
		}

		bool PourCheck(RE::StaticFunctionTag*)
		{
			return Usable();
		}

		// The one that runs from this hole, or null
		Running* Find(RE::Actor* a_actor, std::int32_t a_hole)
		{
			const auto found = g_running.find({ a_actor->GetFormID(), a_hole });
			return found != g_running.end() && g_isPouring(found->second.handle) ? &found->second : nullptr;
		}

		// Null: PourFX is switched off or has no such liquid
		Running* Begin(RE::Actor* a_actor, std::int32_t a_hole, const std::string& a_liquid, float a_flow)
		{
			std::erase_if(g_running, [](const auto& a_entry) { return !g_isPouring(a_entry.second.handle); });
			const auto& mouth = kMouths[a_hole - 1];
			auto        offset = mouth.offset;
			if (a_hole == kOral) {
				const auto*       npc = a_actor->GetActorBase();
				const std::size_t sex = npc && !npc->IsFemale() ? 1 : 0;
				const auto        muzzle = MuzzleOf(a_actor);
				offset = muzzle ? kMuzzleLips[std::to_underlying(*muzzle)][sex] : kHumanLips[sex];
			}
			const auto pour = [&](const std::string& a_name) {
				return g_pour(a_actor, mouth.node, a_name.c_str(), std::clamp(a_flow, kLeast, kMost), kLongest, 0.0f, 0.0f, kNodeSpace,
					mouth.direction.x, mouth.direction.y, mouth.direction.z, offset.x, offset.y, offset.z);
			};
			auto handle = pour(a_liquid);
			if (handle <= 0 && _strnicmp(a_liquid.c_str(), "cum", 3) == 0) {
				handle = pour("diluted_milk" + a_liquid.substr(3));  // a PourFX without cum, cum_yellow and cum_green
			}
			if (handle <= 0) {
				return nullptr;
			}
			if (g_setPuddles && Settings::GetInt("deflation.puddles", 1) == 0) {
				g_setPuddles(handle, false);
			}
			auto& running = g_running[{ a_actor->GetFormID(), a_hole }];
			running = { handle, nullptr };
			return &running;
		}

		// A thread for as long as the pour runs. It touches nothing of the game but the pause
		// counter: PourFX takes handles from any thread and ignores one that has ended.
		void RunSpurts(std::int32_t a_handle, Mean a_mean, float a_first)
		{
			using Clock = std::chrono::steady_clock;
			Spurts spurts(a_first, static_cast<std::uint32_t>(a_handle) * 2654435761u);
			for (auto last = Clock::now(); g_isPouring(a_handle);) {
				std::this_thread::sleep_for(std::chrono::milliseconds(20));
				const auto  now = Clock::now();
				const float delta = std::min(std::chrono::duration<float>(now - last).count(), 0.1f);
				last = now;
				auto* ui = RE::UI::GetSingleton();
				if (!ui || !ui->GameIsPaused()) {  // PourFX stands still then as well
					// never 0, that would end it: between spurts it drips
					g_setFlow(a_handle, std::clamp(spurts.Step(delta, a_mean->load()), kLeast, kMost));
				}
			}
		}

		bool CanPour(RE::Actor* a_actor, std::int32_t a_hole)
		{
			return Usable() && IsHole(a_hole) && a_actor && a_actor->Is3DLoaded();
		}

		// An even stream: starts one, or changes the one that runs from this hole.
		// False = nothing runs: PourFX is missing or switched off, has no such liquid, or the
		// actor is not here.
		bool PourFlow(RE::StaticFunctionTag*, RE::Actor* a_actor, std::int32_t a_hole, RE::BSFixedString a_liquid, float a_flow)
		{
			if (!CanPour(a_actor, a_hole) || !std::isfinite(a_flow) || a_flow <= 0.0f) {
				return false;
			}
			if (const auto* running = Find(a_actor, a_hole)) {
				if (running->mean) {
					running->mean->store(a_flow);
				} else {
					g_setFlow(running->handle, std::clamp(a_flow, kLeast, kMost));
				}
				return true;
			}
			return Begin(a_actor, a_hole, a_liquid.c_str(), a_flow) != nullptr;
		}

		// The same in spurts. a_first: the top of the first one, for a pour that starts here;
		// a_mean: what runs out on average from now on. Both ml/s.
		bool PourSpurts(RE::StaticFunctionTag*, RE::Actor* a_actor, std::int32_t a_hole, RE::BSFixedString a_liquid, float a_first, float a_mean)
		{
			if (!CanPour(a_actor, a_hole) || !std::isfinite(a_first) || !std::isfinite(a_mean)) {
				return false;
			}
			const float mean = std::clamp(a_mean, 0.0f, kMost);
			auto*       running = Find(a_actor, a_hole);
			if (running && running->mean) {
				running->mean->store(mean);
				return true;
			}
			if (!running) {
				running = Begin(a_actor, a_hole, a_liquid.c_str(), kLeast);
			}
			if (!running) {
				return false;
			}
			running->mean = std::make_shared<std::atomic<float>>(mean);
			try {
				std::thread(RunSpurts, running->handle, running->mean, std::clamp(a_first, 0.0f, kMost)).detach();
			} catch (const std::system_error& e) {
				logger::warn("no thread for a leak in spurts ({}): it runs evenly", e.what());
				running->mean = nullptr;
				g_setFlow(running->handle, std::clamp(mean, kLeast, kMost));
			}
			return true;
		}

		bool PourRuns(RE::StaticFunctionTag*, RE::Actor* a_actor, std::int32_t a_hole)
		{
			return a_actor && Usable() && Find(a_actor, a_hole);
		}

		// All of her holes. Only what was started here: PourFX_StopFrom would end other mods'
		// pours as well.
		void PourStop(RE::StaticFunctionTag*, RE::Actor* a_actor)
		{
			if (!a_actor || !Usable()) {
				return;
			}
			std::erase_if(g_running, [&](const auto& a_entry) {
				if (a_entry.first.first != a_actor->GetFormID()) {
					return false;
				}
				g_stop(a_entry.second.handle);
				return true;
			});
		}
	}

	void Detect()
	{
		const HMODULE module = ::GetModuleHandleW(L"PourFX");
		const auto    look = [&]<class F>(F& a_function, const char* a_name) {
			a_function = module ? reinterpret_cast<F>(::GetProcAddress(module, a_name)) : nullptr;
		};
		look(g_pour, "PourFX_PourEx");
		look(g_setFlow, "PourFX_SetFlow");
		look(g_stop, "PourFX_Stop");
		look(g_isPouring, "PourFX_IsPouring");
		look(g_setPuddles, "PourFX_SetPuddles");
		logger::info("PourFX: {}", !module ? "not installed" : Usable() ? "pours the leaks" : "this version cannot be used (functions missing)");
		if (Usable() && !g_setPuddles) {
			logger::warn("PourFX: an older build, \"Leave puddles\" cannot switch its puddles off");
		}
	}

	void RegisterNatives(RE::BSScript::IVirtualMachine* a_vm)
	{
		// without the "callable from tasklets" flag: see Pour.h
		a_vm->RegisterFunction("PourCheck"sv, kScript, PourCheck);
		a_vm->RegisterFunction("PourFlow"sv, kScript, PourFlow);
		a_vm->RegisterFunction("PourSpurts"sv, kScript, PourSpurts);
		a_vm->RegisterFunction("PourRuns"sv, kScript, PourRuns);
		a_vm->RegisterFunction("PourStop"sv, kScript, PourStop);
	}
}
