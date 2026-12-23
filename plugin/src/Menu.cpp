#include "Menu.h"

#include "Env.h"
#include "KeyCapture.h"
#include "Notify.h"
#include "RacesPage.h"
#include "Settings.h"
#include "Ui.h"
#include "core/Model.h"

#include <cmath>
#include <limits>

// Everything below RenderPage / OnEvent runs inside a callback SKSE Menu Framework
// invoked, on whichever thread it renders from. So it touches the model under
// g_lock, the files next to FillHerUp.toml, and ImGui through Ui.h - and nothing
// of the game: the scripts learn of a change through Notify, on the game thread.

namespace Menu
{
	namespace
	{
		using Clock = std::chrono::steady_clock;

		constexpr std::size_t kMaxPages = 16;
		constexpr std::size_t kNone = static_cast<std::size_t>(-1);
		constexpr auto        kReopenGap = 1s;  // no frame drawn for this long: the menu was closed
		constexpr std::size_t kRacesThunk = kMaxPages - 1;  // the Races page, which is not drawn from the model
		constexpr auto        kRetryFailed = 2s;  // a value the file refused is tried again this often
		constexpr std::size_t kTextCapacity = 4096;  // bytes a text field can hold, terminator included

		struct RowUi
		{
			std::vector<char> text;  // InputText edits in place; sized on first use, text rows only
			std::string       textFor;  // the value the buffer was last filled from
			bool              textInit = false;
			bool              wasActive = false;
			std::uint64_t     drawn = 0;  // the g_frame this row was last drawn in
			Clock::time_point failedAt{};  // when the file last refused this row's value
		};

		std::mutex               g_lock;
		Core::Model              g_model;
		std::vector<RowUi>       g_ui;  // parallel to g_model.Rows()
		std::vector<std::string> g_registered;  // the section each page thunk draws; "*" = every section
		Clock::time_point        g_lastFrame{};
		std::uint64_t            g_frame = 0;  // counts page draws (and menu closes)
		std::vector<std::size_t> g_commits;  // rows to write once this frame's ImGui calls are done
		std::string              g_writeError;
		std::size_t              g_confirmReset = kNone;  // the thunk whose "reset page" awaits a yes
		bool                     g_reloadAsked = false;
		bool                     g_loggedFault = false;

		const Ui::ImVec4 kWarn{ 1.0f, 0.5f, 0.4f, 1.0f };
		const Ui::ImVec4 kHint{ 0.7f, 0.7f, 0.7f, 1.0f };

		void SyncUi()
		{
			g_ui.assign(g_model.Rows().size(), RowUi{});
			g_commits.clear();
			g_confirmReset = kNone;
			KeyCapture::Reset();
		}

		// FillHerUp.toml changed: the natives answer from it, and the scripts read
		// every setting again
		void Changed()
		{
			Settings::Reload();
			Notify::SettingsChanged();
		}

		// The menu was closed and is open again: show what is on disk now. A hand
		// edit made in between also has to reach the scripts.
		void Reopened()
		{
			const bool changed = g_model.Refresh();
			SyncUi();
			g_writeError.clear();
			if (changed && g_model.Ok()) {
				logger::info("FillHerUp.toml changed on disk since the menu last read it");
				Changed();
			}
		}

		void Colored(const Ui::ImVec4& a_color, const std::string& a_text)
		{
			Ui::PushStyleColor(Ui::ImGuiCol_Text, a_color);
			Ui::TextUnformatted(a_text.c_str());
			Ui::PopStyleColor();
		}

		const char* NeedsText(Core::Needs a_needs)
		{
			switch (a_needs) {
			case Core::Needs::Slif:
				return "Needs SLIF NG (or the old SL Inflation Framework), which is not installed.";
			case Core::Needs::OwnBelly:
				return "Not used right now: SLIF NG shapes the belly.";
			case Core::Needs::OldSlif:
				return "Only used with the old SL Inflation Framework.";
			case Core::Needs::Creampie:
				return "Needs TullAnimatedCreampie.esp, which is not in your load order.";
			default:
				return "";
			}
		}

