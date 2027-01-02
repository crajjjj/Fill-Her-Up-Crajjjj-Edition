#include "Races.h"

#include "Settings.h"

namespace Races
{
	namespace
	{
		std::mutex                               g_lock;
		std::shared_ptr<const std::vector<Info>> g_humanoid = std::make_shared<const std::vector<Info>>();

		// sr_inflateQuest.GetRaceIndex, the order of the old creature race list
		constexpr std::array kLegacyCreatures{
			"Ashhoppers", "Bears", "Boars", "Wolves", "Chaurus", "ChaurusHunters", "ChaurusReapers", "Chickens",
			"Cows", "Deers", "Dogs", "DragonPriests", "Dragons", "Draugrs", "DwarvenBallistas", "DwarvenCenturions",
			"DwarvenSpheres", "DwarvenSpiders", "Falmers", "FlameAtronach", "Foxes", "FrostAtronach", "Gargoyles", "Giants",
			"Goats", "Hagravens", "Horkers", "Horses", "IceWraiths", "Lurkers", "Mammoths", "Mudcrabs",
			"Netches", "Rabbits", "Rieklings", "SabreCats", "Seekers", "Skeevers", "Slaughterfishes", "StormAtronach",
			"Spiders", "LargeSpiders", "GiantSpiders", "Spriggans", "Trolls", "VampireLords", "Werewolves", "WispMothers"
		};

		// race keys the old code folded into one amount
		constexpr std::array<std::pair<std::string_view, std::string_view>, 5> kAliases{ {
			{ "canines", "Wolves" },
			{ "wolf", "Wolves" },
			{ "boarsany", "Boars" },
			{ "boarsmounted", "Boars" },
			{ "wisps", "WispMothers" },
		} };

		std::string Lower(std::string_view a_text)
		{
			std::string out{ a_text };
			std::transform(out.begin(), out.end(), out.begin(), [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
			return out;
		}

		// Read the keyword list directly: no helper that dereferences what it finds
		bool IsHumanoid(const RE::TESRace* a_race)
		{
			if (!a_race || !a_race->keywords) {
				return false;
			}
			for (std::uint32_t i = 0; i < a_race->numKeywords; ++i) {
				const auto* keyword = a_race->keywords[i];
				if (keyword && keyword->formEditorID == "ActorTypeNPC"sv) {
					return true;
				}
			}
			return false;
		}
	}

	void Scan()
	{
		std::vector<Info> found;
		auto*             data = RE::TESDataHandler::GetSingleton();
		if (!data) {
			return;
		}
		for (const auto* race : data->GetFormArray<RE::TESRace>()) {
			if (!IsHumanoid(race) || race->data.flags.any(RE::RACE_DATA::Flag::kChild)) {
				continue;
			}
			Info        info;
			const char* id = race->formEditorID.c_str();
			info.editorID = id ? id : "";
			info.key = Settings::KeyPart(info.editorID);
			if (info.key.empty()) {
				continue;
			}
			const char* name = race->GetFullName();
			info.name = name && *name ? name : info.editorID;
			info.playable = race->data.flags.any(RE::RACE_DATA::Flag::kPlayable);
			found.push_back(std::move(info));
		}
		std::sort(found.begin(), found.end(), [](const Info& a, const Info& b) {
			if (a.playable != b.playable) {
				return a.playable;
			}
			const auto an = Lower(a.name);
			const auto bn = Lower(b.name);
			return an != bn ? an < bn : Lower(a.editorID) < Lower(b.editorID);
		});
		logger::info("Races: {} humanoid races in this load order", found.size());
		std::scoped_lock lock{ g_lock };
		g_humanoid = std::make_shared<const std::vector<Info>>(std::move(found));
	}

	std::shared_ptr<const std::vector<Info>> Humanoid()
	{
		std::scoped_lock lock{ g_lock };
		return g_humanoid;
	}

	std::string HumanoidKey(const RE::TESRace* a_race)
	{
		if (!a_race) {
			return {};
		}
		const char* id = a_race->formEditorID.c_str();
		return id ? Settings::KeyPart(id) : std::string{};
	}

	std::string CreatureKey(std::string_view a_raceKey)
	{
		const std::string lower = Lower(a_raceKey);
		for (const auto& [alias, key] : kAliases) {
			if (lower == alias) {
				return std::string{ key };
			}
		}
		return Settings::KeyPart(a_raceKey);
	}

	double HumanoidAmount(const RE::TESRace* a_race)
	{
		const double unlisted = Settings::GetFloat("inflation.unlisted_race_ml", 22.5);
		const auto   key = HumanoidKey(a_race);
		return key.empty() ? unlisted : Settings::GetFloat("races_ml." + key, unlisted);
	}

	double CreatureAmount(std::string_view a_raceKey)
	{
		const double unlisted = Settings::GetFloat("inflation.unlisted_creature_ml", 22.5);
		const auto   key = CreatureKey(a_raceKey);
		if (key.empty()) {
			return unlisted;
		}
		const std::string full = "creatures_ml." + key;
		if (!Settings::Get(full)) {
			Settings::AddIfMissing(full, unlisted);
			logger::info("Creature \"{}\" seen for the first time: added to FillHerUp.toml at {} ml", key, unlisted);
			return unlisted;
		}
		return Settings::GetFloat(full, unlisted);
	}

	const char* LegacyCreatureKey(int a_index)
	{
		return a_index >= 0 && static_cast<std::size_t>(a_index) < kLegacyCreatures.size() ? kLegacyCreatures[static_cast<std::size_t>(a_index)] : nullptr;
	}
}
