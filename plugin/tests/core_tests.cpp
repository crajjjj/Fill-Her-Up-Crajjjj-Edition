// Build-time tests of the pure core, run against the SHIPPED files:
//   core-tests <SKSE\Plugins\FillHerUp>
// The plugin rewrites the user's settings in place, so the property that matters
// is "an edit changes exactly what was asked and nothing else", and the shipped
// defaults and menu layout have to agree with each other. No test framework:
// Check counts failures and main returns non-zero when there are any.

#include "core/ConfigDoc.h"
#include "core/Model.h"
#include "core/Schema.h"

#include <filesystem>
#include <fstream>
#include <functional>
#include <iostream>
#include <iterator>
#include <string>
#include <string_view>
#include <unordered_set>

// tests/engine_tests.cpp: the engine core (pools, job queue, hourly plan, save bytes)
void EngineTests(const std::function<void(bool, std::string_view, std::string_view)>& a_check);

namespace fs = std::filesystem;
using namespace Core;

namespace
{
	int g_checks = 0;
	int g_failures = 0;

	void Check(bool a_ok, std::string_view a_what, std::string_view a_detail = {})
	{
		++g_checks;
		if (!a_ok) {
			++g_failures;
			std::cout << "FAIL: " << a_what;
			if (!a_detail.empty()) {
				std::cout << " [" << a_detail << "]";
			}
			std::cout << "\n";
		}
	}

	std::string ReadAll(const fs::path& a_file)
	{
		std::ifstream in{ a_file, std::ios::binary };
		return { std::istreambuf_iterator<char>{ in }, std::istreambuf_iterator<char>{} };
	}

	void WriteAll(const fs::path& a_file, std::string_view a_text)
	{
		std::ofstream out{ a_file, std::ios::binary | std::ios::trunc };
		out << a_text;
	}

	// the shipped defaults parse, and every setting the menu layout names exists
	void ShippedFiles(const fs::path& a_dir)
	{
		ConfigDoc defaults;
		Check(defaults.Load(a_dir / "FillHerUp.defaults.toml"), "defaults file loads", defaults.Error());
		Schema schema;
		Check(schema.Load(a_dir / "FillHerUp_Menu.toml"), "menu layout loads", schema.Error());
		Check(!schema.Pages().empty(), "menu layout has pages");

		for (const auto& spec : schema.Settings()) {
			const auto* entry = defaults.Find(spec.key);
			Check(entry != nullptr, "layout key exists in the defaults", spec.key);
			if (!entry) {
				continue;
			}
			Check(!spec.label.empty(), "layout key has a label", spec.key);
			const auto kind = KindOf(entry->value);
			switch (spec.control) {
			case Control::Flag:
			case Control::Int:
			case Control::Percent:
			case Control::Key:
				Check(kind == Kind::Int, "int control over an int default", spec.key);
				break;
			case Control::Float:
				Check(kind == Kind::Float, "float control over a float default", spec.key);
				break;
			case Control::Text:
				Check(kind == Kind::String, "text control over a string default", spec.key);
				break;
			default:
				Check(false, "layout key names a control", spec.key);
				break;
			}
			if (spec.min && spec.max) {
				Check(*spec.min < *spec.max, "min below max", spec.key);
				double value = 0.0;
				if (const auto* i = std::get_if<std::int64_t>(&entry->value)) {
					value = static_cast<double>(*i);
				} else if (const auto* f = std::get_if<double>(&entry->value)) {
					value = *f;
				}
				Check(value >= *spec.min && value <= *spec.max, "default inside its range", spec.key);
			}
		}

		// every default outside the tables that are filled at runtime is laid out
		const std::unordered_set<std::string> open{ "races", "creatures", "event_chances" };
		for (const auto& entry : defaults.Entries()) {
			if (!open.contains(entry.section)) {
				Check(schema.Find(entry.key) != nullptr, "default has a menu row", entry.key);
			}
		}
		for (const auto& page : schema.Pages()) {
			if (!page.parent.empty()) {
				Check(schema.FindPage(page.parent) != nullptr, "parent page exists", page.section);
			}
		}
	}