		int ToInt(const Core::Scalar& a_value);

		// a switch as the menu shows it right now (an edit not written yet counts)
		bool Flag(std::string_view a_key, bool a_fallback)
		{
			const auto* row = g_model.Find(a_key);
			return row ? ToInt(row->edit) != 0 : a_fallback;
		}

		std::string Text(std::string_view a_key)
		{
			const auto* row = g_model.Find(a_key);
			const auto* text = row ? std::get_if<std::string>(&row->edit) : nullptr;
			return text ? *text : std::string{};
		}

		void DrawTooltip(const Core::Row& a_row, bool a_met)
		{
			if (!Ui::BeginTooltip()) {
				return;
			}
			Ui::PushTextWrapPos(Ui::GetFontSize() * 30.0f);
			if (!a_row.tip.empty()) {
				Ui::TextUnformatted(a_row.tip.c_str());
			}
			if (a_row.shipped) {
				const std::string line = "Default: " + (a_row.control == Core::Control::Key ? KeyCapture::KeyName(ToInt(*a_row.shipped)) : Core::Display(*a_row.shipped));
				Ui::TextUnformatted(line.c_str());
			}
			if (!a_met) {
				Colored(kWarn, NeedsText(a_row.needs));
			}
			if (a_row.failed) {
				Colored(kWarn, "The last change to this setting could not be written.");
			}
			Colored(kHint, a_row.key);
			Ui::PopTextWrapPos();
			Ui::EndTooltip();
		}

		int ToInt(const Core::Scalar& a_value)
		{
			if (const auto* f = std::get_if<double>(&a_value)) {
				return std::isfinite(*f) ? static_cast<int>(std::llround(std::clamp(*f, -2.0e9, 2.0e9))) : 0;
			}
			if (const auto* b = std::get_if<bool>(&a_value)) {
				return *b ? 1 : 0;
			}
			const auto* i = std::get_if<std::int64_t>(&a_value);
			return i ? static_cast<int>(std::clamp<std::int64_t>(*i, std::numeric_limits<int>::min(), std::numeric_limits<int>::max())) : 0;
		}

		// Changed, and worth a write now. A value the file refused is tried again
		// after a pause, not every frame: the cause may pass by itself (another
		// program held the file for a moment) or may not (the file is read-only).
		bool Writable(std::size_t a_index)
		{
			const auto& row = g_model.Rows()[a_index];
			if (!row.Dirty()) {
				return false;
			}
			if (row.failed && Core::Identical(*row.failed, row.edit)) {
				return Clock::now() - g_ui[a_index].failedAt >= kRetryFailed;
			}
			return true;
		}

		// Queue every changed row that was NOT drawn this frame. A drawn row decides
		// for itself, once its widget is let go of; one that is not drawn cannot be
		// mid-edit - its page was switched away from, its group was collapsed or the
		// menu closed - and no later frame is promised to it.
		// a_lastChance: the rows are about to be re-read from disk, so a value the
		// file refused a moment ago is tried once more without waiting.
		void QueueLeftBehind(bool a_lastChance = false)
		{
			for (std::size_t i = 0; i < g_model.Rows().size() && i < g_ui.size(); ++i) {
				if (g_ui[i].drawn != g_frame && (a_lastChance ? g_model.Rows()[i].Dirty() : Writable(i))) {
					g_commits.push_back(i);
				}
			}
		}

