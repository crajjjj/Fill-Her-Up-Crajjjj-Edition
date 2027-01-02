#pragma once

// Amounts in FillHerUp.toml are millilitres since 3.2.0, each under a key of its own
// (inflation.capacity_ml, [races_ml], ...). Up to 3.1.0 they were steps of belly under
// other keys (inflation.max_inflation, [races], ...). A file from then keeps its old
// lines, so an older version still finds them, and gets the new keys from what the
// old ones say: once, because a new key that is in the file is never written again.
//
// Pure: no game, no SKSE. tests\core_tests.cpp runs it.

#include "core/ConfigDoc.h"

#include <string>
#include <string_view>
#include <vector>

namespace Core
{
	// millilitres for one step in a file of 3.1.0 or older (Engine.h kLegacyMl, as a double)
	constexpr double kLegacyMlPerStep = 30.0;

	// The key an amount of an older version has now: "inflation.max_inflation" gives
	// "inflation.capacity_ml", "races.NordRace" gives "races_ml.NordRace" (the name of a
	// race keeps its spelling). Empty: a_key is no such amount.
	std::string MlKeyFor(std::string_view a_key);

	// The edits that carry a file's old amounts over: one per old amount whose new key
	// the file does not hold, in millilitres, to be written only if still missing.
	// Last line first, since a new line goes right under its [section] header: the
	// lines then stand in the order the old ones have.
	std::vector<Edit> MlCarryOver(const ConfigDoc& a_user);

	// What the file says at its top once they are written (ConfigDoc::Rewrite a_note)
	std::string_view MlCarryNote();
}
