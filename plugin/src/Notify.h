#pragma once

// Tells the scripts that FillHerUp.toml changed: one "FHU_SettingsChanged" mod
// event on the game thread, however many values were written since the last one.
// sr_inflateConfig answers by reading every setting again.

namespace Notify
{
	void SettingsChanged();
}