		void DrawRow(std::size_t a_index)
		{
			auto&      row = g_model.Rows()[a_index];
			auto&      ui = g_ui[a_index];
			const bool met = Env::Meets(row.needs, Flag("belly.use_slif", true));
			ui.drawn = g_frame;

			// What the widget shows. An int key someone wrote as a float (60.0) is
			// shown as the whole number it is meant to be; row.edit only changes when
			// the widget does, so nothing is written that the user did not touch.
			const bool   intLike = row.control == Core::Control::Flag || row.control == Core::Control::Int || row.control == Core::Control::Percent ||
								   row.control == Core::Control::Key;
			Core::Scalar shown = row.edit;
			if (intLike) {
				if (const auto* f = std::get_if<double>(&row.edit)) {
					shown = std::isfinite(*f) ? static_cast<std::int64_t>(std::llround(std::clamp(*f, -2.0e9, 2.0e9))) : std::int64_t{ 0 };
				}
			}
			const auto kind = Core::KindOf(shown);

			std::string label = row.label;
			if (!row.unit.empty() && row.control != Core::Control::Percent) {
				label += " (" + row.unit + ")";
			}

			Ui::PushID(static_cast<int>(a_index));
			if (!met) {
				Ui::PushStyleVar(Ui::ImGuiStyleVar_Alpha, 0.55f);
			}
			Ui::SetNextItemWidth(Ui::GetFontSize() * 11.0f);

			bool active = false;
			bool hovered = false;
			bool custom = false;  // the branch read active / hovered off its own widget
			if (row.control == Core::Control::Key && kind == Core::Kind::Int) {
				// a hotkey: click, then press the key. Escape is never taken (the
				// framework closes its menu on it), which also ends the capture.
				const bool        armed = KeyCapture::Armed(row.key);
				const int         code = ToInt(shown);
				const std::string face = (armed ? std::string{ "press a key..." } : KeyCapture::KeyName(code)) + "##key";
				if (Ui::Button(face.c_str())) {
					if (armed) {
						KeyCapture::Cancel();
					} else {
						KeyCapture::Arm(row.key);
					}
				}
				hovered = Ui::IsItemHovered(Ui::ImGuiHoveredFlags_ForTooltip);
				Ui::SameLine();
				Ui::TextUnformatted(label.c_str());
				if (code >= 0 && !armed) {
					Ui::SameLine();
					if (Ui::SmallButton("no key")) {
						row.edit = std::int64_t{ -1 };
					}
				}
				if (const int got = KeyCapture::Take(row.key); got != KeyCapture::kNone) {
					row.edit = static_cast<std::int64_t>(got);
				}
				custom = true;
			} else if (kind == Core::Kind::Bool) {
				// a TOML boolean someone added by hand: keep it a boolean
				bool value = std::get<bool>(row.edit);
				if (Ui::Checkbox(label.c_str(), &value)) {
					row.edit = value;
				}
			} else if (row.control == Core::Control::Flag && kind == Core::Kind::Int) {
				bool value = std::get<std::int64_t>(shown) != 0;
				if (Ui::Checkbox(label.c_str(), &value)) {
					row.edit = std::int64_t{ value ? 1 : 0 };  // an int, never true/false: the scripts read flags with GetInt
				}
			} else if (kind == Core::Kind::Int) {
				int value = ToInt(shown);
				bool changed = false;
				if (row.control == Core::Control::Percent) {
					changed = Ui::SliderInt(label.c_str(), &value, 0, 100, "%d%%", Ui::ImGuiSliderFlags_AlwaysClamp);
				} else if (row.min && row.max) {
					changed = Ui::SliderInt(label.c_str(), &value, static_cast<int>(*row.min), static_cast<int>(*row.max), "%d", Ui::ImGuiSliderFlags_AlwaysClamp);
				} else {
					const int step = row.step ? std::max(1, static_cast<int>(*row.step)) : 1;
					changed = Ui::InputInt(label.c_str(), &value, step, step * 10);
				}
				if (changed) {
					if (row.min) {
						value = std::max(value, static_cast<int>(*row.min));
					}
					if (row.max) {
						value = std::min(value, static_cast<int>(*row.max));
					}
					row.edit = static_cast<std::int64_t>(value);
				}
			} else if (kind == Core::Kind::Float) {
				float value = static_cast<float>(std::get<double>(row.edit));
				bool  changed = false;
				if (row.min && row.max) {
					changed = Ui::SliderFloat(label.c_str(), &value, static_cast<float>(*row.min), static_cast<float>(*row.max), "%.2f", Ui::ImGuiSliderFlags_AlwaysClamp);
				} else {
					const float step = row.step ? static_cast<float>(*row.step) : 0.1f;
					changed = Ui::InputFloat(label.c_str(), &value, step, step * 10.0f, "%.2f");
				}
				if (changed) {
					if (row.min) {
						value = std::max(value, static_cast<float>(*row.min));
					}
					if (row.max) {
						value = std::min(value, static_cast<float>(*row.max));
					}
					row.edit = Core::FromFloat(value);  // only on a real edit: an untouched value is never re-rounded
				}
			} else if (std::get<std::string>(row.edit).size() >= kTextCapacity) {
				// longer than the field can hold: editing it here would cut it short
				Ui::TextUnformatted(label.c_str());
				Ui::SameLine();
				Colored(kHint, "(too long to edit here: change it in FillHerUp.toml)");
			} else {
				const auto& current = std::get<std::string>(row.edit);
				if (ui.text.size() != kTextCapacity) {
					ui.text.assign(kTextCapacity, '\0');
					ui.textInit = false;
				}
				if (!ui.textInit || (!ui.wasActive && ui.textFor != current)) {
					std::copy(current.begin(), current.end(), ui.text.begin());  // fits: checked above
					ui.text[current.size()] = '\0';
					ui.textFor = current;
					ui.textInit = true;
				}
				Ui::SetNextItemWidth(Ui::GetFontSize() * 22.0f);
				if (Ui::InputText(label.c_str(), ui.text.data(), ui.text.size())) {
					row.edit = std::string{ ui.text.data() };
					ui.textFor = std::get<std::string>(row.edit);
				}
			}

			if (!custom) {
				active = Ui::IsItemActive();
				hovered = Ui::IsItemHovered(Ui::ImGuiHoveredFlags_ForTooltip);
			}
			ui.wasActive = active;
			if (!met) {
				Ui::PopStyleVar();
			}
			if (hovered) {
				DrawTooltip(row, met);
			}

			if (row.shipped && !Core::SameValue(row.edit, *row.shipped)) {
				Ui::SameLine();
				if (Ui::SmallButton("reset")) {
					g_model.ResetToDefault({ a_index });
				}
			}
			Ui::PopID();

			// write once the widget is let go of: a slider on release, a typed number
			// or text on leaving the field, a checkbox or step button at once. A value
			// the file refused is not retried until it changes.
			if (!active && Writable(a_index)) {
				g_commits.push_back(a_index);
			}
		}

