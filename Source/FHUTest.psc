Scriptname FHUTest Hidden
{Console test harness for the 3.0.0 settings store and engine. The commands are in
 SKSE\CustomConsole\FillHerUp.yaml (ConsoleUtil Extended), alias "fhu".
 Every amount typed or printed is millilitres.}

; millilitres in one step of belly, the amount the scripts count in
float Function Unit() Global
	float ml = FHUNative.GetUnit()
	If ml <= 0.0
		return 30.0
	EndIf
	return ml
EndFunction

; millilitres to a tenth, as text
String Function Ml(float afMl) Global
	int tenths = (afMl * 10.0 + 0.5) as int
	return (tenths / 10) + "." + (tenths % 10) + " ml"
EndFunction

String Function Status() Global
	If SKSE.GetPluginVersion("FillHerUp") == -1
		return "FillHerUp.dll is not loaded"
	EndIf
	String out = "dll " + FHUNative.GetPluginVersion() + ", scripts " + FHUNative.GetVersion()
	out += ", settings read: " + FHUNative.IsReady()
	out += ", SKSE menu: " + FHUNative.HasMenu()
	out += ", file untouched: " + FHUNative.IsPristine()
	out += ", one step of belly: " + Ml(Unit())
	out += ", SexLab: " + (Game.GetModByName("SexLab.esm") != 255)
	out += ", OStim: " + (sr_IntOStim.SceneFaction() != None)
	out += ", Accurate Penetration: " + LeakText(FHUNative.LeakCheck(Game.GetPlayer(), 3))
	out += ", PourFX: " + FHUNative.PourCheck()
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
	return MiscUtil.GetRaceEditorID(r) + ": " + Ml(FHUNative.GetRaceAmount(r) * Unit()) + " per orgasm, before the multiplier"
EndFunction

; The amount of a SexLab creature type, e.g. Wolves, Horses, Trolls
String Function Creature(String asRaceKey) Global
	return asRaceKey + ": " + Ml(FHUNative.GetCreatureAmount(asRaceKey) * Unit()) + " per orgasm, before the multiplier"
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
	If q && a.HasSpell(q.sr_inflateBurstSpell)
		note += ", bursting"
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
	int id = q.QueueActor(a, true, aiHoles, afAmount / Unit(), 3.0)
	If id < 0
		return "nothing queued (is FillHerUp.dll loaded?)"
	EndIf
	q.InflateQueued()
	return "fill of " + Ml(afAmount) + " queued for " + a.GetLeveledActorBase().GetName() + " as job " + id
EndFunction

; What the Debug page of the SKSE menu does: the hole of the actor selected in the console holds
; this much from now on, 0 = empty. hole: 1 vaginal, 2 anal, 4 oral
String Function SetPool(Float afAmount, int aiHole) Global
	sr_inflateQuest q = Inflater()
	If !q
		return "the Fill Her Up quest is not running"
	EndIf
	int hole = HoleNumber(aiHole)
	If hole == 0
		return "hole: 1 vaginal, 2 anal or 4 oral"
	EndIf
	If !q.SetHole(Target(), hole, afAmount / Unit())
		return "not changed: a fill or an expulsion is running, or Fill Her Up is switched off"
	EndIf
	return Pools()
EndFunction

; The same for an expulsion (the cum leaves her, with the animation)
String Function Expel(float afAmount, int aiHoles) Global
	sr_inflateQuest q = Inflater()
	If !q
		return "the Fill Her Up quest is not running"
	EndIf
	Actor a = Target()
	int id = q.QueueActor(a, false, aiHoles, afAmount / Unit(), 3.0)
	If id < 0
		return "nothing queued (is FillHerUp.dll loaded?)"
	EndIf
	q.InflateQueued()
	return "expulsion of " + Ml(afAmount) + " queued for " + a.GetLeveledActorBase().GetName() + " as job " + id
EndFunction

; The same for a mod that uses her cum up (SR_AbsorbEvent): it is gone without an expulsion
String Function Absorb(float afAmount, int aiHoles) Global
	sr_inflateQuest q = Inflater()
	If !q
		return "the Fill Her Up quest is not running"
	EndIf
	Actor a = Target()
	int id = q.QueueAbsorbActor(a, false, aiHoles, afAmount / Unit(), 1.0)
	If id < 0
		return "nothing queued (is FillHerUp.dll loaded?)"
	EndIf
	q.AbsorptionQueued()
	return "absorption of " + Ml(afAmount) + " queued for " + a.GetLeveledActorBase().GetName() + " as job " + id
