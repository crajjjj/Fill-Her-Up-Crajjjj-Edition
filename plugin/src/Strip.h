#pragma once

// Undressing while expelling, the game side: which of the armors an actor wears lie on an
// opening (core/Strip.h says what "lie on" means). Read from the actor's loaded 3D: every
// worn armor's shapes, their skin bones and their vertex buffers, the copy the engine keeps
// for skinning. Nothing is changed and nothing is cached.
//
// What stays on, whatever it covers:
//   - the body itself (the actor's skin armor, and any shape drawn with the skin shader: an
//     outfit mesh carries its own copy of the body)
//   - a schlong or a strap-on (anything weighted to the penis shaft bones), a tongue
//   - an item with no name, and a non-playable one outside the clothing slots 30-43:
//     schlongs, pubic hair, skin patches, effect meshes. In those slots a non-playable
//     item is what an NPC wears and may come off
//   - pubic hair that is an ordinary wearable item, known by its name or mesh path
//   - an item with a NoStrip keyword, or a Devious Devices device
//   - an item in a slot the caller asked to keep
// HDT-SMP collision proxies inside an outfit ("Virtual..." shapes) and culled shapes do not
// count towards their item.

#include "core/Strip.h"

namespace Strip
{
	struct Item
	{
		RE::TESObjectARMO*  armor = nullptr;
		Core::Strip::Counts counts;
		std::uint32_t       covered = 0;     // Core::Strip::Zone bits
		const char*         kept = nullptr;  // why it stays on, nullptr = it may come off
	};

	// Every armor the actor's 3D shows, with what it covers. Empty when the 3D is not
	// loaded. Walks the scene graph: call from the main thread only.
	std::vector<Item> Survey(RE::Actor* a_actor, std::uint32_t a_keepSlots);

	// The natives, called by Papyrus::Register
	void RegisterNatives(RE::BSScript::IVirtualMachine* a_vm);
}