		// What shapes the belly right now, in one line, so nobody has to work it out
		// from the switches below.
		void DrawBellyHeader()
		{
			const auto& env = Env::Get();
			const bool  scale = Flag("belly.scale", true);
			const bool  useSlif = Flag("belly.use_slif", true);
			const bool  ownBelly = !(env.slifNG && useSlif);
			Ui::PushTextWrapPos(0.0f);
			if (!scale) {
				Ui::TextUnformatted("Belly growth is off: Fill Her Up keeps track of the cum and leaves the body alone.");
			} else if (!ownBelly) {
				Ui::TextUnformatted("SLIF NG shapes the belly. Fill Her Up sends it one belly size and SLIF NG applies the sliders that fit each actor's body, so the slider names below are not used.");
			} else if (Env::SlifPlugin() && useSlif) {
				Ui::TextUnformatted("The old SL Inflation Framework shapes the belly, with the sliders named below.");
			} else if (Flag("belly.body_morph", true)) {
				Ui::TextUnformatted("Fill Her Up grows the sliders named below by itself.");
			} else {
				Ui::TextUnformatted("Fill Her Up scales the belly bone by itself. No sliders are used.");
			}
			if (scale && ownBelly && Flag("belly.body_morph", true)) {
				// the scripts ignore a repeated name; say so instead of letting it look broken
				const std::string one = Text("belly.morph1");
				const std::string two = Text("belly.morph2");
				const std::string three = Text("belly.morph3");
				const std::string oral = Text("belly.morph_oral");
				if (one.empty()) {
					Colored(kWarn, "Belly slider 1 is empty, so vaginal and anal cum do not show.");
				}
				if (!two.empty() && two == one) {
					Colored(kWarn, "Belly slider 2 repeats slider 1 and is ignored.");
				}
				if (!three.empty() && (three == one || three == two)) {
					Colored(kWarn, "Belly slider 3 repeats another slider and is ignored.");
				}
				if (!oral.empty() && (oral == two || oral == three)) {
					Colored(kWarn, "The oral slider repeats slider 2 or 3 and is ignored. Only slider 1 may be repeated.");
				}
			}
			Colored(kHint, "A change here is applied to everyone who is inflated right now.");
			Ui::PopTextWrapPos();
			Ui::Spacing();
		}

