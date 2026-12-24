#pragma once

// Which SKSE plugins this install has. Found once at launch; what is not there then
// will not appear later.

namespace Env
{
	struct State
	{
		bool                  frameworkOk = false;  // SKSE Menu Framework is loaded and has every export the menu calls
		std::string           frameworkWhy;         // why not, for the log
		bool                  slifNG = false;       // required: it shapes the belly
		bool                  audioUtil = false;    // required: it plays the moans
		std::filesystem::path configDir;            // Data\SKSE\Plugins\FillHerUp
	};

	// kPostPostLoad. Written once, before anything reads it.
	void         DetectModules();
	const State& Get();
}
