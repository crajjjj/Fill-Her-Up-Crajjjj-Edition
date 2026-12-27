#pragma once

#include <cstdint>

namespace RE
{
	class TESObjectREFR;
}

// PourFX for other SKSE plugins: the functions of PourFX.psc as C exports.
//
// Copy this header into your project. Do not call the names below directly, that would
// not link; look them up in the loaded DLL, from kPostLoad on:
//
//     if (const auto dll = GetModuleHandleA("PourFX.dll")) {
//         const auto start = reinterpret_cast<decltype(&PourFX_Start)>(GetProcAddress(dll, "PourFX_Start"));
//         const auto stop = reinterpret_cast<decltype(&PourFX_Stop)>(GetProcAddress(dll, "PourFX_Stop"));
//         if (start && stop) {
//             const auto pour = start(actor, "WEAPON", "water", 120.0f);
//             ...
//             stop(pour);
//         }
//     }
//
// Start pours once a game is loaded; a pour asked for before that is dropped.
//
// Handles are above 0 and shared with Papyrus; 0 means nothing was started (no source, no
// flow, an unknown liquid, or PourFX is off). Every pour ends when a game is loaded, or
// about a second after its source or node is gone. Past the number of pours the user's
// settings allow, a new one closes the oldest.
//
// Units: flow is millilitres per second (a trickle 5, a jug 100 to 200, a bucket 500 and
// up; 2000 at most), volume millilitres, speed metres per second, offsets game units.
//
// Threads: nothing here touches the scene, calls are queued for the next frame. Handles
// may be used from any thread. A call that takes a reference needs that reference to be
// alive for the length of the call, so make it where you may hold one.
//
// Strings may be null, which means "".

extern "C" {

// Of the mod: major * 10000 + minor * 100 + patch, 0.1.0 is 100.
std::uint32_t PourFX_GetVersion();
// Of this header: goes up when functions are added. None is ever changed or removed.
std::uint32_t PourFX_GetInterfaceVersion();

// Pours from a node of the source ("" is its root) until stopped.
std::int32_t PourFX_Start(RE::TESObjectREFR* source, const char* node, const char* liquid, float flow);
// The same for a number of seconds; 0 is until stopped.
std::int32_t PourFX_Pour(RE::TESObjectREFR* source, const char* node, const char* liquid, float flow, float seconds);
// Empties a vessel: starts at flow, weakens as it drains and ends dripping.
std::int32_t PourFX_PourVolume(RE::TESObjectREFR* source, const char* node, const char* liquid, float volume, float flow);
// Everything there is to set. volume above 0 drains like PourVolume; speed 0 picks one
// that suits the flow. space, whose axes the direction and the offset are in:
//   0  the source's: x right, y forward, z up
//   1  the node's own
//   2  the world's; the offset is then the world position itself, and source only has to
//      be something in the same cell
std::int32_t PourFX_PourEx(RE::TESObjectREFR* source, const char* node, const char* liquid, float flow, float seconds, float volume, float speed,
	std::int32_t space, float dirX, float dirY, float dirZ, float offsetX, float offsetY, float offsetZ);

// Closes the mouth; what is in the air falls, puddles dry in their own time.
void PourFX_Stop(std::int32_t handle);
// Every pour of this source.
void PourFX_StopFrom(RE::TESObjectREFR* source);
// Every pour there is, other mods' as well. clear also removes all liquid at once.
void PourFX_StopAll(bool clear);

// Changes the flow of a running pour; 0 stops it.
void PourFX_SetFlow(std::int32_t handle, float flow);
// Off, what lands from now on leaves no puddle; one that is there dries in its own time.
// On is how every pour starts, unless the user's settings allow no puddles at all.
// Since interface version 2.
void PourFX_SetPuddles(std::int32_t handle, bool on);
// True from the call that started it until its mouth has closed.
bool PourFX_IsPouring(std::int32_t handle);
// Millilitres poured so far; 0 once it has ended.
float PourFX_GetPoured(std::int32_t handle);
}