		void DrawPage(std::size_t a_page, bool a_titled)
		{
			auto& page = g_model.Pages()[a_page];
			Ui::PushID(static_cast<int>(1000 + a_page));
			if (page.section == "belly") {
				DrawBellyHeader();
			}
			if (!page.note.empty()) {
				Ui::PushTextWrapPos(0.0f);
				Colored(kHint, page.note);
				Ui::PopTextWrapPos();
			}
			for (const auto& group : page.groups) {
				// a section drawn on another section's page starts closed: it is the
				// long tail (32 armor slots, one line per event)
				if (Ui::CollapsingHeader(group.title.c_str(), a_titled ? 0 : Ui::ImGuiTreeNodeFlags_DefaultOpen)) {
					for (const auto index : group.rows) {
						DrawRow(index);
					}
					Ui::Spacing();
				}
			}
			Ui::PopID();
		}

		std::vector<std::size_t> RowsOf(const std::vector<std::size_t>& a_pages)
		{
			std::vector<std::size_t> rows;
			for (const auto page : a_pages) {
				for (const auto& group : g_model.Pages()[page].groups) {
					rows.insert(rows.end(), group.rows.begin(), group.rows.end());
				}
			}
			return rows;
		}

		void DrawStatus()
		{
			Ui::PushTextWrapPos(0.0f);
			Colored(kHint, "Saved to FillHerUp.toml as you change them, and applied at once.");
			if (!g_writeError.empty()) {
				Colored(kWarn, g_writeError);
			}
			if (g_model.Ok() && !g_model.HasDefaults()) {
				Colored(kWarn, "FillHerUp.defaults.toml is missing (a broken install?), so default values and reset are unavailable.");
			}
			Ui::PopTextWrapPos();
			Ui::Separator();
		}

		void DrawFooter(std::size_t a_thunk, const std::vector<std::size_t>& a_pages)
		{
			Ui::Separator();
			Ui::PushID(static_cast<int>(5000 + a_thunk));
			const auto  rows = RowsOf(a_pages);
			std::size_t changed = 0;
			for (const auto index : rows) {
				const auto& row = g_model.Rows()[index];
				changed += row.shipped && !Core::SameValue(row.edit, *row.shipped) ? 1 : 0;
			}
			if (g_confirmReset == a_thunk) {
				const std::string ask = "Reset " + std::to_string(changed) + " setting(s) on this page to their defaults?";
				Colored(kWarn, ask);
				Ui::SameLine();
				if (Ui::SmallButton("Yes, reset")) {
					g_model.ResetToDefault(rows);
					g_confirmReset = kNone;
				}
				Ui::SameLine();
				if (Ui::SmallButton("Cancel")) {
					g_confirmReset = kNone;
				}
			} else if (changed > 0) {
				if (Ui::Button("Reset this page to defaults")) {
					g_confirmReset = a_thunk;
				}
				Ui::SameLine();
			}
			if (Ui::Button("Reload from disk")) {
				g_reloadAsked = true;
			}
			Ui::PopID();
		}

