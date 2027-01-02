#include "core/MlKeys.h"

#include <algorithm>
#include <array>
#include <cctype>
#include <cmath>
#include <unordered_set>

namespace Core
{
	namespace
	{
		struct Moved
		{
			std::string_view from;
			std::string_view to;
		};

		constexpr std::array kKeys{
			Moved{ "inflation.max_inflation", "inflation.capacity_ml" },
			Moved{ "inflation.max_oral", "inflation.stomach_ml" },
			Moved{ "inflation.unlisted_race", "inflation.unlisted_race_ml" },
			Moved{ "inflation.unlisted_creature", "inflation.unlisted_creature_ml" },
			Moved{ "deflation.removal_vaginal", "deflation.vaginal_ml_per_hour" },
			Moved{ "deflation.removal_anal", "deflation.anal_ml_per_hour" },
			Moved{ "deflation.removal_oral", "deflation.oral_ml_per_hour" },
		};

		// every line of these is an amount
		constexpr std::array kSections{
			Moved{ "races", "races_ml" },
			Moved{ "creatures", "creatures_ml" },
		};

		std::string Lower(std::string_view a_text)
		{
			std::string out{ a_text };
			std::transform(out.begin(), out.end(), out.begin(), [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
			return out;
		}

		bool Number(const Scalar& a_value, double& a_out)
		{
			if (const auto* i = std::get_if<std::int64_t>(&a_value)) {
				a_out = static_cast<double>(*i);
				return true;
			}
			if (const auto* f = std::get_if<double>(&a_value)) {
				a_out = *f;
				return std::isfinite(*f);
			}
			return false;
		}
	}

	std::string MlKeyFor(std::string_view a_key)
	{
		const std::string lower = Lower(a_key);
		for (const auto& key : kKeys) {
			if (lower == key.from) {
				return std::string{ key.to };
			}
		}
		const auto dot = a_key.find('.');
		if (dot == std::string_view::npos || a_key.find('.', dot + 1) != std::string_view::npos) {
			return {};
		}
		for (const auto& section : kSections) {
			if (std::string_view{ lower }.substr(0, dot) == section.from) {
				return std::string{ section.to } + std::string{ a_key.substr(dot) };
			}
		}
		return {};
	}

	std::string_view MlCarryNote()
	{
		return "Since 3.2.0 an amount of cum is a number of millilitres, under a key of its own:\n"
			   "capacity_ml, stomach_ml, unlisted_race_ml, unlisted_creature_ml, vaginal_ml_per_hour,\n"
			   "anal_ml_per_hour, oral_ml_per_hour, and the tables [races_ml] and [creatures_ml]. These\n"
			   "were filled in from the older lines (max_inflation, max_oral, unlisted_race,\n"
			   "unlisted_creature, removal_vaginal, removal_anal, removal_oral, [races], [creatures])\n"
			   "at 30 ml for every 1.0. An older line is only looked at when its millilitre line is\n"
			   "missing: it can be deleted, unless you mean to go back to 3.1.0 or older.";
	}

	std::vector<Edit> MlCarryOver(const ConfigDoc& a_user)
	{
		std::vector<Edit> edits;
		if (!a_user.Ok()) {
			return edits;
		}
		std::unordered_set<std::string> have;
		for (const auto& entry : a_user.Entries()) {
			have.insert(Lower(entry.key));
		}
		const auto& entries = a_user.Entries();
		for (auto it = entries.rbegin(); it != entries.rend(); ++it) {
			const std::string to = MlKeyFor(it->key);
			double            steps = 0.0;
			if (to.empty() || !Number(it->value, steps) || steps < 0.0 || !have.insert(Lower(to)).second) {
				continue;
			}
			// 0.2 * 30 is 6.000000000000001 in binary: the file gets 6.0
			edits.push_back(Edit{ to, std::round(steps * kLegacyMlPerStep * 1000.0) / 1000.0, true });
		}
		return edits;
	}
}
