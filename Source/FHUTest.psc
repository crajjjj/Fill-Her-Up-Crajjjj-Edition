Scriptname FHUTest Hidden
{Console test harness for the 1.1.0 settings store. The commands are in
 SKSE\CustomConsole\FillHerUp.yaml (ConsoleUtil Extended), alias "fhu".}

String Function Status() Global
	If SKSE.GetPluginVersion("FillHerUp") == -1
		return "FillHerUp.dll is not loaded"
	EndIf
	String out = "dll " + FHUNative.GetPluginVersion() + ", scripts " + FHUNative.GetVersion()
	out += ", settings read: " + FHUNative.IsReady()
	out += ", SKSE menu: " + FHUNative.HasMenu()
	out += ", file untouched: " + FHUNative.IsPristine()
	return out
EndFunction

; Re-read FillHerUp.toml after a hand edit and let the scripts take the settings over
String Function Reload() Global
	If !FHUNative.IsLoaded()
		return "FillHerUp.dll is not loaded"
	EndIf
	bool ok = FHUNative.Reload()
	FHUNative.NotifyChanged()
	If ok
		return "FillHerUp.toml re-read"
	EndIf
	return "FillHerUp.toml could not be read, the last good settings stay (see FillHerUp.log)"
EndFunction

String Function GetI(String asKey) Global
	return asKey + " = " + FHUNative.GetInt(asKey, -9999)
EndFunction

String Function GetF(String asKey) Global
	return asKey + " = " + FHUNative.GetFloat(asKey, -9999.0)
EndFunction

String Function GetS(String asKey) Global
	return asKey + " = [" + FHUNative.GetString(asKey, "") + "]"
EndFunction

String Function SetI(String asKey, int aiValue) Global
	bool ok = FHUNative.SetInt(asKey, aiValue)
	FHUNative.NotifyChanged()
	return "written: " + ok + ", " + GetI(asKey)
EndFunction

String Function SetF(String asKey, float afValue) Global
	bool ok = FHUNative.SetFloat(asKey, afValue)
	FHUNative.NotifyChanged()
	return "written: " + ok + ", " + GetF(asKey)
EndFunction

String Function SetS(String asKey, String asValue) Global
	bool ok = FHUNative.SetString(asKey, asValue)
	FHUNative.NotifyChanged()
	return "written: " + ok + ", " + GetS(asKey)
EndFunction

; The amount of the race of the actor selected in the console (the player when none is)
String Function RaceOf() Global
	Actor a = Game.GetCurrentConsoleRef() as Actor
	If !a
		a = Game.GetPlayer()
	EndIf
	Race r = a.GetLeveledActorBase().GetRace()
	return MiscUtil.GetRaceEditorID(r) + ": " + FHUNative.GetRaceAmount(r) + " per orgasm, before the multiplier"
EndFunction

; The amount of a SexLab creature type, e.g. Wolves, Horses, Trolls
String Function Creature(String asRaceKey) Global
	return asRaceKey + ": " + FHUNative.GetCreatureAmount(asRaceKey) + " per orgasm, before the multiplier"
EndFunction
