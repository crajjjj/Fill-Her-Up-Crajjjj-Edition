Scriptname sr_IntAudioUtil Hidden
{Every moan and expelling recording of Fill Her Up, played by AudioUtil (required since
3.0.0; sr_inflateQuest.maintenance says so when it is not there).
All calls pass blockLipSync=true: FHU owns the speaker's face through MFG
(MouthOpen / EmotionWhenLeakage / ResetMfg), so AudioUtil must not fight the jaw.}

; Volume/duck group per the AudioUtil convention, so the voice-pack mod's
; sliders (e.g. SLO VE pcvolume/partnervolume) apply to lines FHU plays.
String Function VoiceGroup(Actor akActor) Global
	If akActor.GetFormID() == 0x14
		Return "pc_low"
	EndIf
	Return "partner_low"
EndFunction

; The two sliders of the page "Messages and sound", 0.0 to 1.0. They come on top of the volume
; the voice pack's mod sets for the group. Read with every sound, so a slider works at once.
Float Function VoiceVolume() Global
	Return FHUNative.GetInt("messages.voice_volume", 100) / 100.0
EndFunction

Float Function LeakVolume() Global
	Return FHUNative.GetInt("messages.leak_volume", 100) / 100.0
EndFunction

; One channel per actor: a new moan replaces her still-playing one instead of
; stacking, matching the cadence of the deflation tick.
String Function MoanChannel(Actor akActor) Global
	Return "FHUMoan" + akActor.GetFormID()
EndFunction

; A moan of the actor's own voice pack. Strength (0-100) picks one of the three stock
; categories every pack ships or falls back on.
Function PlayMoan(Actor akActor, Int Strength) Global
	If !akActor
		Return
	EndIf
	String category = "ForeplaySoft"
	If Strength >= 75
		category = "NearOrgasmNoises"
	ElseIf Strength >= 45
		category = "PenetrativeGrunts"
	EndIf
	AudioUtil.PlayVoice(akActor, category, VoiceVolume(), VoiceGroup(akActor), MoanChannel(akActor), true)
EndFunction

; A moan while she expels, when the moans come from her own voice pack. The pack's own line
; for the moment if its slot has one, else its usual moan. Type 1 mild, 2 hard, 3 the expel
; fails: FHU_MoanMild, FHU_MoanHard, FHU_CumDenial, and for the mouth FHU_DeflateOral or
; FHU_DeflateOralFail. FHU's own files are never played here: a pack that replaced them by
; path (the "Custom" option of SLO VE voice packs, player only) names them in its slot.
Function PlayExpelMoan(Actor akActor, Int CumType, Int Type) Global
	If !akActor
		Return
	EndIf
	String category = "FHU_MoanMild"
	If CumType == 3
		category = "FHU_DeflateOral"
		If Type == 3
			category = "FHU_DeflateOralFail"
		EndIf
	ElseIf Type == 2
		category = "FHU_MoanHard"
	ElseIf Type == 3
		category = "FHU_CumDenial"
	EndIf
	If AudioUtil.PlayVoice(akActor, category, VoiceVolume(), VoiceGroup(akActor), MoanChannel(akActor), true) > 0
		Return
	EndIf
	If Type == 2
		PlayMoan(akActor, 90)
	Else
		PlayMoan(akActor, 50)
	EndIf
EndFunction

; One of FHU's own lines (the FHU_* categories of FHU_sounds.toml), in the volume group
; "fhu". The actor's voice pack first: a pack that ships the category plays it
; in her voice, and a gagged actor resolves her muffled gag slot. Then FHU's recording.
Function PlayLine(Actor akActor, String Category) Global
	If !akActor
		Return
	EndIf
	Float volume = VoiceVolume()
	If AudioUtil.PlayVoice(akActor, Category, volume, "fhu", MoanChannel(akActor), true) == 0
		AudioUtil.PlayVoiceFromSlot("FHU1", Category, akActor, volume, "fhu", MoanChannel(akActor), true)
	EndIf
EndFunction

; The category for a leak out of hole 1 (vaginal), 2 (anal) or 3 (oral)
String Function LeakCategory(Int CumType, Bool Heavy) Global
	If CumType == 3
		Return "FHU_LeakOral"
	EndIf
	String hole = "Vaginal"
	If CumType == 2
		hole = "Anal"
	EndIf
	If Heavy
		Return "FHU_Leak" + hole + "Heavy"
	EndIf
	Return "FHU_Leak" + hole + "Mild"
EndFunction

; The sound of the leak itself, no voice: on a channel of its own, so it plays together with
; whatever she moans. One that still plays goes on. Returns its handle, 0 = nothing plays:
; a folder without files is normal, and asked first because AudioUtil would warn about it.
Int Function PlayLeak(Actor akActor, Int CumType, Bool Heavy, Int Playing) Global
	If !akActor
		Return 0
	EndIf
	If Playing > 0 && AudioUtil.IsHandlePlaying(Playing)
		Return Playing
	EndIf
	String category = LeakCategory(CumType, Heavy)
	If AudioUtil.GetCategoryFileCount("FHU1", category) <= 0
		Return 0
	EndIf
	Return AudioUtil.PlayVoiceFromSlot("FHU1", category, akActor, LeakVolume(), "fhu_leak", "FHULeak" + akActor.GetFormID(), true)
EndFunction
