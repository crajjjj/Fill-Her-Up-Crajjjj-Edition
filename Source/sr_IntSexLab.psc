Scriptname sr_IntSexLab Hidden
{What Fill Her Up asks SexLab. The only script that names a SexLab type: SexLab is optional,
and a script that names a type the game cannot find does not load at all. Nothing here runs
unless sr_inflateQuest.sexlab was found; that quest is the "api" every function takes.

Holes are 1 vaginal + 2 anal + 4 oral, as in sr_inflateQuest. Positions are SexLab's.}

; Everybody in a scene, by position
Actor[] Function SceneActors(Quest api, int threadId) Global
	return (api as SexLabFramework).HookActors(threadId)
EndFunction

; The holes the tags of the scene's animation name
int Function SceneHoles(Quest api, int threadId) Global
	sslBaseAnimation anim = (api as SexLabFramework).HookAnimation(threadId)
	int holes = 0
	If anim.hasTag("Vaginal")
		holes += 1
	EndIf
	If anim.hasTag("Anal")
		holes += 2
	EndIf
	If anim.hasTag("Oral") || anim.hasTag("Blowjob")
		holes += 4
	EndIf
	return holes
EndFunction

; Where donor comes when he climaxes now: the holes of the tags, less the ones the Hentairim
; labels of the running stage say he is not in. Animations without labels go by their tags.
int Function ClimaxHoles(Quest api, int threadId, Actor donor, sr_inflateQuest inflater) Global
	int holes = SceneHoles(api, threadId)
	SexLabFramework sexlab = api as SexLabFramework
	sslBaseAnimation anim = sexlab.HookAnimation(threadId)
	int stage = sexlab.GetController(threadId).Stage
	int pos = sr_HentairimUtils.GetActorPositionFromList(sexlab.HookActors(threadId), donor)

	String penetration = sr_HentairimUtils.PenetrationLabel(anim, stage, pos)
	String oral = sr_HentairimUtils.OralLabel(anim, stage, pos)
	String stimulation = sr_HentairimUtils.StimulationLabel(anim, stage, pos)
	String penis = sr_HentairimUtils.PenisActionLabel(anim, stage, pos)
	String ending = sr_HentairimUtils.EndingLabel(anim, stage, pos)
	String who = "SexLab: " + donor.GetLeveledActorBase().GetName() + " climaxed, position " + pos + ", stage " + stage + ", holes by tags " + holes

	If sr_HentairimUtils.isAnimationHentairimTaggedStrings(penetration, oral, stimulation, ending, penis)
		int inside = 0
		If sr_HentairimUtils.IsGivingVaginalPenetration(penis)
			inside += 1
		EndIf
		If sr_HentairimUtils.IsGivingAnalPenetration(penis)
			inside += 2
		EndIf
		If sr_HentairimUtils.IsGettingSuckedoff(penis)
			inside += 4
		EndIf
		holes = Math.LogicalAnd(holes, inside)
		inflater.log(who + ", by labels " + holes + " (penetration " + penetration + ", oral " + oral + ", stimulation " + stimulation + ", penis " + penis + ", ending " + ending + ")")
	Else
		inflater.log(who + ", no labels")
	EndIf
	return holes
EndFunction

; The scene's actors by position, None where the animation gives that position no cum effect:
; such a position takes nothing
Actor[] Function Receivers(Quest api, int threadId) Global
	SexLabFramework sexlab = api as SexLabFramework
	Actor[] actors = sexlab.HookActors(threadId)
	sslBaseAnimation anim = sexlab.HookAnimation(threadId)
	Actor[] takers = PapyrusUtil.ActorArray(actors.length)
	int i = actors.length
	while i > 0
		i -= 1
		If anim.GetCum(i) != -1
			takers[i] = actors[i]
		EndIf
	endwhile
	return takers
EndFunction

; A man or a creature is among them
bool Function HasMaleOrCreature(Quest api, Actor[] actors) Global
	SexLabFramework sexlab = api as SexLabFramework
	return sexlab.MaleCount(actors) > 0 || sexlab.CreatureCount(actors) > 0
EndFunction

; 0 male, 1 female, 2 and 3 creatures: what the player chose in SexLab, not only the body
int Function Gender(Quest api, Actor a) Global
	return (api as SexLabFramework).GetGender(a)
EndFunction

; SexLab's "Separate Orgasms". On P+ it is true when its climax type is SLSO.
bool Function SeparateOrgasms(Quest api) Global
	return (api as SexLabFramework).config.SeparateOrgasms
EndFunction

bool Function AllowsFFCum(Quest api) Global
	return (api as SexLabFramework).config.AllowFFCum
EndFunction

; SexLab P+ reports 2.x; classic SexLab 1.6x
bool Function IsPPlus() Global
	return StringUtil.Find(SexLabUtil.GetStringVer(), "2.") == 0
EndFunction

; SexLab's name for a creature race ("Wolves"), "" when it knows none
String Function CreatureKey(Race r) Global
	return sslCreatureAnimationSlots.GetRaceKey(r)
EndFunction

; The cum on her skin. hole: 1 vaginal, 2 anal, 3 oral, anything else all of them
Function AddCum(Quest api, Actor a, int hole) Global
	SexLabFramework sexlab = api as SexLabFramework
	If hole == 1
		sexlab.AddCum(a, true, false, false)
	ElseIf hole == 2
		sexlab.AddCum(a, false, false, true)
	ElseIf hole == 3
		sexlab.AddCum(a, false, true, false)
	Else
		sexlab.AddCum(a)
	EndIf
EndFunction
