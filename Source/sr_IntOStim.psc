Scriptname sr_IntOStim Hidden
{What Fill Her Up asks OStim Standalone. The only script that calls into it: OStim is
optional, and nothing here runs unless sr_inflateConfig.OStimFaction was found.}

; Who is in this faction is in an OStim scene, player or NPC. OStim takes them out when
; the scene ends and when a game is loaded. None without OStim.
Faction Function SceneFaction() Global
	If SKSE.GetPluginVersion("OStim") == -1
		return None
	EndIf
	return Game.GetFormFromFile(0x000ECA, "OStim.esp") as Faction
EndFunction

; Everybody in a scene, by position. Empty once the scene is over.
Actor[] Function SceneActors(int threadId) Global
	return OThread.GetActors(threadId)
EndFunction

; Where donor comes when he climaxes in this scene, as seen by receiver (both are positions
; in the scene): 1 vaginal + 2 anal + 4 oral, 0 = not in her.
; In OStim's scene files the one who penetrates is the actor of vaginalsex and analsex, and
; the one who sucks is the actor of blowjob and deepthroating. Licking alone fills nobody.
int Function HolesFilled(String sceneId, int donor, int receiver) Global
	; a scene that says where the cum lands on her skin is a pull-out
	If OMetadata.FindAnyActionForActorCSV(sceneId, donor, "cumonbutt,cumonchest,cumonvulva,facial") != -1
		return 0
	EndIf
	int holes = 0
	If OMetadata.FindActionForActorAndTarget(sceneId, donor, receiver, "vaginalsex") != -1
		holes += 1
	EndIf
	If OMetadata.FindActionForActorAndTarget(sceneId, donor, receiver, "analsex") != -1
		holes += 2
	EndIf
	If OMetadata.FindAnyActionForActorAndTargetCSV(sceneId, receiver, donor, "blowjob,deepthroating") != -1
		holes += 4
	EndIf
	return holes
EndFunction
