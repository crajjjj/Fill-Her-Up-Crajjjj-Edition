#include "Settings.h"

#include "core/MlKeys.h"

#include <cmath>

namespace Settings
{
	namespace
	{
		std::mutex                                   g_lock;
		std::filesystem::path                        g_userFile;
		Core::ConfigDoc                              g_user;
		Core::ConfigDoc                              g_defaults;
		std::unordered_map<std::string, std::size_t> g_userIndex;  // lower-case key -> g_user.Entries()
		std::unordered_map<std::string, std::size_t> g_defaultIndex;
		std::atomic<std::uint64_t>                   g_generation{ 1 };
		bool                                         g_loggedBroken = false;

		std::string Lower(std::string_view a_text)
		{
			std::string out{ a_text };
			std::transform(out.begin(), out.end(), out.begin(), [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
			return out;
		}

		void Index(const Core::ConfigDoc& a_doc, std::unordered_map<std::string, std::size_t>& a_index)
		{
			a_index.clear();
			if (!a_doc.Ok()) {
				return;
			}
			for (std::size_t i = 0; i < a_doc.Entries().size(); ++i) {
				a_index.emplace(Lower(a_doc.Entries()[i].key), i);
			}
		}

		const Core::Entry* Find(const Core::ConfigDoc& a_doc, const std::unordered_map<std::string, std::size_t>& a_index, const std::string& a_lower)
		{
			const auto it = a_index.find(a_lower);
			return it != a_index.end() && it->second < a_doc.Entries().size() ? &a_doc.Entries()[it->second] : nullptr;
		}

		// A file of 3.1.0 or older has its amounts in steps of belly, under keys nothing
		// reads any more: they get their millilitre keys (core/MlKeys.h). The old lines
		// stay, so going back to an older version finds them.
		void CarryOver()
		{
			const auto edits = Core::MlCarryOver(g_user);
			if (edits.empty()) {
				return;
			}
			Core::ConfigDoc            fresh;
			std::vector<Core::Outcome> outcomes;
			if (!fresh.Rewrite(g_userFile, edits, outcomes, Core::MlCarryNote())) {
				logger::warn("FillHerUp.toml holds amounts as 3.1.0 wrote them and they could not be carried over to millilitres{}: those settings run at their defaults",
					fresh.Error().empty() ? "" : " (" + fresh.Error() + ")");
				return;
			}
			g_user = std::move(fresh);
			logger::info("FillHerUp.toml: {} amounts of an older version were carried over to millilitres (1.0 is 30 ml). Their old lines stay in the file and are not read any more",
				std::count(outcomes.begin(), outcomes.end(), Core::Outcome::Written));
		}

		bool LoadUser()
		{
			const std::string before = g_user.Ok() ? g_user.Text() : std::string{};
			const bool        wasOk = g_user.Ok();
			g_user.Load(g_userFile);
			CarryOver();
			Index(g_user, g_userIndex);
			if (!g_user.Ok()) {
				if (!g_loggedBroken) {
					g_loggedBroken = true;
					logger::warn("FillHerUp.toml cannot be used ({}): running on the shipped defaults until it is fixed", g_user.Error());
				}
			} else {
				g_loggedBroken = false;
			}
			const bool changed = wasOk != g_user.Ok() || (g_user.Ok() && g_user.Text() != before);
			if (changed) {
				++g_generation;
			}
			return changed;
		}

		bool ValidKey(std::string_view a_key)
		{
			const auto dot = a_key.find('.');
			if (dot == std::string_view::npos || dot == 0 || dot + 1 >= a_key.size() || a_key.find('.', dot + 1) != std::string_view::npos) {
				return false;
			}
			return std::all_of(a_key.begin(), a_key.end(), [](unsigned char c) { return std::isalnum(c) || c == '_' || c == '.'; });
		}

		// the value as the key's type wants it: the kind of the shipped default,
		// else of what the user's file holds, else as given
		Core::Scalar Coerce(const Core::Scalar& a_value, const Core::Entry* a_like)
		{
			if (!a_like) {
				return a_value;
			}
			const auto want = Core::KindOf(a_like->value);
			const auto have = Core::KindOf(a_value);
			if (want == have) {
				return a_value;
			}
			if (want == Core::Kind::Float && have == Core::Kind::Int) {
				return static_cast<double>(std::get<std::int64_t>(a_value));
			}
			if (want == Core::Kind::Int && have == Core::Kind::Float) {
				const double f = std::get<double>(a_value);
				return std::isfinite(f) ? static_cast<std::int64_t>(std::llround(std::clamp(f, -2.0e9, 2.0e9))) : std::int64_t{ 0 };
			}
			if (want == Core::Kind::Int && have == Core::Kind::Bool) {
				return std::int64_t{ std::get<bool>(a_value) ? 1 : 0 };
			}
			return a_value;
		}

		bool Write(std::string_view a_key, const Core::Scalar& a_value, bool a_ifMissing)
		{
			if (!ValidKey(a_key)) {
				logger::warn("\"{}\" is not a settings key (section.name, letters digits and _ only): not written", a_key);
				return false;
			}
			std::scoped_lock lock{ g_lock };
			if (g_userFile.empty() || !g_user.Ok()) {
				return false;
			}
			const std::string  lower = Lower(a_key);
			const Core::Entry* user = Find(g_user, g_userIndex, lower);
			const Core::Entry* shipped = Find(g_defaults, g_defaultIndex, lower);
			if (a_ifMissing && (user || shipped)) {
				return true;
			}
			// spelled as the file spells it: the defaults for a key they know
			const std::string  key = user ? user->key : shipped ? shipped->key : std::string{ a_key };
			const Core::Scalar value = Coerce(a_value, shipped ? shipped : user);
			if (user && Core::Identical(user->value, value)) {
				return true;
			}

			Core::ConfigDoc            fresh;
			std::vector<Core::Outcome> outcomes;
			if (!fresh.Rewrite(g_userFile, { Core::Edit{ key, value, a_ifMissing } }, outcomes) || outcomes.empty() || outcomes[0] == Core::Outcome::Refused) {
				logger::warn("{} could not be written to FillHerUp.toml{}", key, fresh.Error().empty() ? "" : ": " + fresh.Error());
				if (fresh.Ok()) {
					// the file was read: keep what it holds now
					g_user = std::move(fresh);
					Index(g_user, g_userIndex);
				}
				return false;
			}
			g_user = std::move(fresh);
			Index(g_user, g_userIndex);
			++g_generation;
			return true;
		}
	}

	void Init(const std::filesystem::path& a_dir)
	{
		std::scoped_lock lock{ g_lock };
		g_userFile = a_dir / "FillHerUp.toml";
		const auto defaults = a_dir / "FillHerUp.defaults.toml";
		g_defaults.Load(defaults);
		Index(g_defaults, g_defaultIndex);
		if (!g_defaults.Ok()) {
			logger::warn("FillHerUp.defaults.toml cannot be used ({}): the scripts fall back to their own defaults", g_defaults.Error());
		}

		std::error_code ec;
		if (!std::filesystem::exists(g_userFile, ec)) {
			std::filesystem::create_directories(a_dir, ec);
			std::string text = "# Fill Her Up - your settings. Change them in game (SKSE Menu Framework > Fill Her Up)\n"
							   "# or here. A setting you delete runs at its default from FillHerUp.defaults.toml.\n";
			if (g_defaults.Ok()) {
				// the shipped file minus its own "do not edit" header
				const auto& all = g_defaults.Text();
				const auto  at = all.find("\n[");
				text += "#\n# Switches are 0 (off) or 1 (on).\n";
				text += at != std::string::npos ? all.substr(at) : "\n" + all;
			}
			std::ofstream out{ g_userFile, std::ios::binary | std::ios::trunc };
			out << text;
			out.close();
			if (out.fail()) {
				logger::warn("FillHerUp.toml could not be created in {}: settings cannot be saved", a_dir.string());
			} else {
				logger::info("FillHerUp.toml created from the shipped defaults");
			}
		}
		LoadUser();
		logger::info("Settings: {} in FillHerUp.toml, {} shipped defaults", g_user.Ok() ? g_user.Entries().size() : 0,
			g_defaults.Ok() ? g_defaults.Entries().size() : 0);
	}

	bool Ok()
	{
		std::scoped_lock lock{ g_lock };
		return g_user.Ok();
	}

	std::string Error()
	{
		std::scoped_lock lock{ g_lock };
		return g_user.Error();
	}

	bool Reload()
	{
		std::scoped_lock lock{ g_lock };
		return !g_userFile.empty() && LoadUser();
	}

	std::uint64_t Generation()
	{
		return g_generation.load();
	}

	std::optional<Core::Scalar> Get(std::string_view a_key)
	{
		const std::string lower = Lower(a_key);
		std::scoped_lock  lock{ g_lock };
		if (const auto* entry = Find(g_user, g_userIndex, lower)) {
			return entry->value;
		}
		if (const auto* entry = Find(g_defaults, g_defaultIndex, lower)) {
			return entry->value;
		}
		return std::nullopt;
	}

	std::int64_t GetInt(std::string_view a_key, std::int64_t a_fallback)
	{
		const auto value = Get(a_key);
		if (!value) {
			return a_fallback;
		}
		if (const auto* i = std::get_if<std::int64_t>(&*value)) {
			return *i;
		}
		if (const auto* f = std::get_if<double>(&*value)) {
			return std::isfinite(*f) ? static_cast<std::int64_t>(std::llround(std::clamp(*f, -2.0e9, 2.0e9))) : a_fallback;
		}
		if (const auto* b = std::get_if<bool>(&*value)) {
			return *b ? 1 : 0;
		}
		return a_fallback;
	}

	double GetFloat(std::string_view a_key, double a_fallback)
	{
		const auto value = Get(a_key);
		if (!value) {
			return a_fallback;
		}
		if (const auto* f = std::get_if<double>(&*value)) {
			return std::isfinite(*f) ? *f : a_fallback;
		}
		if (const auto* i = std::get_if<std::int64_t>(&*value)) {
			return static_cast<double>(*i);
		}
		return a_fallback;
	}

	std::string GetString(std::string_view a_key, std::string a_fallback)
	{
		const auto value = Get(a_key);
		if (!value) {
			return a_fallback;
		}
		if (const auto* s = std::get_if<std::string>(&*value)) {
			return *s;
		}
		return a_fallback;
	}

	bool InUserFile(std::string_view a_key)
	{
		const std::string lower = Lower(a_key);
		std::scoped_lock  lock{ g_lock };
		return Find(g_user, g_userIndex, lower) != nullptr;
	}

	bool Set(std::string_view a_key, const Core::Scalar& a_value)
	{
		return Write(a_key, a_value, false);
	}

	bool AddIfMissing(std::string_view a_key, const Core::Scalar& a_value)
	{
		return Write(a_key, a_value, true);
	}

	std::vector<std::pair<std::string, Core::Scalar>> Section(std::string_view a_section)
	{
		const std::string                                 section = Lower(a_section);
		std::vector<std::pair<std::string, Core::Scalar>> out;
		std::unordered_map<std::string, bool>             seen;
		std::scoped_lock                                  lock{ g_lock };
		for (const auto* doc : { &g_user, &g_defaults }) {
			if (!doc->Ok()) {
				continue;
			}
			for (const auto& entry : doc->Entries()) {
				if (Lower(entry.section) == section && seen.emplace(Lower(entry.name), true).second) {
					out.emplace_back(entry.name, entry.value);
				}
			}
		}
		return out;
	}

	bool Pristine()
	{
		std::scoped_lock lock{ g_lock };
		if (!g_user.Ok()) {
			return false;
		}
		for (const auto& entry : g_user.Entries()) {
			const auto* shipped = Find(g_defaults, g_defaultIndex, Lower(entry.key));
			// a line added while playing (an event seen for the first time, a
			// creature met for the first time) is not a setting somebody changed
			if (shipped && !Core::SameValue(entry.value, shipped->value)) {
				return false;
			}
		}
		return true;
	}

	std::string KeyPart(std::string_view a_text)
	{
		std::string out;
		out.reserve(a_text.size());
		for (const unsigned char c : a_text) {
			if (std::isalnum(c) || c == '_') {
				out.push_back(static_cast<char>(c));
			}
		}
		return out;
	}
}
