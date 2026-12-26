Scriptname FHUTest Hidden
{Console test harness for the 3.0.0 settings store and engine. The commands are in
 SKSE\CustomConsole\FillHerUp.yaml (ConsoleUtil Extended), alias "fhu".}

String Function Status() Global
	If SKSE.GetPluginVersion("FillHerUp") == -1
		return "FillHerUp.dll is not loaded"
	EndIf
	String out = "dll " + FHUNative.GetPluginVersion() + ", scripts " + FHUNative.GetVersion()
	out += ", settings read: " + FHUNative.IsReady()
	out += ", SKSE menu: " + FHUNative.HasMenu()
	out += ", file untouched: " + FHUNative.IsPristine()
	out += ", SexLab: " + (Game.GetModByName("SexLab.esm") != 255)
	out += ", OStim: " + (sr_IntOStim.SceneFaction() != None)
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

; ---- the engine ------------------------------------------------------------------

sr_inflateQuest Function Inflater() Global
	return Game.GetFormFromFile(0x000D63, "sr_FillHerUp.esp") as sr_inflateQuest
EndFunction

Actor Function Target() Global
	Actor a = Game.GetCurrentConsoleRef() as Actor
	If !a
		a = Game.GetPlayer()
	EndIf
	return a
EndFunction

; What the DLL holds for the actor selected in the console (the player when none is)
String Function Pools() Global
	If !FHUNative.IsLoaded()
		return "FillHerUp.dll is not loaded"
	EndIf
	Actor a = Target()
	String note = ""
	sr_inflateQuest q = Inflater()
	If q && !q.TakeOver(a)
		note = " (a job from before 3.0.0 is still on her: her numbers are in StorageUtil until it ends)"
	EndIf
	return a.GetLeveledActorBase().GetName() + ": " + FHUNative.DescribePools(a) + note
EndFunction

; The job queue: every job with its number, kind, actor and state
String Function Jobs() Global
	If !FHUNative.IsLoaded()
		return "FillHerUp.dll is not loaded"
	EndIf
	return FHUNative.DescribeJobs()
EndFunction

; A fill of the actor selected in the console, through the same queue a scene uses.
; holes: 1 vaginal, 2 anal, 4 oral, added up
String Function Fill(float afAmount, int aiHoles) Global
	sr_inflateQuest q = Inflater()
	If !q
		return "the Fill Her Up quest is not running"
	EndIf
	Actor a = Target()
	int id = q.QueueActor(a, true, aiHoles, afAmount, 3.0)
	If id < 0
		return "nothing queued (is FillHerUp.dll loaded?)"
	EndIf
	q.InflateQueued()
	return "fill " + afAmount + " queued for " + a.GetLeveledActorBase().GetName() + " as job " + id
EndFunction

; The same for an expulsion (the cum leaves her, with the animation)
String Function Expel(float afAmount, int aiHoles) Global
	sr_inflateQuest q = Inflater()
	If !q
		return "the Fill Her Up quest is not running"
	EndIf
	Actor a = Target()
	int id = q.QueueActor(a, false, aiHoles, afAmount, 3.0)
	If id < 0
		return "nothing queued (is FillHerUp.dll loaded?)"
	EndIf
	q.InflateQueued()
	return "expel " + afAmount + " queued for " + a.GetLeveledActorBase().GetName() + " as job " + id
EndFunction

; Runs the check that frees executors and actors whose job died, then lists the queue
String Function Heal() Global
	sr_inflateQuest q = Inflater()
	If !q
		return "the Fill Her Up quest is not running"
	EndIf
	q.CheckThreads()
	return Jobs()
EndFunction
