#include "Leaks.h"

namespace Leaks
{
	namespace
	{
		constexpr auto kScript = "FHUNative"sv;

		// bool  AccuratePenetration_AddHoleFluid(RE::ActorHandle, PenetrationSite, float)
		// float AccuratePenetration_GetHoleFluid(RE::ActorHandle, PenetrationSite)
		// A handle travels as its 32-bit value; the site is an std::uint8_t enum with
		// 1 mouth, 2 anus, 3 vagina. AddHoleFluid only queues the work for the next frame, and
		// answers true for any actor that exists, also with the cum system switched off.
		using AddHoleFluid_t = bool (*)(std::uint32_t, std::uint8_t, float);
		using GetHoleFluid_t = float (*)(std::uint32_t, std::uint8_t);

		constexpr float kMostAtOnce = 20.0f;  // about eight ejaculations; more only pools at the hole

		bool           g_installed = false;
		AddHoleFluid_t g_add = nullptr;
		GetHoleFluid_t g_held = nullptr;

		bool Usable()
		{
			return g_add && g_held;
		}

		std::optional<std::uint8_t> Site(std::int32_t a_hole)
		{
			if (a_hole < 1 || a_hole > 3) {
				return std::nullopt;
			}
			return static_cast<std::uint8_t>(4 - a_hole);
		}

		// Accurate Penetration lets cum out where the canal meets the rest of the body, and
		// knows the canal by the bone only its skin is weighted to (DeepNode in ppa-body.toml;
		// these are the shipped names). Clothes that cover her, male bodies and bodies without
		// a canal have no mesh with that bone. It would find that out itself, but it goes on
		// looking for up to five seconds and then drops the cum without a word.
		bool HasCanal(RE::NiAVObject* a_root, const RE::BSFixedString& a_bone)
		{
			bool found = false;
			RE::BSVisit::TraverseScenegraphGeometries(a_root, [&](RE::BSGeometry* a_geometry) {
				const auto* skin = a_geometry->GetAppCulled() ? nullptr : a_geometry->GetGeometryRuntimeData().skinInstance.get();
				if (!skin || !skin->bones || !skin->skinData) {
					return RE::BSVisit::BSVisitControl::kContinue;
				}
				const std::uint32_t count = skin->skinData->GetBoneCount();
				for (std::uint32_t i = 0; i < count; ++i) {
					if (const auto* bone = skin->bones[i]; bone && bone->name == a_bone) {
						found = true;
						return RE::BSVisit::BSVisitControl::kStop;
					}
				}
				return RE::BSVisit::BSVisitControl::kContinue;
			});
			return found;
		}

		bool HasOpening(RE::Actor* a_actor, std::int32_t a_hole)
		{
			auto* root = a_actor && a_actor->Is3DLoaded() ? a_actor->Get3D(false) : nullptr;
			if (!root) {
				return false;
			}
			switch (a_hole) {
			case 1:
				return HasCanal(root, "VaginaDeep1");
			case 2:
				return HasCanal(root, "NPC Anus Deep2");
			case 3:
				return true;  // the gap between the lips: part of every head
			default:
				return false;
			}
		}

		std::int32_t LeakCheck(RE::StaticFunctionTag*, RE::Actor* a_actor, std::int32_t a_hole)
		{
			return static_cast<std::int32_t>(Check(a_actor, a_hole));
		}

		void LeakPour(RE::StaticFunctionTag*, RE::Actor* a_actor, std::int32_t a_hole, float a_volume)
		{
			Pour(a_actor, a_hole, a_volume);
		}

		float LeakHeld(RE::StaticFunctionTag*, RE::Actor* a_actor, std::int32_t a_hole)
		{
			return Held(a_actor, a_hole);
		}
	}

	void Detect()
	{
		const HMODULE module = ::GetModuleHandleW(L"AccuratePenetration");
		g_installed = module != nullptr;
		g_add = module ? reinterpret_cast<AddHoleFluid_t>(::GetProcAddress(module, "AccuratePenetration_AddHoleFluid")) : nullptr;
		g_held = module ? reinterpret_cast<GetHoleFluid_t>(::GetProcAddress(module, "AccuratePenetration_GetHoleFluid")) : nullptr;
		logger::info("Accurate Penetration: {}", !g_installed ? "not installed" :
												 Usable()     ? "draws the leaks, where its cum system is switched on" :
																"this version cannot draw leaks (no AddHoleFluid)");
	}

	State Check(RE::Actor* a_actor, std::int32_t a_hole)
	{
		if (!Usable()) {
			return g_installed ? State::kTooOld : State::kMissing;
		}
		return HasOpening(a_actor, a_hole) ? State::kReady : State::kNoOpening;
	}

	void Pour(RE::Actor* a_actor, std::int32_t a_hole, float a_volume)
	{
		const auto site = Site(a_hole);
		if (!Usable() || !site || !a_actor || !a_actor->Is3DLoaded() || !std::isfinite(a_volume) || a_volume <= 0.0f) {
			return;
		}
		g_add(a_actor->GetHandle().native_handle(), *site, std::min(a_volume, kMostAtOnce));
	}

	float Held(RE::Actor* a_actor, std::int32_t a_hole)
	{
		const auto site = Site(a_hole);
		return Usable() && site && a_actor ? g_held(a_actor->GetHandle().native_handle(), *site) : 0.0f;
	}

	void RegisterNatives(RE::BSScript::IVirtualMachine* a_vm)
	{
		// without the "callable from tasklets" flag of the other natives: Papyrus then runs
		// them on the main thread, where the meshes and Accurate Penetration's books are
		a_vm->RegisterFunction("LeakCheck"sv, kScript, LeakCheck);
		a_vm->RegisterFunction("LeakPour"sv, kScript, LeakPour);
		a_vm->RegisterFunction("LeakHeld"sv, kScript, LeakHeld);
	}
}
