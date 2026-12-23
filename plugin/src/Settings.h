#pragma once

// The settings everything but the menu's generic pages reads: FillHerUp.toml (the
// user's file) over FillHerUp.defaults.toml (shipped with the mod). The user's
// file is never part of the mod archive: it is created here on first launch as a
// copy of the defaults, so a mod update cannot overwrite it, and a key an update
// adds runs at its shipped default until the user changes it.
//
// Thread-safe: the scripts call in from VM threads, the menu from its render
// thread. No game calls in here.

#include "core/ConfigDoc.h"

namespace Settings
{
	// Once, at kDataLoaded
	void Init(const std::filesystem::path& a_dir);

	// False while FillHerUp.toml cannot be read or parsed; reads then answer from
	// the shipped defaults and nothing is written.
	bool        Ok();
	std::string Error();

	// Re-read FillHerUp.toml (the menu wrote it, or it was edited by hand).
	// Returns true when what it holds changed.
	bool Reload();

	// Counts every change of what the settings hold
	std::uint64_t Generation();

	// The user's value, else the shipped default. Keys are section.name and are
	// matched without regard to case: a Papyrus string arrives in whatever casing
	// the game's string pool saw first.
	std::optional<Core::Scalar> Get(std::string_view a_key);
	std::int64_t                GetInt(std::string_view a_key, std::int64_t a_fallback);
	double                      GetFloat(std::string_view a_key, double a_fallback);
	std::string                 GetString(std::string_view a_key, std::string a_fallback);
	bool                        InUserFile(std::string_view a_key);

	// Write one value to the user's file, in place (comments survive); a missing
	// key is added under its [section]. The value takes the type the key already
	// has (12.0 written to an int key is stored as 12). False when the file
	// refused it or a_key is not a plain section.name.
	bool Set(std::string_view a_key, const Core::Scalar& a_value);

	// The same, but a key the user's file or the defaults already hold is left alone
	bool AddIfMissing(std::string_view a_key, const Core::Scalar& a_value);

	// Every key of one [section], the user's file first, then what only the
	// defaults hold: (name as spelled in the file, value)
	std::vector<std::pair<std::string, Core::Scalar>> Section(std::string_view a_section);

	// True while the user's file says nothing the shipped defaults do not: every
	// key it holds is a default key at its default value.
	bool Pristine();

	// "Morph 1" -> "Morph1": the only characters a key written by this plugin has
	// are letters, digits and '_', so it is always a bare TOML key
	std::string KeyPart(std::string_view a_text);
}
