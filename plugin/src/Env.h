#pragma once

// What this install has: the SKSE plugins it loaded and the game plugins in its
// load order. Found once at launch; what is not there then will not appear later.

#include "core/Schema.h"

namespace Env
{
	struct State
	{
		bool                  frameworkOk = false;  // SKSE Menu Framework is loaded and has every export the menu calls
		std::string           frameworkWhy;         // why not, for the log
		bool                  slifNG = false;       // SLIF NG's engine is loaded
		std::filesystem::path configDir;            // Data\SKSE\Plugins\FillHerUp
	};

	// kPostPostLoad: the SKSE plugins. Written once, before anything reads it.
	void         DetectModules();
	const State& Get();

	// kDataLoaded: the game plugins. The menu may already be drawing by then, so
	// these two are atomics of their own.
	void DetectPlugins();
	bool SlifPlugin();  // SexLab Inflation Framework.esp is in the load order (old SLIF or SLIF NG)
	bool Creampie();    // TullAnimatedCreampie.esp is in the load order

	// True when a setting marked "requires" does something on this install.
	// a_useSlif is belly.use_slif as the menu shows it. A hint for dimming a row.
	bool Meets(Core::Needs a_needs, bool a_useSlif);
}
