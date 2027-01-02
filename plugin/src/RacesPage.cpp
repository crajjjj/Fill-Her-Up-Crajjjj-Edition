#include "RacesPage.h"

#include "Races.h"
#include "Settings.h"
#include "Ui.h"

#include <cmath>

namespace RacesPage
{
	namespace
	{
		struct Slot
		{
			float         value = 0.0f;  // what the slider holds
			float         saved = 0.0f;  // what the settings hold
			std::uint64_t generation = 0;  // the Settings::Generation the two were read at
			bool          active = false;
			bool          refused = false;  // the last write failed; tried again when the value changes
		};

		std::unordered_map<std::string, Slot> g_slots;  // by settings key
		std::array<char, 64>                  g_filter{};

		const Ui::ImVec4 kWarn{ 1.0f, 0.5f, 0.4f, 1.0f };
		const Ui::ImVec4 kHint{ 0.7f, 0.7f, 0.7f, 1.0f };

		void Colored(const Ui::ImVec4& a_color, const std::string& a_text)
		{
			Ui::PushStyleColor(Ui::ImGuiCol_Text, a_color);
			Ui::TextUnformatted(a_text.c_str());
			Ui::PopStyleColor();
		}

		std::string Lower(std::string_view a_text)
		{
			std::string out{ a_text };
			std::transform(out.begin(), out.end(), out.begin(), [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
			return out;
		}

		bool Shown(const std::string& a_filter, std::string_view a_one, std::string_view a_two = {})
		{
			return a_filter.empty() || Lower(a_one).find(a_filter) != std::string::npos || Lower(a_two).find(a_filter) != std::string::npos;
		}

		void Write(const std::string& a_key, Slot& a_slot)
		{
			if (Settings::Set(a_key, Core::FromFloat(a_slot.value))) {
				a_slot.saved = a_slot.value;
				a_slot.refused = false;
			} else {
				a_slot.refused = true;
			}
			a_slot.generation = Settings::Generation();
		}

		// One race: a slider from nothing to a_max, in millilitres. a_unlisted is what
		// the race gets while it has no line of its own.
		void Row(int a_id, const std::string& a_key, const std::string& a_label, double a_unlisted, float a_max)
		{
			auto&      slot = g_slots[a_key];
			const auto generation = Settings::Generation();
			const bool listed = Settings::Get(a_key).has_value();
			if (slot.generation != generation && !slot.active) {
				slot.saved = static_cast<float>(Settings::GetFloat(a_key, a_unlisted));
				slot.value = slot.saved;
				slot.generation = generation;
				slot.refused = false;
			}

			Ui::PushID(a_id);
			Ui::SetNextItemWidth(Ui::GetFontSize() * 11.0f);
			const float top = std::max(a_max, slot.value);
			if (Ui::SliderFloat(a_label.c_str(), &slot.value, 0.0f, top, "%.1f ml", Ui::ImGuiSliderFlags_AlwaysClamp)) {
				slot.value = std::round(std::clamp(slot.value, 0.0f, top) * 10.0f) / 10.0f;  // as it is shown
				slot.refused = false;
			}
			slot.active = Ui::IsItemActive();
			if (!listed) {
				Ui::SameLine();
				Colored(kHint, "(not set)");
			}
			if (slot.refused) {
				Ui::SameLine();
				Colored(kWarn, "not saved");
			}
			Ui::PopID();

			// written once the slider is let go of
			if (!slot.active && !slot.refused && std::fabs(slot.value - slot.saved) > 0.0005f) {
				Write(a_key, slot);
			}
		}
	}

	void Draw()
	{
		const double unlistedRace = Settings::GetFloat("inflation.unlisted_race_ml", 22.5);
		const double unlistedCreature = Settings::GetFloat("inflation.unlisted_creature_ml", 22.5);
		const double mult = Settings::GetFloat("inflation.cum_mult", 1.0);
		// a race can give as much as the belly holds, whatever that is set to
		const float top = static_cast<float>(std::max(30.0, Settings::GetFloat("inflation.capacity_ml", 180.0)));

		Ui::PushTextWrapPos(0.0f);
		Ui::TextUnformatted(std::format("How many millilitres one orgasm of a partner adds, by the partner's race. It is multiplied by the cum amount multiplier (now {:.2f}). "
										"The sliders go up to what the belly holds (now {:.0f} ml); raise that on the Cum and capacity page for more.",
			mult, top)
				.c_str());
		Colored(kHint, std::format("Every race of your load order is listed, nothing has to be registered. A race marked (not set) uses {:.1f} ml, a creature {:.1f} ml, until you move its slider.",
						   unlistedRace, unlistedCreature));
		if (!Settings::Ok()) {
			Colored(kWarn, "FillHerUp.toml cannot be used: " + Settings::Error() + ". Nothing set here is saved until it is fixed.");
		}
		Ui::PopTextWrapPos();

		Ui::SetNextItemWidth(Ui::GetFontSize() * 14.0f);
		Ui::InputText("Search", g_filter.data(), g_filter.size());
		const std::string filter = Lower(g_filter.data());
		Ui::Spacing();

		const auto races = Races::Humanoid();
		int        id = 0;
		if (Ui::CollapsingHeader(std::format("Humanoid races ({})###humanoid", races->size()).c_str(), Ui::ImGuiTreeNodeFlags_DefaultOpen)) {
			if (races->empty()) {
				Colored(kHint, "The game data is not loaded yet.");
			}
			for (const auto& race : *races) {
				++id;
				if (!Shown(filter, race.name, race.editorID)) {
					continue;
				}
				Row(id, "races_ml." + race.key, race.name == race.editorID ? race.name : race.name + "  (" + race.editorID + ")", unlistedRace, top);
			}
			Ui::Spacing();
		}

		const auto creatures = Settings::Section("creatures_ml");
		id = 100000;
		if (Ui::CollapsingHeader(std::format("Creatures ({})###creatures", creatures.size()).c_str(), Ui::ImGuiTreeNodeFlags_DefaultOpen)) {
			Ui::PushTextWrapPos(0.0f);
			Colored(kHint, "By SexLab creature type. A creature type that is not here yet is added the first time one takes part in a scene.");
			Ui::PopTextWrapPos();
			for (const auto& [name, value] : creatures) {
				++id;
				if (!Shown(filter, name)) {
					continue;
				}
				Row(id, "creatures_ml." + name, name, unlistedCreature, top);
			}
		}
	}

	void Reopened()
	{
		g_slots.clear();
	}

	void Closed()
	{
		for (auto& [key, slot] : g_slots) {
			if (!slot.refused && std::fabs(slot.value - slot.saved) > 0.0005f) {
				Write(key, slot);
			}
			slot.active = false;
		}
	}
}
