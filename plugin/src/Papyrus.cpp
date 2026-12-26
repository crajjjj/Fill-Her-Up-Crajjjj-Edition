#include "Papyrus.h"

#include "Env.h"
#include "Notify.h"
#include "Races.h"
#include "Settings.h"

namespace Papyrus
{
	namespace
	{
		constexpr auto kScript = "FHUNative"sv;

		using Tag = RE::StaticFunctionTag;

		std::string Str(const RE::BSFixedString& a_text)
		{
			return a_text.c_str() ? std::string{ a_text.c_str() } : std::string{};
		}

		std::int32_t GetPluginVersion(Tag*)
		{
			return kVersion;
		}

		bool IsReady(Tag*)
		{
			return Settings::Ok();
		}

		bool HasMenu(Tag*)
		{
			return Env::Get().frameworkOk;
		}

		bool IsPristine(Tag*)
		{
			return Settings::Pristine();
		}

		bool Reload(Tag*)
		{
			return Settings::Reload();
		}

		std::int32_t GetInt(Tag*, RE::BSFixedString a_key, std::int32_t a_fallback)
		{
			return static_cast<std::int32_t>(std::clamp<std::int64_t>(Settings::GetInt(Str(a_key), a_fallback), INT32_MIN, INT32_MAX));
		}

		float GetFloat(Tag*, RE::BSFixedString a_key, float a_fallback)
		{
			return static_cast<float>(Settings::GetFloat(Str(a_key), a_fallback));
		}

		RE::BSFixedString GetString(Tag*, RE::BSFixedString a_key, RE::BSFixedString a_fallback)
		{
			return RE::BSFixedString{ Settings::GetString(Str(a_key), Str(a_fallback)) };
		}

		bool SetInt(Tag*, RE::BSFixedString a_key, std::int32_t a_value)
		{
			return Settings::Set(Str(a_key), std::int64_t{ a_value });
		}

		bool SetFloat(Tag*, RE::BSFixedString a_key, float a_value)
		{
			return Settings::Set(Str(a_key), Core::FromFloat(a_value));
		}

		bool SetString(Tag*, RE::BSFixedString a_key, RE::BSFixedString a_value)
		{
			return Settings::Set(Str(a_key), Str(a_value));
		}

		// Papyrus hands a text over in whatever casing the game met it in first
		bool HasKeywordText(Tag*, RE::TESForm* a_form, RE::BSFixedString a_text)
		{
			const auto* holder = a_form ? a_form->As<RE::BGSKeywordForm>() : nullptr;
			const auto  text = Str(a_text);
			if (!holder || text.empty()) {
				return false;
			}
			const auto same = [](unsigned char a_left, unsigned char a_right) { return std::tolower(a_left) == std::tolower(a_right); };
			return std::ranges::any_of(holder->GetKeywords(), [&](const RE::BGSKeyword* a_keyword) {
				const auto id = a_keyword ? Str(a_keyword->formEditorID) : std::string{};
				return !std::ranges::search(id, text, same).empty();
			});
		}

		float GetRaceAmount(Tag*, RE::TESRace* a_race)
		{
			return static_cast<float>(Races::HumanoidAmount(a_race));
		}

		float GetCreatureAmount(Tag*, RE::BSFixedString a_raceKey)
		{
			return static_cast<float>(Races::CreatureAmount(Str(a_raceKey)));
		}

		bool SetRaceAmount(Tag*, RE::TESRace* a_race, float a_amount)
		{
			const auto key = Races::HumanoidKey(a_race);
			return !key.empty() && Settings::Set("races." + key, Core::FromFloat(a_amount));
		}

		float GetLegacyCreatureAmount(Tag*, std::int32_t a_index)
		{
			const char* key = Races::LegacyCreatureKey(a_index);
			return static_cast<float>(key ? Races::CreatureAmount(key) : Settings::GetFloat("inflation.unlisted_creature", 0.75));
		}

		bool SetLegacyCreatureAmount(Tag*, std::int32_t a_index, float a_amount)
		{
			const char* key = Races::LegacyCreatureKey(a_index);
			return key && Settings::Set(std::string{ "creatures." } + key, Core::FromFloat(a_amount));
		}

		// The line of an event under [event_chances]. Events name themselves with a
		// translation key ("$FHU_EVENT_PLUGGED"); the line is the readable part of
		// it ("Plugged"), which is also what the menu shows.
		std::string EventKey(const RE::BSFixedString& a_event)
		{
			std::string       name = Settings::KeyPart(Str(a_event));
			const auto        strip = [&](std::string_view a_prefix) {
				if (name.size() > a_prefix.size() && _strnicmp(name.c_str(), a_prefix.data(), a_prefix.size()) == 0) {
					name.erase(0, a_prefix.size());
				}
			};
			strip("FHU_");
			strip("EVENT_");
			if (std::none_of(name.begin(), name.end(), [](unsigned char c) { return std::islower(c); })) {
				for (std::size_t i = 1; i < name.size(); ++i) {
					name[i] = static_cast<char>(std::tolower(static_cast<unsigned char>(name[i])));
				}
			}
			return name;
		}

		// An event seen for the first time is added at its own default, so the
		// menu lists it.
		std::int32_t GetEventChance(Tag*, RE::BSFixedString a_event, std::int32_t a_default)
		{
			const auto name = EventKey(a_event);
			if (name.empty()) {
				return a_default;
			}
			const std::string key = "event_chances." + name;
			if (!Settings::Get(key)) {
				Settings::AddIfMissing(key, std::int64_t{ std::clamp(a_default, 0, 100) });
				return a_default;
			}
			return static_cast<std::int32_t>(std::clamp<std::int64_t>(Settings::GetInt(key, a_default), 0, 100));
		}

		bool SetEventChance(Tag*, RE::BSFixedString a_event, std::int32_t a_chance)
		{
			const auto name = EventKey(a_event);
			return !name.empty() && Settings::Set("event_chances." + name, std::int64_t{ std::clamp(a_chance, 0, 100) });
		}

		// Ask for the FHU_SettingsChanged event, e.g. after a script wrote settings
		void NotifyChanged(Tag*)
		{
			Notify::SettingsChanged();
		}
	}

	bool Register(RE::BSScript::IVirtualMachine* a_vm)
	{
		if (!a_vm) {
			return false;
		}
#define FHU_NATIVE(func) a_vm->RegisterFunction(#func##sv, kScript, func, true)
		FHU_NATIVE(GetPluginVersion);
		FHU_NATIVE(IsReady);
		FHU_NATIVE(HasMenu);
		FHU_NATIVE(IsPristine);
		FHU_NATIVE(Reload);
		FHU_NATIVE(GetInt);
		FHU_NATIVE(GetFloat);
		FHU_NATIVE(GetString);
		FHU_NATIVE(SetInt);
		FHU_NATIVE(SetFloat);
		FHU_NATIVE(SetString);
		FHU_NATIVE(HasKeywordText);
		FHU_NATIVE(GetRaceAmount);
		FHU_NATIVE(GetCreatureAmount);
		FHU_NATIVE(SetRaceAmount);
		FHU_NATIVE(GetLegacyCreatureAmount);
		FHU_NATIVE(SetLegacyCreatureAmount);
		FHU_NATIVE(GetEventChance);
		FHU_NATIVE(SetEventChance);
		FHU_NATIVE(NotifyChanged);
#undef FHU_NATIVE
		RegisterEngine(a_vm);
		return true;
	}
}
