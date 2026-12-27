#pragma once

// The Debug page: what the player and the targeted actor hold, with a slider for each
// hole. The page only asks: the scripts change the pools (sr_inflateQuest.SetHole), so
// the belly, the factions and the copies other mods read follow as with any fill.

namespace DebugPage
{
	// Inside a framework callback only (ImGui)
	void Draw();
	// The menu was opened again: whoever is targeted now
	void Reopened();
	// The menu closed: a slider that was still held counts
	void Closed();
}
