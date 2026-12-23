#pragma once

// The Races page: how much one orgasm of a partner adds, for every humanoid race
// of the load order and every creature key the settings know. Drawn from
// Settings and Races, not from the model: most of its rows have no line in any
// file until they are moved.

namespace RacesPage
{
	// Inside a framework callback only (ImGui)
	void Draw();
	// The menu was opened again, or the file was re-read: show what it holds
	void Reopened();
	// The menu closed: write a slider that was still held
	void Closed();
}
