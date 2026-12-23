Scriptname FHUNative Hidden
{FillHerUp.dll: the settings in SKSE\Plugins\FillHerUp\FillHerUp.toml and the race tables.
 Keys are "section.name" as in that file (general.enabled, inflation.max_inflation, ...);
 a key missing from the user's file reads as its shipped default from
 FillHerUp.defaults.toml, and only then as the fallback passed in.}

; ---- the mod version: the one place the scripts name it ----------------------------
; major*10000 + minor*100 + patch. FillHerUp.dll must answer the same number.
int Function GetVersion() Global
	return 10100
EndFunction

String Function GetVersionString() Global
	return "1.1.0"
EndFunction

; FillHerUp.dll is loaded and is the build these scripts were compiled for. When it is
; not, NO native below may be called: an unbound native answers 0 / "" and the
; settings would all read as off.
bool Function IsLoaded() Global
	If SKSE.GetPluginVersion("FillHerUp") == -1
		return false
	EndIf
	return GetPluginVersion() == GetVersion()
EndFunction

int Function GetPluginVersion() Global Native

; FillHerUp.toml is readable. False: reads answer from the shipped defaults and
; nothing can be written until the file is fixed.
bool Function IsReady() Global Native

; SKSE Menu Framework is installed, so the settings have their in-game pages
bool Function HasMenu() Global Native

; Every key the user's file holds is a default key at its default value: nobody has
; changed a setting yet
bool Function IsPristine() Global Native

; Re-read FillHerUp.toml after a hand edit. True when it changed.
bool Function Reload() Global Native

; Ask for the FHU_SettingsChanged mod event (what the menu sends after a change)
Function NotifyChanged() Global Native

; ---- settings ----------------------------------------------------------------------
int Function GetInt(String asKey, int aiFallback = 0) Global Native
float Function GetFloat(String asKey, float afFallback = 0.0) Global Native
String Function GetString(String asKey, String asFallback = "") Global Native

; Written to the user's file in place. The value takes the type the key has in the
; shipped defaults. False when the file refused it.
bool Function SetInt(String asKey, int aiValue) Global Native
bool Function SetFloat(String asKey, float afValue) Global Native
bool Function SetString(String asKey, String asValue) Global Native

bool Function GetBool(String asKey, bool abFallback = false) Global
	return GetInt(asKey, abFallback as int) != 0
EndFunction

bool Function SetBool(String asKey, bool abValue) Global
	return SetInt(asKey, abValue as int)
EndFunction

; ---- races -------------------------------------------------------------------------
; How much one orgasm of a partner of this race adds, before the cum multiplier.
; A humanoid race is looked up by editor ID under [races]; a race without a line
; answers inflation.unlisted_race.
float Function GetRaceAmount(Race akRace) Global Native
bool Function SetRaceAmount(Race akRace, float afAmount) Global Native

; The same for a creature, by SexLab race key ("Wolves") under [creatures]. A key
; seen for the first time is added to the user's file at inflation.unlisted_creature.
float Function GetCreatureAmount(String asRaceKey) Global Native

; One of the 48 creatures of the old race list, by its index there
float Function GetLegacyCreatureAmount(int aiIndex) Global Native
bool Function SetLegacyCreatureAmount(int aiIndex, float afAmount) Global Native

; ---- events ------------------------------------------------------------------------
; The chance of one registered event, under [event_chances]. An event seen for the
; first time is added at aiDefault.
int Function GetEventChance(String asEventName, int aiDefault) Global Native
bool Function SetEventChance(String asEventName, int aiChance) Global Native
