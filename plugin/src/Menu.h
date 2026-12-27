#pragma once

// The Fill Her Up pages in SKSE Menu Framework's Mod Control Panel: one page per
// section of FillHerUp.toml, drawn from Core::Model, the Races page and the Debug page.

namespace Menu
{
	// Called once, at kPostPostLoad. Does nothing (and logs why) when the
	// framework is missing or too old; the settings then live in FillHerUp.toml
	// alone, which is edited by hand.
	void Register();
}