		// All file I/O of the frame, before its first or after its last ImGui call.
		// False when a change could not be written.
		bool Flush()
		{
			const auto before = g_model.Writes();
			bool       ok = true;
			if (!g_commits.empty()) {
				ok = g_model.Commit(g_commits) && ok;
			}
			if (g_model.Writes() != before) {
				Changed();
			}
			if (!ok) {
				// remember when, per row: Writable tries them again after a pause
				const auto now = Clock::now();
				for (const auto index : g_commits) {
					if (index < g_model.Rows().size() && index < g_ui.size() && g_model.Rows()[index].failed) {
						g_ui[index].failedAt = now;
					}
				}
				if (g_writeError.empty()) {
					logger::warn("a change could not be written to FillHerUp.toml");
				}
				g_writeError = "A change could not be written to FillHerUp.toml (is the file read-only, in use by another program, or broken by a hand edit?). It is NOT saved yet; the menu keeps trying while it is open.";
			} else if (g_model.Writes() != before) {
				g_writeError.clear();
			}
			g_commits.clear();
			if (g_reloadAsked) {
				g_reloadAsked = false;
				Reopened();
				RacesPage::Reopened();
				if (g_model.Ok()) {
					Changed();  // asked for by hand: bring the scripts in step too
				}
			}
			return ok;
		}

		// The thunk that draws a model page: its own, its parent's, or the last
		// settings page for a section that appeared after the pages were registered.
		std::size_t ThunkOf(const Core::Page& a_page)
		{
			const std::string& home = a_page.parent.empty() ? a_page.section : a_page.parent;
			for (std::size_t i = 0; i < g_registered.size(); ++i) {
				if (g_registered[i] == home) {
					return i;
				}
			}
			for (std::size_t i = 0; i < g_registered.size(); ++i) {
				if (g_registered[i] == a_page.section) {
					return i;  // its parent has no page: it stands alone after all
				}
			}
			return g_registered.empty() ? kNone : g_registered.size() - 1;
		}

		// The races are their own page, drawn from Settings and not from the model
		bool RaceSection(const std::string& a_section)
		{
			return a_section == "races" || a_section == "creatures";
		}

		void RenderPage(std::size_t a_thunk) noexcept
		{
			try {
				std::scoped_lock lock{ g_lock };
				const auto       now = Clock::now();
				++g_frame;
				if (now - g_lastFrame > kReopenGap) {
					// an edit from before the gap goes to the file first: the
					// re-read below would otherwise replace it with what is on disk
					bool lost = false;
					if (g_model.Ok()) {
						QueueLeftBehind(true);
						lost = !Flush();
					}
					Reopened();
					RacesPage::Reopened();
					if (lost) {
						// the re-read dropped it, so say so instead of showing nothing
						g_writeError = "A change made before the menu was last closed could not be written to FillHerUp.toml (is the file read-only?) and was dropped.";
					}
				}
				g_lastFrame = now;

				DrawStatus();

				if (a_thunk == kRacesThunk) {
					RacesPage::Draw();
				} else {
					std::vector<std::size_t> pages;
					if (g_model.Ok()) {
						for (std::size_t i = 0; i < g_model.Pages().size(); ++i) {
							if (!RaceSection(g_model.Pages()[i].section) && ThunkOf(g_model.Pages()[i]) == a_thunk) {
								pages.push_back(i);
							}
						}
					} else {
						Ui::PushTextWrapPos(0.0f);
						Colored(kWarn, "FillHerUp.toml cannot be used: " + g_model.Error());
						Ui::TextUnformatted("Nothing is written while the file is in this state, and the mod runs on its default settings. Fix it in a text editor, then press Reload from disk.");
						Ui::PopTextWrapPos();
					}
					const std::string home = a_thunk < g_registered.size() ? g_registered[a_thunk] : std::string{};
					for (const auto page : pages) {
						// a section drawn on another section's page starts closed
						DrawPage(page, g_model.Pages()[page].section != home);
					}
					DrawFooter(a_thunk, pages);
				}

				if (g_model.Ok()) {
					QueueLeftBehind();
				}
				Flush();
			} catch (const std::exception& e) {
				if (!g_loggedFault) {
					g_loggedFault = true;
					logger::error("menu page failed: {}", e.what());
				}
			} catch (...) {
				if (!g_loggedFault) {
					g_loggedFault = true;
					logger::error("menu page failed");
				}
			}
		}

