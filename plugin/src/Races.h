#pragma once

// How much one orgasm of a partner adds, by race, in millilitres. Humanoid races are
// keyed by editor ID under [races_ml], creatures by SexLab race key under
// [creatures_ml]; a race without a line uses inflation.unlisted_race_ml /
// unlisted_creature_ml. Nothing has to be registered: the menu lists every humanoid
// race of the load order.

namespace Races
{
	struct Info
	{
		std::string editorID;  // "NordRaceVampire"
		std::string name;      // "Nord"
		std::string key;       // the name of its line under [races_ml]
		bool        playable = false;
	};

	// Once, at kDataLoaded on the main thread: every humanoid race that is not a
	// child race, playable races first, then by name.
	void Scan();
	// The list as last scanned (empty before the game data is loaded); the menu
	// keeps the pointer for the frame it draws.
	std::shared_ptr<const std::vector<Info>> Humanoid();

	// The amounts, before inflation.cum_mult
	double HumanoidAmount(const RE::TESRace* a_race);
	// a_raceKey as SexLab names the creature. A key seen for the first time gets
	// its own line in the user's file (at the unlisted amount), so it shows up in
	// the menu.
	double CreatureAmount(std::string_view a_raceKey);

	// The line a race or creature key is stored under ("" = cannot be stored)
	std::string HumanoidKey(const RE::TESRace* a_race);
	std::string CreatureKey(std::string_view a_raceKey);

	// The 48 creature keys of the old race list, by its index (nullptr past the end)
	const char* LegacyCreatureKey(int a_index);
}
