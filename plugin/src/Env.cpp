#include "Env.h"

namespace Env
{
	namespace
	{
		State             g_state;
		std::atomic<bool> g_slifPlugin{ false };
		std::atomic<bool> g_creampie{ false };

		// Every SKSEMenuFramework.dll export the menu reaches, by the name the
		// vendored header binds it to. The header's ImGui wrappers call through
		// GetProcAddress with NO null check, so a missing export is a crash at the
		// call site; probing them all here turns that into "menu disabled" at load.
		// Keep in step with Menu.cpp, RacesPage.cpp and KeyCapture.cpp.
		constexpr std::array kFrameworkExports{
			"AddSectionItem",
			"RegisterInpoutEvent",  // sic: the framework's own spelling
			"RegisterEventPriority",
			"UnregisterEvent",
			"igBeginTooltip",
			"igButton",
			"igCheckbox",
			"igCollapsingHeader_TreeNodeFlags",
			"igEndTooltip",
			"igGetFontSize",
			"igInputFloat",
			"igInputInt",
			"igInputText",
			"igIsItemActive",
			"igIsItemHovered",
			"igPopID",
			"igPopStyleColor",
			"igPopStyleVar",
			"igPopTextWrapPos",
			"igPushID_Int",
			"igPushStyleColor_Vec4",
			"igPushStyleVar_Float",
			"igPushTextWrapPos",
			"igSameLine",
			"igSeparator",
			"igSetNextItemWidth",
			"igSliderFloat",
			"igSliderInt",
			"igSmallButton",
			"igSpacing",
			"igTextUnformatted",
		};

		void ProbeFramework()
		{
			const HMODULE module = ::GetModuleHandleW(L"SKSEMenuFramework");
			if (!module) {
				g_state.frameworkWhy = "SKSE Menu Framework is not installed";
				return;
			}
			std::string missing;
			for (const char* name : kFrameworkExports) {
				if (!::GetProcAddress(module, name)) {
					missing += missing.empty() ? "" : ", ";
					missing += name;
				}
			}
			if (!missing.empty()) {
				g_state.frameworkWhy = "this SKSE Menu Framework lacks: " + missing;
				return;
			}
			g_state.frameworkOk = true;
		}
	}

	void DetectModules()
	{
		g_state = {};
		g_state.configDir = std::filesystem::path{ "Data" } / "SKSE" / "Plugins" / "FillHerUp";
		// SLIF NG by its file name. "SLIFNG" is the name it gives SKSE, which the scripts
		// ask for; the file has been BodyInflationNG.dll since 0.4.11.
		g_state.slifNG = ::GetModuleHandleW(L"BodyInflationNG") != nullptr || ::GetModuleHandleW(L"SLIFNG") != nullptr;
		ProbeFramework();
		logger::info("SKSE Menu Framework: {}", g_state.frameworkOk ? "ready" : g_state.frameworkWhy);
		logger::info("SLIF NG: {}", g_state.slifNG ? "loaded" : "not loaded");
	}

	void DetectPlugins()
	{
		auto* data = RE::TESDataHandler::GetSingleton();
		if (!data) {
			return;
		}
		const auto has = [&](std::string_view a_name) {
			return data->LookupLoadedModByName(a_name) != nullptr || data->LookupLoadedLightModByName(a_name) != nullptr;
		};
		g_slifPlugin.store(has("SexLab Inflation Framework.esp"));
		g_creampie.store(has("TullAnimatedCreampie.esp"));
		logger::info("Inflation framework plugin: {}. Animated Creampie: {}.", g_slifPlugin.load() ? "present" : "absent", g_creampie.load() ? "present" : "absent");
	}

	bool SlifPlugin()
	{
		return g_slifPlugin.load();
	}

	bool Creampie()
	{
		return g_creampie.load();
	}

	const State& Get()
	{
		return g_state;
	}

	bool Meets(Core::Needs a_needs, bool a_useSlif)
	{
		switch (a_needs) {
		case Core::Needs::Slif:
			return g_state.slifNG || g_slifPlugin.load();
		case Core::Needs::OwnBelly:
			return !(g_state.slifNG && a_useSlif);
		case Core::Needs::OldSlif:
			return g_slifPlugin.load() && !g_state.slifNG && a_useSlif;
		case Core::Needs::Creampie:
			return g_creampie.load();
		default:
			return true;
		}
	}
}
