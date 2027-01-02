// Build-time tests of the pure core, run against the SHIPPED files:
//   core-tests <SKSE\Plugins\FillHerUp>
// The plugin rewrites the user's settings in place, so the property that matters
// is "an edit changes exactly what was asked and nothing else", and the shipped
// defaults and menu layout have to agree with each other. No test framework:
// Check counts failures and main returns non-zero when there are any.

#include "core/ConfigDoc.h"
#include "core/Engine.h"
#include "core/MlKeys.h"
#include "core/Model.h"
#include "core/Schema.h"
#include "core/Spurts.h"
#include "core/Strip.h"
#include "old_settings.h"

#include <cmath>
#include <cstring>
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
		const std::unordered_set<std::string> open{ "races_ml", "creatures_ml", "event_chances" };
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

		auto* row = model.Find("inflation.capacity_ml");
		Check(row != nullptr, "capacity_ml has a row");
		if (!row) {
			return;
		}
		Check(row->control == Control::Float && row->known, "capacity_ml is a described float");
		row->edit = 12.5;
		const auto index = static_cast<std::size_t>(row - model.Rows().data());
		Check(model.Commit({ index }), "commit writes");

		ConfigDoc after;
		Check(after.Load(a_work / "FillHerUp.toml"), "edited file loads", after.Error());
		const auto* edited = after.Find("inflation.capacity_ml");
		Check(edited && SameValue(edited->value, Scalar{ 12.5 }), "the value is on disk");

		// nothing else moved, comments included
		ConfigDoc before;
		before.LoadText(shipped);
		Check(before.Entries().size() == after.Entries().size(), "same number of keys");
		for (const auto& entry : before.Entries()) {
			if (entry.key == "inflation.capacity_ml") {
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
		Check(doc.Rewrite(a_work / "FillHerUp.toml", { Edit{ "creatures_ml.Tentacles", Scalar{ 27.0 }, true }, Edit{ "event_chances.Plugged", Scalar{ std::int64_t{ 25 } }, true } }, outcomes),
			"runtime keys are added", doc.Error());
		Check(outcomes.size() == 2 && outcomes[0] == Outcome::Written && outcomes[1] == Outcome::Written, "both written");
		Check(doc.Find("creatures_ml.Tentacles") != nullptr && doc.Find("event_chances.Plugged") != nullptr, "both readable");
		Check(doc.Find("creatures_ml.Wolves") != nullptr, "the table kept its other keys");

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

	// a table of an older version, still in the user's file, gets no page in the menu
	void Retired(const fs::path& a_dir, const fs::path& a_work)
	{
		const fs::path dir = a_work / "retired";
		fs::create_directories(dir);
		for (const char* name : { "FillHerUp.defaults.toml", "FillHerUp_Menu.toml" }) {
			WriteAll(dir / name, ReadAll(a_dir / name));
		}
		WriteAll(dir / "FillHerUp.toml", ReadAll(a_dir / "FillHerUp.defaults.toml") + "\n[strip_slots]\nslot32 = 1\n\n[mine]\nown = 1\nname = \"a\"\n");
		Model model;
		Check(model.Load(dir), "a file with an old table loads", model.Error());
		Check(model.Find("strip_slots.slot32") == nullptr, "a retired key has no row");
		Check(model.Find("mine.own") != nullptr, "a key the user added still has one");
		const auto* name = model.Find("mine.name");
		Check(name && name->control == Control::Text, "and one with text in it is a text field");
		bool page = false;
		for (const auto& p : model.Pages()) {
			page = page || p.section == "strip_slots";
		}
		Check(!page, "a retired section has no page");

		// the file of a 3.0 beta: undressing and puddles were general.*, off unless switched on
		const fs::path beta = a_work / "beta";
		fs::create_directories(beta);
		for (const char* name : { "FillHerUp.defaults.toml", "FillHerUp_Menu.toml" }) {
			WriteAll(beta / name, ReadAll(a_dir / name));
		}
		WriteAll(beta / "FillHerUp.toml", "[general]\nenabled = 1\nstrip = 0\npuddles = 0\n\n[deflation]\nanimate = 1\n");
		Model old;
		Check(old.Load(beta), "the settings of a beta load", old.Error());
		Check(!old.Find("general.strip") && !old.Find("general.puddles") && old.Find("general.enabled"), "keys that moved have no row at the old place");
		for (const char* key : { "deflation.strip", "deflation.puddles" }) {
			const auto* moved = old.Find(key);
			Check(moved && moved->known && !moved->inFile && moved->control == Control::Flag && moved->section == "deflation" && std::get<std::int64_t>(moved->saved) == 1,
				"and are on, on the page Expelling", key);
		}
	}

	// A settings file of 3.1.0, where every amount was a number of belly steps: the
	// millilitre keys are added from what the old ones say, once.
	void MlCarry(const fs::path& a_dir, const fs::path& a_work)
	{
		Check(kLegacyMlPerStep == static_cast<double>(kLegacyMl), "a step in an old file and in an old save is the same amount");
		Check(MlKeyFor("inflation.max_inflation") == "inflation.capacity_ml" && MlKeyFor("Inflation.Max_Oral") == "inflation.stomach_ml" &&
				  MlKeyFor("deflation.removal_anal") == "deflation.anal_ml_per_hour",
			"an old amount has a key in millilitres");
		Check(MlKeyFor("races.NordRace") == "races_ml.NordRace" && MlKeyFor("Creatures.Wolves") == "creatures_ml.Wolves", "and so has every race, under its own spelling");
		Check(MlKeyFor("inflation.cum_mult").empty() && MlKeyFor("inflation.capacity_ml").empty() && MlKeyFor("races_ml.NordRace").empty() && MlKeyFor("races").empty() &&
				  MlKeyFor("deflation.removal_chance").empty(),
			"nothing else is carried over");

		const fs::path dir = a_work / "carry";
		fs::create_directories(dir);
		const fs::path file = dir / "FillHerUp.toml";
		WriteAll(file, kSettings310);
		ConfigDoc old;
		old.LoadText(std::string{ kSettings310 });
		ConfigDoc user;
		Check(user.Load(file), "the file of 3.1.0 loads", user.Error());
		const auto           edits = MlCarryOver(user);
		std::vector<Outcome> outcomes;
		Check(!edits.empty() && user.Rewrite(file, edits, outcomes, MlCarryNote()), "its amounts are carried over", user.Error());
		bool written = outcomes.size() == edits.size();
		for (const auto outcome : outcomes) {
			written = written && outcome == Outcome::Written;
		}
		Check(written, "every one of them is written");

		// what 3.1.0 shipped, carried over, is what this version ships
		ConfigDoc defaults;
		defaults.Load(a_dir / "FillHerUp.defaults.toml");
		std::size_t carried = 0;
		for (const auto& entry : old.Entries()) {
			const auto* kept = user.Find(entry.key);
			Check(kept && Identical(kept->value, entry.value), "an old line stays as it was", entry.key);
			const std::string to = MlKeyFor(entry.key);
			if (to.empty()) {
				continue;
			}
			++carried;
			const auto* now = user.Find(to);
			const auto* shipped = defaults.Find(to);
			Check(now && shipped && SameValue(now->value, shipped->value), "a default of 3.1.0 carried over is the default of today", to);
		}
		Check(carried == edits.size() && carried > 60, "every amount of the old file was carried", std::to_string(carried));
		for (const auto& entry : defaults.Entries()) {
			if (entry.section == "races_ml" || entry.section == "creatures_ml") {
				Check(user.Find(entry.key) != nullptr, "every race of today is in the carried file", entry.key);
			}
		}
		Check(user.Text().find("# master switch") != std::string::npos, "comments survive");
		Check(user.Text().starts_with("# Since 3.2.0 an amount of cum is a number of millilitres") && user.Text().find("or older.\n\n") != std::string::npos,
			"and the file says at its top what happened");

		ConfigDoc again;
		Check(again.Load(file) && MlCarryOver(again).empty(), "a second start has nothing left to carry");

		// in the menu the millilitre settings have their rows, and the old lines none
		for (const char* name : { "FillHerUp.defaults.toml", "FillHerUp_Menu.toml" }) {
			WriteAll(dir / name, ReadAll(a_dir / name));
		}
		Model model;
		Check(model.Load(dir), "the carried file loads in the menu", model.Error());
		for (const char* key : { "inflation.belly_ml", "inflation.capacity_ml", "inflation.stomach_ml", "deflation.oral_ml_per_hour", "deflation.push_ml_per_second" }) {
			const auto* row = model.Find(key);
			Check(row && row->known && row->control == Control::Float, "a millilitre setting has its row", key);
		}
		for (const char* key : { "inflation.max_inflation", "inflation.max_oral", "inflation.unlisted_race", "deflation.removal_oral", "races.NordRace", "creatures.Wolves" }) {
			Check(model.Find(key) == nullptr, "a line of before has none", key);
		}
		bool oldPage = false;
		for (const auto& page : model.Pages()) {
			oldPage = oldPage || page.section == "races" || page.section == "creatures";
		}
		Check(!oldPage, "and the old tables have no page");
		Check(again.Rewrite(file, { Edit{ "inflation.capacity_ml", Scalar{ 1.0 }, true } }, outcomes, MlCarryNote()) && again.Text() == user.Text(),
			"and a rewrite that writes nothing adds no note");

		// a file with Windows line ends and a byte order mark keeps both
		const fs::path win = dir / "win.toml";
		WriteAll(win, "\xEF\xBB\xBF# mine\r\n[inflation]\r\nmax_oral = 2.0\r\n");
		ConfigDoc marked;
		Check(marked.Load(win) && marked.Rewrite(win, MlCarryOver(marked), outcomes, MlCarryNote()), "a file with a byte order mark is carried over", marked.Error());
		const std::string raw = ReadAll(win);
		Check(raw.starts_with("\xEF\xBB\xBF# Since 3.2.0") && raw.find("stomach_ml = 60.0\r\n") != std::string::npos && raw.find("older.\r\n\r\n# mine\r\n[inflation]") != std::string::npos,
			"the note under the mark, every line ending as the file has them");
		bool bare = false;
		for (std::size_t i = 0; i < raw.size(); ++i) {
			bare = bare || (raw[i] == '\n' && (i == 0 || raw[i - 1] != '\r'));
		}
		Check(!bare, "no line of it ends another way");

		// what she set is what is carried; a millilitre key she has already is hers
		const fs::path own = dir / "own.toml";
		WriteAll(own, "[inflation]\nmax_inflation = 10.0\ncapacity_ml = 77.0\nmax_oral = 2\n\n[deflation]\nremoval_vaginal = 0.2\n\n[races]\nMyRace = 0.25\nOdd = \"x\"\nLess = -1.0\n");
		ConfigDoc mine;
		Check(mine.Load(own), "a file of her own loads", mine.Error());
		Check(mine.Rewrite(own, MlCarryOver(mine), outcomes), "and is carried over", mine.Error());
		const auto value = [&](std::string_view a_key) {
			const auto* entry = mine.Find(a_key);
			const auto* number = entry ? std::get_if<double>(&entry->value) : nullptr;
			return number ? *number : -1.0;
		};
		Check(value("inflation.capacity_ml") == 77.0 && value("inflation.stomach_ml") == 60.0 && value("deflation.vaginal_ml_per_hour") == 6.0 && value("races_ml.MyRace") == 7.5,
			"30 millilitres for every step, and her own millilitres left alone");
		Check(!mine.Find("races_ml.Odd") && !mine.Find("races_ml.Less") && !mine.Find("inflation.belly_ml"), "what is no amount is not carried, and nothing is made up");
	}

	// ---- undressing (core/Strip.h) --------------------------------------------------

	// One vertex in the engine's layout for a skinned shape without colours:
	// position (16 bytes), uv (4), normal (4), tangent (4), then 4 half weights
	// and 4 byte bone indices at offset 28. 40 bytes.
	constexpr std::uint32_t kStripStride = 40;
	constexpr std::int32_t  kStripSkinAt = 28;

	std::uint16_t Half(float a_value)
	{
		// the few values the tests use
		if (a_value == 0.0f) {
			return 0x0000;
		}
		if (a_value == 1.0f) {
			return 0x3C00;
		}
		if (a_value == 0.5f) {
			return 0x3800;
		}
		if (a_value == 0.25f) {
			return 0x3400;
		}
		return 0x2A66;  // 0.05 (0.049988)
	}

	void PutVertex(std::vector<std::uint8_t>& a_buffer, Strip::Vec3 a_at, std::uint8_t a_bone, float a_weight,
		std::uint8_t a_bone2 = 0, float a_weight2 = 0.0f)
	{
		const auto at = a_buffer.size();
		a_buffer.resize(at + kStripStride, 0);
		std::memcpy(a_buffer.data() + at, &a_at, sizeof(a_at));
		const std::uint16_t halves[4] = { Half(a_weight), Half(a_weight2), 0, 0 };
		const std::uint8_t  bones[4] = { a_bone, a_bone2, 0, 0 };
		std::memcpy(a_buffer.data() + at + kStripSkinAt, halves, sizeof(halves));
		std::memcpy(a_buffer.data() + at + kStripSkinAt + sizeof(halves), bones, sizeof(bones));
	}

	Strip::ShapeView StripShape(const std::vector<std::uint8_t>& a_buffer, const std::vector<std::uint8_t>& a_boneZones)
	{
		Strip::ShapeView shape;
		shape.vertices = a_buffer.data();
		shape.count = static_cast<std::uint32_t>(a_buffer.size() / kStripStride);
		shape.stride = kStripStride;
		shape.skinOffset = kStripSkinAt;
		shape.boneZones = a_boneZones;
		return shape;
	}

	void TestStrip()
	{
		using namespace Strip;

		// bone names, as the bodies spell them
		Check(BoneZones("NPC L Pussy02") == kVagina, "a labia bone is the vagina zone");
		Check(BoneZones("VaginaB1") == kVagina && BoneZones("Clitoral1") == kVagina && BoneZones("Vagina_L 1") == kVagina,
			"the vagina bones of every body");
		Check(BoneZones("NPC LB Anus2") == kAnus && BoneZones("Anus_Top_L 1") == kAnus, "anus bones");
		Check(BoneZones("NPC GenitalsBase [GenBase]") == kPenis, "the genital base is the penis zone, not the shaft");
		Check(BoneZones("NPC Genitals02 [Gen02]") == kPenis, "the second genital bone still lies at the body");
		Check(BoneZones("NPC Genitals03 [Gen03]") == (kPenis | kShaftBone), "from the third bone on it is the shaft");
		Check(BoneZones("npc genitals05 [gen05]") == (kPenis | kShaftBone), "names compare without case");
		Check(BoneZones("L Breast02") == kBreasts && BoneZones("NPC R Breast") == kBreasts, "breast bones");
		Check(BoneZones("CME BreastMagic L") == 0, "the spell-casting node on the chest is not a breast bone");
		Check(BoneZones("tong1 3") == kTongueBone, "a tongue chain bone marks a tongue");
		Check(BoneZones("NPC Head [Head]") == 0, "the head bone is no zone: the mouth has no bones");
		Check(BoneZones("NPC Pelvis [Pelv]") == 0 && BoneZones("NPC L Thigh [LThg]") == 0, "the pelvis and a thigh are no zone");

		Check(HalfToFloat(0x3C00) == 1.0f && HalfToFloat(0x3800) == 0.5f && HalfToFloat(0x0000) == 0.0f, "half floats decode");
		Check(std::abs(HalfToFloat(0x2A66) - 0.05f) < 0.001f, "a small half float decodes");
		Check(HalfToFloat(0x0001) > 0.0f && HalfToFloat(0x0001) < 1e-6f, "a subnormal half float decodes");

		// bones: 0 pelvis, 1 labia, 2 anus, 3 shaft, 4 breast
		const std::vector<std::uint8_t> zones{ 0, kVagina, kAnus, static_cast<std::uint8_t>(kPenis | kShaftBone), kBreasts };
		const Vec3                      away{ 0.0f, 0.0f, 60.0f };

		// weights: enough vertices on a zone's bone cover it, however far from the probe
		{
			std::vector<std::uint8_t> buffer;
			for (int i = 0; i < 4; ++i) {
				PutVertex(buffer, away, 1, 0.5f, 0, 0.5f);
			}
			PutVertex(buffer, away, 2, 1.0f);  // one stray anus vertex
			Counts counts;
			Count(StripShape(buffer, zones), 3.0f, counts);
			Check(counts.weighted[0] == 4 && counts.weighted[1] == 1, "vertices are counted per zone by their bones");
			Check(Covered(counts) == kVagina, "four weighted vertices cover a zone, one does not");
			Check(!IsShaft(counts), "no shaft weights, no schlong");
		}
		// a weight under the threshold is the faint edge of a copied weight
		{
			std::vector<std::uint8_t> buffer;
			for (int i = 0; i < 8; ++i) {
				PutVertex(buffer, away, 0, 1.0f, 1, 0.05f);
			}
			Counts counts;
			Count(StripShape(buffer, zones), 3.0f, counts);
			Check(Covered(counts) == 0, "a weight under the threshold does not count");
		}
		// the second weight of a vertex counts like the first
		{
			std::vector<std::uint8_t> buffer;
			for (int i = 0; i < 4; ++i) {
				PutVertex(buffer, away, 0, 0.5f, 4, 0.5f);
			}
			Counts counts;
			Count(StripShape(buffer, zones), 3.0f, counts);
			Check(Covered(counts) == kBreasts, "any of a vertex's weights can place it in a zone");
		}
		// shaft weights mark a schlong
		{
			std::vector<std::uint8_t> buffer;
			for (int i = 0; i < 6; ++i) {
				PutVertex(buffer, away, 3, 1.0f);
			}
			Counts counts;
			Count(StripShape(buffer, zones), 3.0f, counts);
			Check(IsShaft(counts), "a shape weighted to the shaft bones is a schlong or a strap-on");
		}
		// a bone index past the list is ignored, not read
		{
			std::vector<std::uint8_t> buffer;
			for (int i = 0; i < 4; ++i) {
				PutVertex(buffer, away, 200, 1.0f);
			}
			Counts counts;
			Count(StripShape(buffer, zones), 3.0f, counts);
			Check(Covered(counts) == 0, "a bone index outside the skin's list counts for nothing");
		}

		// reach: a pelvis-only mesh is placed by where it lies on the pelvis
		{
			const std::vector<std::uint8_t> pelvisOnly{ 0 };
			Xform                           bind;  // skin space is 10 units above pelvis space
			bind.t = { 0.0f, 0.0f, -10.0f };

			std::vector<std::uint8_t> buffer;
			for (int i = 0; i < 4; ++i) {
				// the vaginal probe is (0.07, -1.37, -3.34) on the pelvis: 1 unit in front of it
				PutVertex(buffer, { 0.07f, -0.37f, 6.66f }, 0, 1.0f);
			}
			auto shape = StripShape(buffer, pelvisOnly);
			shape.pelvis = &bind;

			Counts within;
			Count(shape, 3.0f, within);
			Check((Covered(within) & kVagina) != 0, "vertices within reach of the opening cover it");
			Check((Covered(within) & kBreasts) == 0, "a zone on another anchor is not judged from the pelvis");

			Counts tight;
			Count(shape, 0.5f, tight);
			Check(Covered(tight) == 0, "a shorter reach leaves the same vertices out");

			Counts weightsOnly;
			Count(shape, 0.0f, weightsOnly);
			Check(Covered(weightsOnly) == 0, "reach 0 is bone weights only");

			shape.pelvis = nullptr;
			Counts unanchored;
			Count(shape, 3.0f, unanchored);
			Check(Covered(unanchored) == 0, "a shape not skinned to the anchor bone cannot be placed");
		}
		// the bind's scale and rotation are applied (a mesh modelled in another space)
		{
			const std::vector<std::uint8_t> pelvisOnly{ 0 };
			Xform                           bind;  // quarter turn about z, half scale: (x, y, z) -> (-y, x, z) / 2
			bind.rot[0][0] = 0.0f;
			bind.rot[0][1] = -1.0f;
			bind.rot[1][0] = 1.0f;
			bind.rot[1][1] = 0.0f;
			bind.scale = 0.5f;
			std::vector<std::uint8_t> buffer;
			for (int i = 0; i < 4; ++i) {
				// lands on the anus probe (0, -4.95, -1.17)
				PutVertex(buffer, { -9.9f, 0.0f, -2.34f }, 0, 1.0f);
			}
			auto shape = StripShape(buffer, pelvisOnly);
			shape.pelvis = &bind;
			Counts counts;
			Count(shape, 0.5f, counts);
			Check(Covered(counts) == kAnus, "the bind transform places a vertex on the anchor bone");
		}
		// the chest reaches one and a half times as far
		{
			const std::vector<std::uint8_t> spineOnly{ 0 };
			const Xform                     bind;
			std::vector<std::uint8_t>       buffer;
			for (int i = 0; i < 4; ++i) {
				PutVertex(buffer, { 5.45f, 7.83f, 6.54f + 4.0f }, 0, 1.0f);  // 4 units above a breast probe
			}
			auto shape = StripShape(buffer, spineOnly);
			shape.spine2 = &bind;
			Counts counts;
			Count(shape, 3.0f, counts);
			Check(Covered(counts) == kBreasts, "the chest zone uses a wider reach");
		}
		// the mouth: placed on the head bone only; a tongue lying in it is a tongue
		{
			const std::vector<std::uint8_t> headAndTongue{ 0, kTongueBone };
			const Xform                     bind;
			std::vector<std::uint8_t>       mask;
			std::vector<std::uint8_t>       tongue;
			for (int i = 0; i < 4; ++i) {
				PutVertex(mask, { 0.0f, 10.3f, -3.9f }, 0, 1.0f);  // 1.5 units in front of the teeth
				PutVertex(tongue, { 0.0f, 9.0f, -4.2f }, 1, 1.0f);
			}
			auto shape = StripShape(mask, headAndTongue);
			shape.head = &bind;
			Counts counts;
			Count(shape, 3.0f, counts);
			Check(Covered(counts) == kMouth && !IsTongue(counts), "a mask in front of the mouth covers it");

			auto lolling = StripShape(tongue, headAndTongue);
			lolling.head = &bind;
			Counts tongueCounts;
			Count(lolling, 3.0f, tongueCounts);
			Check((Covered(tongueCounts) & kMouth) != 0 && IsTongue(tongueCounts), "a tongue lies in the mouth and is known as a tongue");

			std::vector<std::uint8_t> brow;
			for (int i = 0; i < 4; ++i) {
				PutVertex(brow, { 0.0f, 9.0f, 3.0f }, 0, 1.0f);  // a circlet on the forehead
			}
			auto circlet = StripShape(brow, headAndTongue);
			circlet.head = &bind;
			Counts browCounts;
			Count(circlet, 3.0f, browCounts);
			Check(Covered(browCounts) == 0, "what sits on the forehead does not cover the mouth");
		}
		// broken input is counted as nothing
		{
			Counts counts;
			Count(ShapeView{}, 3.0f, counts);
			std::vector<std::uint8_t> buffer(8, 0);
			ShapeView                 shortVertex;
			shortVertex.vertices = buffer.data();
			shortVertex.count = 1;
			shortVertex.stride = 8;
			Count(shortVertex, 3.0f, counts);
			Check(Covered(counts) == 0, "an empty or malformed shape covers nothing");
		}

		// what stays on by its keyword or its flag
		Check(IsStayOnKeyword("SexLabNoStrip") && IsStayOnKeyword("SexlabNoStrip") && IsStayOnKeyword("OStimNoStrip") &&
				  IsStayOnKeyword("SPH_NoStrip"),
			"NoStrip anywhere in a keyword keeps the item on, whoever defined it");
		Check(IsStayOnKeyword("zad_Lockable") && IsStayOnKeyword("zad_InventoryDevice") && IsStayOnKeyword("zad_QuestItem"),
			"Devious Devices stay on");
		Check(!IsStayOnKeyword("ArmorCuirass") && !IsStayOnKeyword("SexLabAlwaysStrip") && !IsStayOnKeyword("zad_DeviousBelt") &&
				  !IsStayOnKeyword(""),
			"any other keyword does not");
		const auto slot = [](int a_number) { return 1u << (a_number - 30); };
		Check(IsDecoration(false, slot(56)) && IsDecoration(false, slot(61)) && IsDecoration(false, slot(44)),
			"non-playable in a mod-added slot is a decoration (pubic hair, fluids)");
		Check(!IsDecoration(false, slot(32)) && !IsDecoration(false, slot(30) | slot(31)) && !IsDecoration(false, slot(43)),
			"non-playable in a clothing slot is what an NPC wears (Dremora mail)");
		Check(!IsDecoration(false, slot(32) | slot(52)), "one clothing slot is enough to be clothing");
		Check(!IsDecoration(true, slot(52)) && !IsDecoration(true, slot(32)), "a playable item is never a decoration");
		Check(IsPubicHair("BG3 Pubes A", slot(47)) && IsPubicHair("TNG Pubic Hair Bikini Line Long", slot(52)), "wearable pubic hair is known by its name");
		Check(IsPubicHair("!UBE\\armor\\bg3_pubes\\pubes_A_1.nif", slot(47)), "or by its mesh, whatever language the name is in");
		Check(!IsPubicHair("Pubic Hair Print Dress", slot(32) | slot(52)), "a garment in a clothing slot is no hair, whatever its name");
		Check(!IsPubicHair("Lace Panties", slot(52)) && !IsPubicHair("Public Servant's Sash", slot(49)) && !IsPubicHair("", slot(52)), "any other item is no hair");
	}
}

namespace
{
	void TestSpurts()
	{
		// one second at a time: the strongest flow, and how much came out
		Spurts spurts(50.0f, 7);
		float  tops[4]{};
		float  total = 0.0f, least = 1e9f, begin = 0.0f;
		for (int i = 0; i < 400; ++i) {
			const float flow = spurts.Step(0.01f, 0.0f);
			begin = i == 5 ? flow : begin;
			tops[i / 100] = std::max(tops[i / 100], flow);
			least = std::min(least, flow);
			total += flow * 0.01f;
		}
		Check(begin > 20.0f && tops[0] > 45.0f && tops[0] <= 50.0f, "a leak begins at once, with the spurt it was given");
		Check(tops[0] > tops[1] && tops[1] > tops[2] && tops[2] > tops[3] && tops[3] > 0.0f, "and every one after it is weaker");
		Check(least >= 0.0f && total < 50.0f * Spurts::kSpan * 4.0f, "no flow below nothing, and four seconds of it are a mouthful, not a jug");

		// what a pool gives comes out, whatever the frame rate
		for (const float step : { 0.02f, 0.033f, 0.1f }) {
			Spurts even(0.0f, 99);
			float  out = 0.0f, strongest = 0.0f;
			int    quiet = 0, steps = 0;
			for (float t = 0.0f; t < 300.0f; t += step, ++steps) {
				const float flow = even.Step(step, 5.0f);
				out += flow * step;
				strongest = std::max(strongest, flow);
				quiet += flow < 2.0f;
			}
			Check(std::abs(out / 1500.0f - 1.0f) < 0.12f, "in the long run the spurts hold what the pool lost", "ratio " + std::to_string(out / 1500.0f));
			Check(strongest > 15.0f && strongest < 80.0f && quiet * 4 > steps, "in spurts, with pauses between them");
		}

		Spurts none(0.0f, 0);
		float  any = 0.0f;
		for (int i = 0; i < 200; ++i) {
			any += none.Step(0.02f, i % 2 ? 0.0f : -5.0f);
		}
		Check(any == 0.0f, "nothing in, nothing out");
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
	Retired(dir, work);
	MlCarry(dir, work);
	TestStrip();
	TestSpurts();
	EngineTests([](bool a_ok, std::string_view a_what, std::string_view a_detail) { Check(a_ok, a_what, a_detail); });

	fs::remove_all(work, ec);
	std::cout << g_checks << " checks, " << g_failures << " failed\n";
	return g_failures == 0 ? 0 : 1;
}
