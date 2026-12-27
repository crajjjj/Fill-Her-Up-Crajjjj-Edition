#include "Env.h"

namespace Env
{
	namespace
	{
		State g_state;

		// Every SKSEMenuFramework.dll export the menu reaches, by the name the
		// vendored header binds it to. The header's ImGui wrappers call through
		// GetProcAddress with NO null check, so a missing export is a crash at the
		// call site; probing them all here turns that into "menu disabled" at load.
		// Keep in step with Menu.cpp, RacesPage.cpp, DebugPage.cpp and KeyCapture.cpp.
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
			"igPopTextWrapPos",
			"igPushID_Int",
			"igPushStyleColor_Vec4",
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
		ProbeFramework();
		logger::info("SKSE Menu Framework: {}", g_state.frameworkOk ? "ready" : g_state.frameworkWhy);
		// The two mods the scripts cannot do without, by file name. SLIF NG gives SKSE the
		// name "SLIFNG", which the scripts ask for; its file has been BodyInflationNG.dll
		// since 0.4.11.
		g_state.slifNG = ::GetModuleHandleW(L"BodyInflationNG") != nullptr || ::GetModuleHandleW(L"SLIFNG") != nullptr;
		g_state.audioUtil = ::GetModuleHandleW(L"AudioUtil") != nullptr;
		if (!g_state.slifNG) {
			logger::error("SLIF NG is not installed. Fill Her Up needs it: no belly grows without it.");
		}
		if (!g_state.audioUtil) {
			logger::error("AudioUtil is not installed. Fill Her Up needs it: there are no moans without it.");
		}
	}

	const State& Get()
	{
		return g_state;
	}
}
