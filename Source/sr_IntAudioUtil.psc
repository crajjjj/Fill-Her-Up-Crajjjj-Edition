Scriptname sr_IntAudioUtil Hidden
{Every moan and expelling recording of Fill Her Up, played by AudioUtil (required since
1.1.0; sr_inflateQuest.maintenance says so when it is not there).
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
	AudioUtil.PlayVoice(akActor, category, 1.0, VoiceGroup(akActor), MoanChannel(akActor), true)
EndFunction

; One of FHU's own lines (the FHU_* categories of FHU_sounds.toml), in the volume group
; "fhu" set there. The actor's voice pack first: a pack that ships the category plays it
; in her voice, and a gagged actor resolves her muffled gag slot. Then FHU's recording.
Function PlayLine(Actor akActor, String Category) Global
	If !akActor
		Return
	EndIf
	If AudioUtil.PlayVoice(akActor, Category, 1.0, "fhu", MoanChannel(akActor), true) == 0
		AudioUtil.PlayVoiceFromSlot("FHU1", Category, akActor, 1.0, "fhu", MoanChannel(akActor), true)
	EndIf
EndFunction
