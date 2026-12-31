#pragma once

// Where an actor's weapon really is, and the repair for one who no longer draws.
//
// A weapon is away, out, or on its way between the two, and the way ends only when the draw
// or sheathe animation says so ("weaponDraw", "weaponSheathe"). An animation that is cut off
// never says it, and she is left "drawing" or "sheathing" for good. Left "drawing", the game
// ignores every further request to draw. A request to sheathe is passed to the animation,
// stays "asked for" when that refuses, and the next request to draw turns "asked to sheathe"
// into "drawn" with no animation at all. From there on what the game believes and what her
// body shows never meet again: she neither draws nor fights, until her 3D is rebuilt.
// (The states and what each request does to them are read from Actor::DrawWeaponMagicHands
// and the weapon handlers of SkyrimSE 1.7.104. That an idle cuts the animation off and that
// the animation then refuses is what the reports of stuck followers show.)
//
// Fill Her Up holds an NPC with an idle while she expels. A follower beside a player with
// weapons out draws again the moment she is told to sheathe, and Actor.IsWeaponDrawn() is
// false while she draws: the idle landed on that draw. The scripts now wait for State() to
// say "sheathed" (sr_inflateQuest.SheatheForIdle).

namespace Weapon
{
	// The game's own state plus one, which leaves 0 for "no answer" (no such actor, or a
	// native that is not bound): 1 sheathed, 2 asked to draw, 3 drawing, 4 drawn,
	// 5 asked to sheathe, 6 sheathing. Main thread: a request to draw or sheathe
	// (Actor::DrawWeaponMagicHands, SkyrimSE 1.7.104 0x140675930) clears the state to
	// "sheathed" and sets the new one in a second step, so a look from another thread can
	// land in between and read "sheathed" while she draws or still holds the weapon.
	std::int32_t State(RE::Actor* a_actor);

	// Main thread. A sheathe, asked of the animation graph the way the game's own forced
	// sheathe asks: the graph plays it, or has nothing to sheathe and she counts as sheathed
	// at once. For the console, on an actor who is stuck. One who is sheathed is left alone.
	// True = her state changed.
	bool Settle(RE::Actor* a_actor);

	// Main thread. For an NPC the expel idle just let go: her state is looked at twice a
	// second, and if it stays "drawing" or "sheathing" for 3 s of play, Settle repairs it.
	// Any other state ends the watch, and so do 10 s of play. The look before the idle
	// cannot see a draw that begins after it (3.0.8: a follower
	// beside a player with weapons out still froze, "drawing"), so this mends it after.
	void Watch(RE::Actor* a_actor);

	// The natives, called by Papyrus::Register
	void RegisterNatives(RE::BSScript::IVirtualMachine* a_vm);
}
