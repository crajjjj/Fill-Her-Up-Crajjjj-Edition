#pragma once

// FillHerUp_Menu.toml: how the menu presents each FillHerUp.toml key (page, group, label,
// tooltip, control). Presentation only - it holds no values and no defaults, and
// the menu works without it (every key then renders as a plain field).

#include <filesystem>
#include <optional>
#include <string>
#include <string_view>
#include <unordered_map>
#include <vector>

namespace Core
{
	enum class Control
	{
		Auto,     // not said: pick from the value's TOML type
		Flag,     // int 0/1 as a checkbox
		Int,
		Percent,  // int as a slider with a % sign: 0..100, or the row's min..max
		Float,
		Text,
		Key       // int: a DirectInput scan code, set by pressing the key (-1 = none)
	};

	struct SettingSpec
	{
		std::string           key;
		std::string           group;
		std::string           label;
		std::string           tip;
		std::string           unit;  // shown after the number, e.g. "%" or "s"
		Control               control = Control::Auto;
		std::optional<double> min;
		std::optional<double> max;
		std::optional<double> step;
	};

	struct PageSpec
	{
		std::string section;  // the [table] of FillHerUp.toml this page edits
		std::string title;
		std::string note;  // one line under the title, optional
		std::string parent;  // draw this section on that section's page, optional
		Control     control = Control::Auto;  // for keys of the section the schema does not list
	};

	class Schema
	{
	public:
		// False (Error() says why) when the file is missing or does not parse. The
		// schema is then empty, which is a valid state: nothing is annotated.
		bool Load(const std::filesystem::path& a_file);
		bool LoadText(std::string_view a_text);

		const std::string&              Error() const { return _error; }
		const std::vector<PageSpec>&    Pages() const { return _pages; }
		const std::vector<SettingSpec>& Settings() const { return _settings; }  // file order
		const SettingSpec*              Find(std::string_view a_key) const;
		const PageSpec*                 FindPage(std::string_view a_section) const;
		// A section or a key of an older version that nothing reads any more. A user's file
		// keeps it; the menu leaves it out.
		bool                            Retired(std::string_view a_name) const;

	private:
		std::vector<PageSpec>                        _pages;
		std::vector<SettingSpec>                     _settings;
		std::vector<std::string>                     _retired;
		std::unordered_map<std::string, std::size_t> _byKey;
		std::string                                  _error;
	};

	const char* ControlName(Control a_control);
}