		template <std::size_t I>
		void __stdcall PageThunk()
		{
			RenderPage(I);
		}

		template <std::size_t... I>
		constexpr auto MakeThunks(std::index_sequence<I...>)
		{
			return std::array<SKSEMenuFramework::Model::RenderFunction, sizeof...(I)>{ &PageThunk<I>... };
		}

		constexpr auto kThunks = MakeThunks(std::make_index_sequence<kMaxPages>{});

		// The framework's menu opened or closed. Closing with a field still being
		// typed in never draws the frame that would have written it, so write here.
		void __stdcall OnEvent(SKSEMenuFramework::Model::EventType a_event) noexcept
		{
			try {
				if (a_event != SKSEMenuFramework::Model::EventType::kCloseMenu) {
					return;
				}
				std::scoped_lock lock{ g_lock };
				KeyCapture::Reset();
				RacesPage::Closed();
				if (!g_model.Ok()) {
					return;
				}
				++g_frame;  // nothing is drawn any more: every changed row is left behind
				QueueLeftBehind();
				Flush();
			} catch (...) {
			}
		}
	}

	void Register()
	{
		const auto& env = Env::Get();
		if (!env.frameworkOk) {
			logger::info("Menu disabled: {}. Fill Her Up itself is unaffected - edit FillHerUp.toml by hand.", env.frameworkWhy);
			return;
		}
		try {
			std::scoped_lock lock{ g_lock };
			g_model.Load(env.configDir);
			SyncUi();
			if (g_model.Ok()) {
				logger::info("FillHerUp.toml: {} settings in {} section(s). Menu layout: {}. Defaults: {}.",
					g_model.Rows().size(), g_model.Pages().size(),
					g_model.SchemaError().empty() ? "loaded" : g_model.SchemaError(),
					g_model.HasDefaults() ? "loaded" : "missing");
			} else {
				logger::warn("FillHerUp.toml cannot be used: {}", g_model.Error());
			}

			SKSEMenuFramework::SetSection("Fill Her Up");
			// one page per section that has no parent; the last thunk is the Races page
			if (g_model.Ok()) {
				for (const auto& page : g_model.Pages()) {
					if (page.parent.empty() && !RaceSection(page.section) && g_registered.size() < kRacesThunk) {
						g_registered.push_back(page.section);
						SKSEMenuFramework::AddSectionItem(page.title, kThunks[g_registered.size() - 1]);
					}
				}
			}
			if (g_registered.empty()) {
				// nothing to name pages after yet: one page that shows the problem,
				// and every section once the file is fixed and reloaded
				g_registered.push_back("*");
				SKSEMenuFramework::AddSectionItem("Settings", kThunks[0]);
			}
			SKSEMenuFramework::AddSectionItem("Races", kThunks[kRacesThunk]);
			SKSEMenuFramework::AddEvent(&OnEvent, 0.0f);  // lives as long as the game
			KeyCapture::Register();
			logger::info("Menu registered: section \"Fill Her Up\", {} settings page(s) and the Races page.", g_registered.size());
		} catch (const std::exception& e) {
			logger::error("menu registration failed: {}", e.what());
		} catch (...) {
			logger::error("menu registration failed");
		}
	}
}