EndFunction

String Function LeakText(int aiCheck) Global
	If aiCheck == 0
		return "not installed"
	ElseIf aiCheck == 1
		return "this version cannot draw leaks"
	ElseIf aiCheck == 2
		return "no opening to leak from (clothes, or a body without one)"
	EndIf
	return "can draw leaks"
EndFunction

; Undressing without a leak, on the actor selected in the console (the player when none is).
; asWhat: vaginal, anal or both = take off what covers it, back = put it on again, nothing =
; only list what every worn armor covers. The switch deflation.strip is not asked
String Function Strip(String asWhat) Global
	If !FHUNative.IsLoaded()
		return "FillHerUp.dll is not loaded"
	EndIf
	Actor a = Target()
	String who = a.GetLeveledActorBase().GetName() + ": "
	If asWhat == "back"
		Inflater().UnstripActor(a)
		return who + "dressed again"
	EndIf
	String[] lines = FHUNative.DescribeWorn(a)
	If !lines
		return who + "wears no armor, or is not loaded"
	EndIf
	int i = 0
	While i < lines.Length
		MiscUtil.PrintConsole("  " + lines[i])
		i += 1
	EndWhile
	int hole = 0
	If asWhat == "vaginal"
		hole = 1
	ElseIf asWhat == "anal"
		hole = 2
	ElseIf asWhat != "both"
		return who + lines.Length + " worn. Add vaginal, anal or both to take off what covers it, back to undo"
	EndIf
	return who + Inflater().UncoverHole(a, hole) + " taken off. fhu strip back puts it on again"
EndFunction

String Function WeaponText(int aiWhere) Global
	If aiWhere == 1
		return "sheathed"
	ElseIf aiWhere == 2
		return "asked to draw"
	ElseIf aiWhere == 3
		return "drawing"
	ElseIf aiWhere == 4
		return "drawn"
	ElseIf aiWhere == 5
		return "asked to sheathe"
	ElseIf aiWhere == 6
		return "sheathing"
	EndIf
	return "unknown"
EndFunction

; Where the weapon of the actor selected in the console is, as the game holds it (the player
; when none is). "drawing" or "sheathing" on somebody who stands still, or "drawn" with the
; weapon on her hip, is what an animation that was cut off leaves behind. After the expel
; idle FillHerUp.dll repairs that by itself (FHUNative.WeaponWatch); one stuck before that,
; or by something else, needs disable and enable
String Function WeaponOf() Global
	If !FHUNative.IsLoaded()
		return "FillHerUp.dll is not loaded"
	EndIf
	Actor a = Target()
	return a.GetLeveledActorBase().GetName() + ": weapon " + WeaponText(FHUNative.WeaponState(a))
EndFunction

; A leak drawn by Accurate Penetration on the actor selected in the console, past the pools:
; nothing leaves them. volume: one ejaculation is 2 to 2.5. hole: 1 vaginal, 2 anal, 4 oral
String Function Leak(float afVolume, int aiHole) Global
	If !FHUNative.IsLoaded()
		return "FillHerUp.dll is not loaded"
	EndIf
	int hole = HoleNumber(aiHole)
	If hole == 0
		return "hole: 1 vaginal, 2 anal or 4 oral"
	EndIf
	Actor a = Target()
	String who = a.GetLeveledActorBase().GetName() + ": "
	int can = FHUNative.LeakCheck(a, hole)
	If can < 3
		return who + LeakText(can)
	EndIf
	FHUNative.LeakPour(a, hole, afVolume)
	Utility.WaitMenuMode(0.5)
	float held = FHUNative.LeakHeld(a, hole)
	If held <= 0.0
		return who + "nothing went in. Is the cum system of Accurate Penetration switched on?"
	EndIf
	return who + held + " inside, close the console and watch"
EndFunction

; 1 vaginal, 2 anal, 4 oral -> 1, 2, 3; anything else 0
int Function HoleNumber(int aiHole) Global
	If aiHole == 4
		return 3
	ElseIf aiHole == 1 || aiHole == 2
		return aiHole
	EndIf
	return 0
EndFunction