	// the user's file as the plugin creates it, edited the way the menu does
	void Edits(const fs::path& a_dir, const fs::path& a_work)
	{
		const std::string shipped = ReadAll(a_dir / "FillHerUp.defaults.toml");
		for (const char* name : { "FillHerUp.defaults.toml", "FillHerUp_Menu.toml" }) {
			WriteAll(a_work / name, ReadAll(a_dir / name));
		}
		WriteAll(a_work / "FillHerUp.toml", shipped);

		Model model;
		Check(model.Load(a_work), "model loads", model.Error());
		Check(model.HasDefaults(), "model has defaults");
		Check(model.SchemaError().empty(), "model has the layout", model.SchemaError());

		auto* row = model.Find("inflation.max_inflation");
		Check(row != nullptr, "max_inflation has a row");
		if (!row) {
			return;
		}
		Check(row->control == Control::Float && row->known, "max_inflation is a described float");
		row->edit = 12.5;
		const auto index = static_cast<std::size_t>(row - model.Rows().data());
		Check(model.Commit({ index }), "commit writes");

		ConfigDoc after;
		Check(after.Load(a_work / "FillHerUp.toml"), "edited file loads", after.Error());
		const auto* edited = after.Find("inflation.max_inflation");
		Check(edited && SameValue(edited->value, Scalar{ 12.5 }), "the value is on disk");

		// nothing else moved, comments included
		ConfigDoc before;
		before.LoadText(shipped);
		Check(before.Entries().size() == after.Entries().size(), "same number of keys");
		for (const auto& entry : before.Entries()) {
			if (entry.key == "inflation.max_inflation") {
				continue;
			}
			const auto* now = after.Find(entry.key);
			Check(now && Identical(now->value, entry.value), "untouched key unchanged", entry.key);
		}
		Check(after.Text().find("# master switch") != std::string::npos, "comments survive");
		Check(after.Text().size() >= shipped.size() - 4 && after.Text().size() <= shipped.size() + 4, "only the value's characters changed");

		// a key that only exists at runtime: a new creature, a new event
		ConfigDoc            doc;
		std::vector<Outcome> outcomes;
		Check(doc.Rewrite(a_work / "FillHerUp.toml", { Edit{ "creatures.Tentacles", Scalar{ 0.9 }, true }, Edit{ "event_chances.Plugged", Scalar{ std::int64_t{ 25 } }, true } }, outcomes),
			"runtime keys are added", doc.Error());
		Check(outcomes.size() == 2 && outcomes[0] == Outcome::Written && outcomes[1] == Outcome::Written, "both written");
		Check(doc.Find("creatures.Tentacles") != nullptr && doc.Find("event_chances.Plugged") != nullptr, "both readable");
		Check(doc.Find("creatures.Wolves") != nullptr, "the table kept its other keys");

		// an event chance is drawn as a percent slider without being laid out
		Model again;
		again.Load(a_work);
		const auto* chance = again.Find("event_chances.Plugged");
		Check(chance && chance->control == Control::Percent, "runtime event chance is a percent row");
		bool parented = false;
		for (const auto& page : again.Pages()) {
			if (page.section == "event_chances") {
				parented = page.parent == "events" && !page.groups.empty();
			}
		}
		Check(parented, "event chances sit on the Events page");
	}
}

int main(int argc, char** argv)
{
	if (argc < 2) {
		std::cout << "usage: core-tests <folder with FillHerUp.defaults.toml and FillHerUp_Menu.toml>\n";
		return 2;
	}
	const fs::path dir{ argv[1] };
	std::error_code ec;
	const fs::path  work = fs::temp_directory_path(ec) / "fhu-core-tests";
	fs::remove_all(work, ec);
	fs::create_directories(work, ec);

	ShippedFiles(dir);
	Edits(dir, work);
	EngineTests([](bool a_ok, std::string_view a_what, std::string_view a_detail) { Check(a_ok, a_what, a_detail); });

	fs::remove_all(work, ec);
	std::cout << g_checks << " checks, " << g_failures << " failed\n";
	return g_failures == 0 ? 0 : 1;
}