; A pour by PourFX on the actor selected in the console, past the pools. flow: millilitres a
; second. It starts when the console is closed. hole: 1 vaginal, 2 anal, 4 oral
String Function Pour(float afFlow, int aiHole, float afSeconds, String asLiquid) Global
	If !FHUNative.IsLoaded()
		return "FillHerUp.dll is not loaded"
	ElseIf !FHUNative.PourCheck()
		return "PourFX is not installed"
	EndIf
	int hole = HoleNumber(aiHole)
	If hole == 0
		return "hole: 1 vaginal, 2 anal or 4 oral"
	EndIf
	Actor a = Target()
	String who = a.GetLeveledActorBase().GetName() + ": "
	If !FHUNative.PourFlow(a, hole, asLiquid, afFlow)
		return who + "nothing pours. Is PourFX switched on, and does it know " + asLiquid + "?"
	EndIf
	Utility.Wait(afSeconds)
	bool ran = FHUNative.PourRuns(a, hole)
	FHUNative.PourStop(a)
	If !ran
		return who + "PourFX found no body to pour from"
	EndIf
	return who + "poured " + afFlow + " ml/s for " + afSeconds + " s"
EndFunction

; The same in spurts, the way a leak does it. first: the top of the first spurt, millilitres
; a second (a leak: 20 to 50); a tenth of it runs out on average, as in a leak
String Function Spurt(float afFirst, int aiHole, float afSeconds, String asLiquid) Global
	If !FHUNative.IsLoaded()
		return "FillHerUp.dll is not loaded"
	ElseIf !FHUNative.PourCheck()
		return "PourFX is not installed"
	EndIf
	int hole = HoleNumber(aiHole)
	If hole == 0
		return "hole: 1 vaginal, 2 anal or 4 oral"
	EndIf
	Actor a = Target()
	String who = a.GetLeveledActorBase().GetName() + ": "
	If !FHUNative.PourSpurts(a, hole, asLiquid, afFirst, afFirst * 0.1)
		return who + "nothing pours. Is PourFX switched on, and does it know " + asLiquid + "?"
	EndIf
	Utility.Wait(afSeconds)
	bool ran = FHUNative.PourRuns(a, hole)
	FHUNative.PourStop(a)
	If !ran
		return who + "PourFX found no body to pour from"
	EndIf
	return who + "spurted for " + afSeconds + " s, " + afFirst + " ml/s at first"
EndFunction

; An overflow on the actor selected in the console, as a scene shows it, past the pools:
; nothing enters or leaves them. hole: where it comes out, 2 anal or 4 oral
String Function Spill(float afAmount, int aiHole) Global
	sr_inflateQuest q = Inflater()
	If !q || !FHUNative.IsLoaded()
		return "FillHerUp.dll is not loaded, or the quest is not running"
	EndIf
	int hole = HoleNumber(aiHole)
	If hole < 2
		return "hole: 2 anal or 4 oral"
	EndIf
	Actor a = Target()
	String who = a.GetLeveledActorBase().GetName() + ": "
	If a.IsInFaction(q.inflaterAnimatingFaction)
		return who + "busy, try again in a moment"
	EndIf
	float steps = afAmount / Unit()
	q.StartSpill(a, hole)
	q.PourLeak(a, hole, steps)
	q.PourOut(a, hole, steps / 3.0)
	Utility.Wait(3.0)
	q.StopSpill(a)
	return who + "let out " + Ml(afAmount) + " from hole " + aiHole
EndFunction

; A leaking sound on the actor selected in the console. hole: 1 vaginal, 2 anal, 4 oral.
; heavy: 1 = the one for an actor who is at least half full
String Function LeakSound(int aiHole, int aiHeavy) Global
	int hole = HoleNumber(aiHole)
	If hole == 0
		return "hole: 1 vaginal, 2 anal or 4 oral"
	EndIf
	String category = sr_IntAudioUtil.LeakCategory(hole, aiHeavy != 0)
	int files = AudioUtil.GetCategoryFileCount("FHU1", category)
	If files <= 0
		return category + ": no sound files yet (folders: FHU_sounds.toml)"
	EndIf
	If sr_IntAudioUtil.PlayLeak(Target(), hole, aiHeavy != 0, 0) <= 0
		return category + ": " + files + " files, but AudioUtil played none (see AudioUtil.log)"
	EndIf
	return category + ": plays one of " + files + " files"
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
