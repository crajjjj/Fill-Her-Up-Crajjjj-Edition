Scriptname sr_inflateQuest extends Quest

import StorageUtil

sr_inflateConfig Property config auto
sr_infDeflateAbility Property defAlias Auto
sr_inflateMessages Property dialogue auto 
sr_infEventManager Property eventManager auto
sr_infPlayer Property infplayer auto
 
Quest Property sr_inflateExternalEventManager Auto
GlobalVariable Property sr_debug auto
Keyword Property sr_WhyWontYouDispel Auto
Spell Property sr_inflateBurstSpell Auto 
LeveledItem Property TongueLVL Auto
Armor TongueA
Armor Property Tongue Auto
Armor Property sr_linga1armor Auto
Armor Property sr_linga2armor Auto
Armor Property sr_linga3armor Auto
Armor Property sr_linga4armor Auto
Armor Property sr_linga5armor Auto
Armor Property sr_linga6armor Auto
Armor Property sr_linga7armor Auto
Armor Property sr_linga8armor Auto
Armor Property sr_linga9armor Auto
Armor Property sr_linga10armor Auto
GlobalVariable Property sr_TongueEffect Auto
GlobalVariable Property sr_OnEventSpermPlayer Auto
GlobalVariable Property sr_OnEventSpermNPC Auto
GlobalVariable Property sr_Cumvariation Auto
GlobalVariable Property sr_MoanSound Auto
GlobalVariable Property sr_SexlabMoanSound Auto

Armor Property sr_VagLeak Auto
Armor Property sr_vagLeakBeast Auto
Armor Property sr_vagLeakRotten Auto
Armor Property sr_analLeakGreen Auto
Armor Property sr_AnalLeak Auto
Armor Property sr_analLeakBeast Auto
Armor Property sr_analLeakRotten Auto
Armor Property sr_vagLeakGreen Auto
Armor Property sr_OralLeak Auto
Armor Property sr_OralLeakBeast Auto
Armor Property sr_OralLeakGreen Auto
Armor Property sr_OralLeakRotten Auto

Armor Property sr_ThickCum Auto
Armor Property sr_ThickCumGreen Auto

Armor Property sr_ChaurusEggs Auto
Armor Property sr_ChaurusLarvaeEggs Auto
Armor Property sr_SpiderEggs Auto
Armor Property sr_SprigganSlug Auto
Armor Property sr_AtronachStones Auto
Armor Property sr_AshHopperEggs Auto

GlobalVariable Property sr_plugged Auto ; for detecting when the player is plugged from dialogue without making DDa a hard requirement. Not always in sync but should be good enough
GlobalVariable Property sr_CumEffectsEnabled Auto
GlobalVariable Property sr_OnEventNoDeflation Auto
GlobalVariable Property sr_OnEventAbsorbSperm Auto
GlobalVariable Property sr_OnEventAbsorbSpermOral Auto
GlobalVariable Property sr_SendingSpermDataChance Auto
GlobalVariable Property sr_SendingSpermDataCriterion Auto

GlobalVariable Property SRSlotMask Auto ; not read since 3.0.3, like the next one
GlobalVariable Property SRSlotMaskB Auto
Armor[] wornforms


Faction Property sr_Impregnated Auto
Faction Property sr_Impregnatedanal Auto
Faction Property sr_DARAnimatingType Auto
Faction Property inflaterAnimatingFaction Auto
Faction Property inflateFaction Auto
Faction Property SR_InflateOralFaction Auto
Spell Property encumber05 Auto
Spell Property encumber10 Auto
Spell Property encumber15 Auto
Spell Property encumber20 Auto
Spell Property encumber25 Auto

Spell Property sr_expelcumspell Auto
; SexLab's quest and its animating faction, None without SexLab (FindSexLab). Only
; sr_IntSexLab knows the quest as what it is.
Quest Property sexlab auto
Faction Property slAnimatingFaction auto

Package Property stayStillPackage auto

GlobalVariable Property GameDaysPassed auto
bool zad = false
Keyword Property zad_DeviousGag auto 
Keyword Property zad_PermitOral auto 

Keyword Property zad_DeviousPlugAnal auto 
Keyword Property zad_DeviousPlugVaginal auto 
Keyword Property zad_DeviousBelt auto 
Keyword Property zad_PermitAnal auto 

; Filled in the plugin, unused since PourFX leaves the puddles
ImpactDataSet Property SFU_CumImpactDataSet Auto
ImpactDataSet Property SFU_CumMidImpactDataSet Auto
ImpactDataSet Property SFU_CumHighImpactDataSet Auto

;Actor[] Property Injector Auto ; deprecated
;Actor[] Property InjectorPlayer Auto ; deprecated
formlist Property sr_InjectorFormlist auto
Actor Property Player Auto
;Actor DeflateActor
Static Property xMarker Auto
;Spell Property puddleSpell Auto

Keyword Property SLA_AnalPlug Auto
Keyword Property SLA_AnalPlugBeads Auto
Keyword Property SLA_AnalPlugTail Auto
Keyword Property SLA_VaginalBeads Auto

;int property Tongueri auto
;int property cumtypei auto

sr_inflateThread[] Property threads auto
Actor[] busyActors ; by thread index: whom each thread is working on, see ClaimActor

;Bool TongueOut

GlobalVariable Property sr_CumMultiplier Auto
GlobalVariable Property sr_SLIF Auto ; not used any more; filled in the plugin, so it stays declared
float Property cumMult hidden
	float Function Get()
		return sr_CumMultiplier.GetValue()
	EndFunction
	
	Function Set(float val)
		sr_CumMultiplier.SetValue(val)
	EndFunction
EndProperty

float Property BURST_MULT = 1.2 autoreadonly hidden

String Property EXPEL_SWITCH = "sr.inflater.expel.switch" autoreadonly hidden;Do we need this?

String Property ORIGINAL_SCALE = "sr.inflater.scale.original" autoreadonly hidden
String Property INFLATION_AMOUNT = "sr.inflater.amount" autoreadonly hidden
String Property INFLATED_ACTORS = "sr.inflater.Actors" autoreadonly hidden

String Property LAST_TIME_VAG = "sr.inflater.time.vaginal" autoreadonly hidden 
String Property LAST_TIME_ANAL = "sr.inflater.time.anal" autoreadonly hidden
String Property LAST_TIME_ORAL = "sr.inflater.time.oral" autoreadonly hidden

String Property CUM_VAGINAL = "sr.inflater.cum.vaginal" autoreadonly hidden
String Property CUM_ANAL = "sr.inflater.cum.anal" autoreadonly hidden
String Property CUM_ORAL = "sr.inflater.cum.oral" autoreadonly hidden

; oral cum that overflowed the oral pool this scene and could not be swallowed -
; pushed down into the anal pool at scene end (FHUSexlabEnd).
String Property ORAL_OVERFLOW = "sr.inflater.oraloverflow" autoreadonly hidden

String Property CUM_LUMP_VAGINAL = "sr.inflater.lump.vaginal" autoreadonly hidden

; The belly: one value on SLIF NG's canonical key for all of it, resolved per actor
; through the body profile (3BA, BHUNP, UBE each pick their own sliders). FHU's old
; slider value was amount/10; the 3BA profile maps a deviation d to d/7.5 of the same
; slider, so 0.75 keeps the look on 3BA and lets other bodies apply their correction.
String Property SLIF_MOD = "Fill Her Up" autoreadonly hidden
String Property SLIF_BELLY = "slif_belly" autoreadonly hidden
float Property SLIF_UNIT = 0.75 autoreadonly hidden
; how long a change without a time of its own takes, and how often the expel key sends one
float Property BELLY_SECONDS = 1.0 autoreadonly hidden
bool hasNative ; FillHerUp.dll is loaded and matches these scripts; set in maintenance
String Property ANIMATING = "sr.inflater.animating" autoreadonly hidden
String Property ANIMATE_NUM = "sr.inflater.animate.num" autoreadonly hidden
String Property ANIMATING_SPERMTYPE = "sr.inflater.animating.spermtype" autoreadonly hidden
String Property CHEST_ARMOR = "sr.inflater.armor.chest" autoreadonly hidden
String Property COVER_PIECE = "sr.inflater.armor.cover" autoreadonly hidden

String Property RACE_CUM_AMOUNT = "sr.inflater.race.cum.amount" autoreadonly hidden
String Property CREATURERACE_CUM_AMOUNT = "sr.inflater.creaturerace.cum.amount" autoreadonly hidden
String property RACE_CUM_EFFECTS = "sr.inflater.race.cum.effects" autoreadonly hidden
String property CREATURERACE_CUM_EFFECTS = "sr.inflater.Creaturerace.cum.effects" autoreadonly hidden

String Property START_INFLATION = "sr.inflater.start" autoreadonly hidden
String Property START_ABSORPTION = "sr.inflater.absorb" autoreadonly hidden
String Property LEAK_UNEQUIP_LIST = "sr.inflater.leak.unequip.list" autoreadonly hidden
String Property LEAK_UNEQUIP_AT = "sr.inflater.leak.unequip.at" autoreadonly hidden
; Leaks drawn by Accurate Penetration: the hole one runs from now (1, 2 or 3; 0 = none)
String Property PPA_LEAK = "sr.inflater.ppa.leak" autoreadonly hidden
; its volume for PPA_ML millilitres of a pool: 22.5 ml, what most races add, is one
; ejaculation there
float Property PPA_VOLUME = 3.0 autoreadonly hidden
float Property PPA_ML = 30.0 autoreadonly hidden
float Property PPA_MAX_VOLUME = 5.0 autoreadonly hidden ; the most in one go, a burst included
float Property PPA_GUSH = 0.3 autoreadonly hidden ; what every leak starts with
; still undressed for one that runs on after the animation: its hole (1, 2 or 3; 0 = no)
String Property PPA_BARE = "sr.inflater.ppa.bare" autoreadonly hidden
float Property PPA_BARE_SECONDS = 10.0 autoreadonly hidden ; and the longest she stays so
; what that hole held at OnUpdate's last look
String Property PPA_BARE_HELD = "sr.inflater.ppa.bare.held" autoreadonly hidden
; A hole that lets out loses about a seventh of what it holds every second. One that still has
; more than this share of it a second later lets nothing out: its opening was not found
float Property PPA_STUCK = 0.97 autoreadonly hidden
float Property PPA_EMPTY = 0.1 autoreadonly hidden ; a hole with this little in it has run out
; Her weapon before an idle holds her (see SheatheForIdle): looks of 0.2 s it gets to go away
int Property WEAPON_TRIES = 15 autoreadonly hidden
; Leaks poured by PourFX: the hole one runs from now (1, 2 or 3; 0 = none)
String Property POUR_LEAK = "sr.inflater.pour.leak" autoreadonly hidden
; It comes in spurts. The first is the strongest, more so the fuller she is: millilitres a
; second when nearly empty, and what is added to that at a full belly
float Property POUR_SPURT = 20.0 autoreadonly hidden
float Property POUR_SPURT_FULL = 30.0 autoreadonly hidden
; The leak other mods were told of (FHU_LeakStart): its hole (1, 2 or 3; 0 = none)
String Property LEAK_TOLD = "sr.inflater.leak.told" autoreadonly hidden
String Property LEAK_SOUND = "sr.inflater.leak.sound" autoreadonly hidden ; the handle of its sound
; The opening a leak makes (see OpenHole): our NiOverride key, who has one (pruned when it closes),
; and the morph value at a full pool
String Property HOLE_KEY = "Fill Her Up Leak" autoreadonly hidden
String Property HOLE_LIST = "sr.inflater.holes.open" autoreadonly hidden
float Property HOLE_OPEN_MAX = 0.6 autoreadonly hidden
; UBE's sliders open wider than 3BA's at the same value. Rendered on built bodies, 3BA's
; Labiaspread + VaginaHole at 1.0 match Vagina_spread at about 0.6, and AnalLoose_v2 at 1.0
; matches AnusSpread at about 0.8. Apropos 1.0025 scales its wear and tear the same way.
float Property UBE_VAGINA_SCALE = 0.6 autoreadonly hidden
float Property UBE_ANUS_SCALE = 0.8 autoreadonly hidden
String Property IMPREGNATED_AT_VAG = "sr.inflater.impregnated.vaginal" autoreadonly hidden
String Property IMPREGNATED_AT_ANAL = "sr.inflater.impregnated.anal" autoreadonly hidden
String Property LARVA_STEP_AT = "sr.inflater.larva.step.at" autoreadonly hidden
String Property LARVAE_GROWN = "sr.inflater.larvae.grown" autoreadonly hidden

; chaurus-type eggs (Impregnation Events): game hours before they hatch, then per
; game hour the fill the larvae add and the % chance they stir (rub)
float Property EGG_GESTATION_HOURS = 5.0 autoreadonly hidden
float Property LARVA_GROWTH = 0.5 autoreadonly hidden
int Property LARVA_STIR_CHANCE = 30 autoreadonly hidden

int property VAGINAL		= 0x01 autoreadonly hidden
int property ANAL		= 0x02 autoreadonly hidden
int property ORAL		= 0x04 autoreadonly hidden

GlobalVariable Property sr_EstrusChaurus auto
GlobalVariable Property sr_Fertility auto
GlobalVariable Property sr_BeeingFemale auto

Idle property BaboStomachRubbing auto
Idle property BaboSpermExpelPanting auto
Idle property BaboSpermExpelRefuse auto
Idle property BaboSpermAnusExpelFail auto
Idle property BaboSpermExpel auto
Idle property BaboSpermOut01Start auto
Idle property BaboSpermOut02Start auto
Idle property BaboSpermOut03Start auto
Idle property BaboSpermOut04Start auto

Idle property BaboSpermOralOut auto
Idle property BaboSpermOral01Start auto
Idle property BaboSpermOral01Loop auto
Idle property BaboSpermOral01End auto

Idle property BaboSpermAnalOut01Start auto
Idle property BaboSpermAnalOut02Start auto
Idle property BaboSpermAnalOut03Start auto
Idle property BaboSpermAnalOut04Start auto

Idle property BaboSpermAnalOut01End auto
Idle property BaboSpermAnalOut02End auto
Idle property BaboSpermAnalOut03End auto
Idle property BaboSpermAnalOut04End auto


Idle property BaboSpermOut01Loop auto
Idle property BaboSpermOut02Loop auto
Idle property BaboSpermOut03Loop auto
Idle property BaboSpermOut04Loop auto

Idle property BaboSpermOut01End auto
Idle property BaboSpermOut02End auto
Idle property BaboSpermOut03End auto
Idle property BaboSpermOut04End auto

Idle[] BaboAnimsStart
Idle[] BaboAnimsEnd

Idle[] BaboAnimsOral
Idle[] BaboAnimsOralStart 
Idle[] BaboAnimsOralEnd 

Idle[] BaboAnimsAnusStart
Idle[] BaboAnimsAnusEnd

;int animnum
;int MoanType
bool dhlpSuspend ; true while a mod has requested dhlp-Suspend. Bool (not a counter) so any resume self-heals - a counter could lock forever on an unmatched suspend
bool initialized = false

Race Property ChaurusRace Auto
Race Property ChaurusReaperRace Auto
Race Property DLC1_BF_ChaurusRace Auto
Race Property DLC1ChaurusHunterRace Auto

Race Property FrostbiteSpiderRace Auto
Race Property FrostbiteSpiderRaceGiant Auto
Race Property FrostbiteSpiderRaceLarge Auto
Race Property DLC2ExpSpiderBaseRace Auto
Race Property DLC2ExpSpiderPackmuleRace Auto
;int Property spermtype Auto ; deprecated
;Bool AnalDeflation

; The ten below are not played any more (AudioUtil plays the same recordings, see
; FHU_sounds.toml); they are filled in the plugin, so they stay declared.
Sound Property sr_FHUMoanMildMarker  Auto  
Sound Property sr_FHUMoanHardMarker  Auto  
Sound Property sr_FHUMoanDenialMarker  Auto  
Sound Property sr_FHUCumDeflationOralMarker  Auto  
Sound Property sr_FHUCumDeflationVaginalHardMarker  Auto  
Sound Property sr_FHUCumDeflationVaginalMildMarker  Auto  
Sound Property sr_FHUCumDeflationOralFailMarker  Auto  
Sound Property sr_FHUCumDeflationOralAfterMarker  Auto  
Sound Property sr_FHUCumDeflationAnalMildMarker  Auto  
Sound Property sr_FHUCumDeflationAnalHardMarker  Auto  

Keyword Property ActorTypeNPC Auto
formlist property sr_CreatureRaceList auto

race property sr_DeathwormRace auto
race property sr_MimicRace auto

Bool Property bPlayerImpregnated auto hidden
Bool Property bPlayerImpregnatedAnal auto hidden

Bool Property bDeflateAnimation auto hidden
MagicEffect Property sr_ExpelCumMGEF Auto

Sound Property sr_FHUEggCrackingMarker Auto
Sound Property sr_FHUStomachRumblingMarker Auto

Referencealias[] property PregnantActors auto

Actor[] currentActors
int currentType = 0
Bool Property RubAnimation Auto hidden

Actor Property TempActor Auto Hidden
Function BaboAnimsSet()

BaboAnimsOral = new idle[1]
BaboAnimsOralStart = new idle[1]
BaboAnimsOralEnd = new idle[1]

BaboAnimsAnusStart = new idle[4]
BaboAnimsAnusEnd = new idle[4]

BaboAnimsStart = new idle[4]
BaboAnimsEnd = new idle[4]

BaboAnimsOral[0] = BaboSpermOralOut

BaboAnimsOralStart[0] = BaboSpermOral01Start

BaboAnimsOralEnd[0] = BaboSpermOral01End

BaboAnimsStart[0] = BaboSpermOut01Start
BaboAnimsStart[1] = BaboSpermOut02Start
BaboAnimsStart[2] = BaboSpermOut03Start
BaboAnimsStart[3] = BaboSpermOut04Start

BaboAnimsEnd[0] = BaboSpermOut01End
BaboAnimsEnd[1] = BaboSpermOut02End
BaboAnimsEnd[2] = BaboSpermOut03End
BaboAnimsEnd[3] = BaboSpermOut04End

BaboAnimsAnusStart[0] = BaboSpermAnalOut01Start
BaboAnimsAnusStart[1] = BaboSpermAnalOut02Start
BaboAnimsAnusStart[2] = BaboSpermAnalOut03Start
BaboAnimsAnusStart[3] = BaboSpermAnalOut04Start

BaboAnimsAnusEnd[0] = BaboSpermAnalOut01End
BaboAnimsAnusEnd[1] = BaboSpermAnalOut02End
BaboAnimsAnusEnd[2] = BaboSpermAnalOut03End
BaboAnimsAnusEnd[3] = BaboSpermAnalOut04End


EndFunction

Function EggHatchEffect(actor akactor)
	if !akactor.isinfaction(inflaterAnimatingFaction) && Game.IsMovementControlsEnabled() && RubAnimation 
		TryPlayIdle(akactor,BaboStomachRubbing)
	endif
	sr_FHUEggCrackingMarker.play(akactor)
	notify("$FHU_IMPREGNATION_MESSAGES")
EndFunction

Function RubStomach(actor akactor)
	if !akactor.isinfaction(inflaterAnimatingFaction) && Game.IsMovementControlsEnabled() && RubAnimation
		TryPlayIdle(akactor,BaboStomachRubbing)
	endif
	sr_FHUStomachRumblingMarker.play(akactor)
	notify("$FHU_STOMACHRUMBLE_MESSAGES")
EndFunction

Faction Function EggFaction(int type)
	If type == 2
		return sr_Impregnatedanal
	EndIf
	return sr_Impregnated
EndFunction

String Function EggClockKey(int type)
	If type == 2
		return IMPREGNATED_AT_ANAL
	EndIf
	return IMPREGNATED_AT_VAG
EndFunction

; eggs laid in this hole (type 1 vaginal, 2 anal): starts the gestation clock
Function Impregnate(Actor a, int type)
	a.AddToFaction(EggFaction(type))
	SetFloatValue(a, EggClockKey(type), Utility.GetCurrentGameTime())
	If a == player
		If type == 2
			bPlayerImpregnatedAnal = true
		Else
			bPlayerImpregnated = true
		EndIf
	EndIf
EndFunction

; the hole drained, so the eggs/larvae left with it; a later chaurus fill starts
; a fresh gestation instead of resuming this one
Function EndImpregnation(Actor a, int type)
	a.RemoveFromFaction(EggFaction(type))
	UnsetFloatValue(a, EggClockKey(type))
	If a == player
		If type == 2
			bPlayerImpregnatedAnal = false
		Else
			bPlayerImpregnated = false
		EndIf
	EndIf
	If !a.IsInFaction(sr_Impregnated) && !a.IsInFaction(sr_Impregnatedanal)
		UnsetFloatValue(a, LARVA_STEP_AT)
		UnsetIntValue(a, LARVAE_GROWN)
	EndIf
EndFunction

; true while a chaurus-type partner (race index 4-6) is in the hole's partner list
bool Function HasEggLayer(Actor a, int type)
	int n
	If type == 2
		n = FormListCount(a, "sr.inflater.analinjector")
	ElseIf a == player
		n = sr_InjectorFormlist.GetSize()
	Else
		n = FormListCount(a, "sr.inflater.injector")
	EndIf
	Actor injector
	int raceIndex
	While n > 0
		n -= 1
		If type == 2
			injector = FormListGet(a, "sr.inflater.analinjector", n) as Actor
		ElseIf a == player
			injector = sr_InjectorFormlist.GetAt(n) as Actor
		Else
			injector = FormListGet(a, "sr.inflater.injector", n) as Actor
		EndIf
		raceIndex = GetCreatureRaceint(injector)
		If raceIndex >= 4 && raceIndex <= 6
			return true
		EndIf
	EndWhile
	return false
EndFunction

; one Impregnation Events check (event manager): eggs hatch EGG_GESTATION_HOURS after
; being laid; hatched larvae get one step per game hour whatever the event interval,
; shared by both holes so two growths never race for the same room: a chance to
; stir, and growth until the belly first reaches the normal max (never a burst)
Function EggCheck(Actor a)
	bool vagHatched = EggHoleCheck(a, 1)
	bool analHatched = EggHoleCheck(a, 2)
	If !vagHatched && !analHatched
		return
	EndIf
	float now = Utility.GetCurrentGameTime()
	If (now - GetFloatValue(a, LARVA_STEP_AT)) * 24.0 < 1.0
		return
	EndIf
	SetFloatValue(a, LARVA_STEP_AT, now)

	If Utility.RandomInt(0, 99) < LARVA_STIR_CHANCE
		; before the growth: its thread takes the animating faction RubStomach checks
		RubStomach(a)
	EndIf
	If GetIntValue(a, LARVAE_GROWN) != 0
		return
	EndIf
	; 0.01 short of the max: Inflate() sums the pools in another order and bursts
	; on a strict >, so landing exactly on the max could round over it
	float room = config.maxInflation - GetTotalCum(a) - GetOralCum(a) - 0.01
	If room <= LARVA_GROWTH
		; full size: growing on would refill every deflation and reset the hole's
		; timer, so the larvae would never leave
		SetIntValue(a, LARVAE_GROWN, 1)
	EndIf
	If room > 0.05
		If room > LARVA_GROWTH
			room = LARVA_GROWTH
		EndIf
		int type = 1
		If !vagHatched
			type = 2
		EndIf
		If a.IsInFaction(EggFaction(type)) ; not drained since EggHoleCheck
			; never waits for a busy actor: by then the room could be gone
			If QueueJob(a, true, type, room, 0.2, "", 0, false, 0, -1.0) >= 0
				InflateQueued()
			EndIf
		EndIf
	EndIf
EndFunction

; EggCheck for one filled, impregnated hole; true when it holds hatched larvae
bool Function EggHoleCheck(Actor a, int type)
	Faction eggFaction = EggFaction(type)
	If !a.IsInFaction(eggFaction)
		return false
	EndIf
	If type == 2
		If GetAnalCum(a) <= 0.0
			return false
		EndIf
	ElseIf GetVaginalCum(a) <= 0.0
		return false
	EndIf
	If !HasEggLayer(a, type)
		; the egg layer left the list, e.g. a save from before 1.0.4 that kept the
		; anal eggs after that hole drained: there are no eggs to hatch
		EndImpregnation(a, type)
		return false
	EndIf
	If a.GetFactionRank(eggFaction) >= 1
		return true
	EndIf
	float laidAt = GetFloatValue(a, EggClockKey(type))
	float now = Utility.GetCurrentGameTime()
	If laidAt <= 0.0
		; impregnated before the clock existed: gestation starts now
		SetFloatValue(a, EggClockKey(type), now)
	ElseIf (now - laidAt) * 24.0 >= EGG_GESTATION_HOURS && a.IsInFaction(eggFaction)
		a.SetFactionRank(eggFaction, 1) ; hatched
		EggHatchEffect(a)
	EndIf
	return false
EndFunction

float Function GetVersion()
	return 2.03
EndFunction

String Function GetVersionString()
	return "2.03"
EndFunction

Event OnInit()
	If(!initialized)
		initialized = true
		maintenance()
	EndIf
EndEvent

Function VersionUpdate()
	If Game.GetModByName("Devious Devices - Assets.esm") != 255
		zad = true
		zad_DeviousGag		= Game.GetFormFromFile(0x00007EB8, "Devious Devices - Assets.esm") as Keyword
		zad_PermitOral		= Game.GetFormFromFile(0x0000FAC9, "Devious Devices - Assets.esm") as Keyword
		
		zad_DeviousPlugAnal		= Game.GetFormFromFile(0x0001DD7D, "Devious Devices - Assets.esm") as Keyword
		zad_DeviousPlugVaginal	= Game.GetFormFromFile(0x0001DD7C, "Devious Devices - Assets.esm") as Keyword
		zad_DeviousBelt			= Game.GetFormFromFile(0x00003330, "Devious Devices - Assets.esm") as Keyword
		zad_PermitAnal			= Game.GetFormFromFile(0x0000FACA, "Devious Devices - Assets.esm") as Keyword
	EndIf
	SetIntValue(Player, "CI_CumInflation_ON", 1)
	eventManager.StartEvents()
EndFunction

Function maintenance()
	String previousState = GetState()
	GoToState("maintenance")

	RegisterForModEvent("dhlp-Suspend", "OnDhlpSuspend" )
	RegisterForModEvent("dhlp-Resume", "OnDhlpResume" )
	RegisterForModEvent("FHU_DebugSetPool", "OnDebugSetPool")
	; a suspend whose resume never came (scene interrupted, then saved) would
	; otherwise hold auto-deflation for the rest of the save
	dhlpSuspend = false
	hasNative = FHUNative.IsLoaded()
	Require(hasNative, "FillHerUp.dll is not loaded. Nothing fills or drains until it is.")
	Require(SKSE.GetPluginVersion("SLIFNG") != -1, "SLIF NG is not installed. No belly grows without it.")
	Require(SKSE.GetPluginVersion("AudioUtil") != -1, "AudioUtil is not installed. There are no moans without it.")
	FindSexLab()
	Require(sexlab != None || sr_IntOStim.SceneFaction() != None, "Neither SexLab nor OStim is installed. No scene fills anybody.")

	RegisterSexLabEvents()
	BaboAnimsSet()
	eventManager.Maintenance()
	(sr_inflateExternalEventManager as sr_inflateExternalEventController).RegisterModEvent()
	defAlias.Maintenance()
	RemoveCreampieItems()
	CloseAllHoles()
	bDeflateAnimation = false
	If hasNative
		StartEngine()
	EndIf
	CheckThreads()

	If previousState != "maintenance"
		GoToState(previousState)
	Else
		GoToState("")
	EndIf
	If FormListCount(self, LEAK_UNEQUIP_LIST) > 0
		RegisterForSingleUpdate(1.0) ; somebody still has to be dressed
	EndIf
	; a fill that landed while this ran could not start the hourly monitor
	If GetState() == "" && (FormListCount(self, INFLATED_ACTORS) > 0 || RelistActors())
		GoToState("MonitoringInflation")
	EndIf
EndFunction

; SexLab and SexLab Aroused, looked up on every load: both are optional, may come or go
; between two saves, and a save keeps what was found before
Function FindSexLab()
	Quest api = None
	Faction inScene = None
	If Game.GetModByName("SexLab.esm") != 255
		api = Game.GetFormFromFile(0x000D62, "SexLab.esm") as Quest
		inScene = Game.GetFormFromFile(0x00E50F, "SexLab.esm") as Faction
	EndIf
	sexlab = api
	slAnimatingFaction = inScene
	If !SLA_AnalPlug ; the OStim-only plugin does not name SexLab Aroused's keywords
		SLA_AnalPlug = Keyword.GetKeyword("SLA_AnalPlug")
		SLA_AnalPlugBeads = Keyword.GetKeyword("SLA_AnalPlugBeads")
		SLA_AnalPlugTail = Keyword.GetKeyword("SLA_AnalPlugTail")
		SLA_VaginalBeads = Keyword.GetKeyword("SLA_VaginalBeads")
	EndIf
EndFunction

; What FHU cannot do its work without. Said on every load, because nothing else shows it:
; a call into a mod that is not there only leaves a line in the Papyrus log.
Function Require(bool there, String loss)
	If there
		return
	EndIf
	warn(loss)
	If config.enabled
		Debug.Notification("Fill Her Up: " + loss)
	EndIf
EndFunction

; FHU listens to SexLab and OStim only while it is enabled. Called on every load and when the
; Enabled setting changes, so switching the mod on takes effect at once.
Function RegisterSexLabEvents()
	if config.enabled
		If sexlab
			RegisterForModEvent("HookOrgasmStart", "Orgasm")
			RegisterForModEvent("HookAnimationEnd", "FHUSexlabEnd")
			RegisterForModEvent("SexLabOrgasmSeparate", "OrgasmSeparate")
		EndIf
		If config.OStimFaction
			RegisterForModEvent("ostim_actor_orgasm", "OStimOrgasm")
		EndIf
	else
		UnregisterForModEvent("HookOrgasmStart")
		UnregisterForModEvent("HookAnimationEnd")
		UnregisterForModEvent("SexLabOrgasmSeparate")
		UnregisterForModEvent("ostim_actor_orgasm")
	endif
EndFunction

;dhlp event handlers - pause our background auto-deflation while another mod
;has requested a suspend. We only listen; we never emit dhlp events ourselves.
Event OnDhlpSuspend( string eventName, string strArg, float numArg, Form sender )
	dhlpSuspend = True
EndEvent
Event OnDhlpResume( string eventName, string strArg, float numArg, Form sender )
	dhlpSuspend = False
EndEvent

event EggHatch()

Endevent

event FHUSexlabEnd(int tid, bool HasPlayer)
	If !sexlab
		return
	EndIf
	Actor[] actors = sr_IntSexLab.SceneActors(sexlab, tid)
	int holes = sr_IntSexLab.SceneHoles(sexlab, tid)

	If actors.length == 0
		log("Fill her up sex end: no actors, aborting")
		return
	EndIf
	Actor Victim = actors[0]
	actor Male = none
	If actors.length > 1
		Male = actors[1]
	EndIf
	log("Fill her up sex end")
	int iinjector = 0
	String injectorstring = ""
	if Math.LogicalAnd(holes, VAGINAL) != 0;Do I need both vaginal and anal case?
		injectorstring = "sr.inflater.injector"
		iinjector = 1
	elseif Math.LogicalAnd(holes, ANAL) != 0
		injectorstring = "sr.inflater.analinjector"
		iinjector = 2
	endif
	
	
	If iinjector
		if HasPlayer
			int i = actors.length
			while i > 1
				i -= 1
				int raceintkey = GetCreatureRaceint(actors[i])
				if iinjector == 1;vaginal
					sr_InjectorFormlist.addform(actors[i])
					; only when the fill landed: eggs in an empty hole (belt, pool
					; off) never drain away and would hatch in a later human fill
					if raceintkey >= 4 && raceintkey <= 6 && Victim == Player && GetVaginalCum(Player) > 0.0
						if AddImpregnatedFaction(Player)
							RemoveSpermFromActor(player, 1, "Chaurus", false)
						endif
					endif
				else;anal
					FormListAdd(Victim, injectorstring, actors[i])
					if raceintkey >= 4 && raceintkey <= 6 && Victim == Player && GetAnalCum(Player) > 0.0
						if AddImpregnatedAnalFaction(Player)
							RemoveSpermFromActor(player, 2, "Chaurus", false)
						endif
					endif
				endif
			endwhile
		else
			Actor[] injectorArray = new Actor[4]
			int i = 0
			while i < 4
				if i < (actors.length - 1)
					injectorArray[i] = actors[i + 1]
				endif
				i += 1
			endwhile
			FormListClear(Victim, injectorstring)
			i = 0
			while i < 4
				;WIP if chaurus, send event for NPC
				If injectorArray[i]
					FormListAdd(Victim, injectorstring, injectorArray[i])
				EndIf
				i += 1
			endwhile
			If Male
				Debug.Notification(victim.GetLeveledActorBase().GetName() + " (NPC) took sperm from " + Male.GetLeveledActorBase().GetName())
			EndIf
		endif
	else
		log("No vaginal or anal fail")
	endif

	; resolve any oral cum that overflowed the oral pool during this scene
	int ov = actors.length
	while ov > 0
		ov -= 1
		If actors[ov]
			HandleOralOverflow(actors[ov])
		EndIf
	endwhile
endevent

Event OrgasmSeparate(Form ActorRef, Int Thread)
	; SeparateOrgasms is the single switch for which orgasm system is live (on p+ it is
	; iClimaxType==SLSO; on classic/SLSO it is the SexLab bool). When it is off, the
	; legacy HookOrgasmStart path handles the scene, so ignore stray separate-orgasm
	; events here to avoid double-counting (and the console spam some setups produce).
	If !sexlab || !sr_IntSexLab.SeparateOrgasms(sexlab)
		return
	EndIf
	actor akActor = ActorRef as actor
	If !akActor
		return
	EndIf

	Actor[] actors = sr_IntSexLab.SceneActors(sexlab, Thread)
	int pool = sr_IntSexLab.ClimaxHoles(sexlab, Thread, akActor, self)
	If pool == 0 || !HasCumSource(actors)
		return
	EndIf

	Actor[] cumSource = new Actor[1]
	cumSource[0] = akActor
	Actor[] receivers = sr_IntSexLab.Receivers(sexlab, Thread)
	int i = receivers.length
	while i > 0
		i -= 1
		If receivers[i] && receivers[i] != akActor
			QueueSceneFill(receivers[i], cumSource, pool)
		EndIf
	EndWhile
	InflateQueued()
EndEvent

; Somebody in the scene can leave cum: a man or a creature, or anybody when women count too
bool Function HasCumSource(Actor[] actors)
	return IsFFCumAllowed() || sr_IntSexLab.HasMaleOrCreature(sexlab, actors)
EndFunction

; One receiver of a scene, SexLab or OStim: queues what the sources leave in her, if the
; settings let her sex be filled. pool: the holes, VAGINAL + ANAL + ORAL. The caller starts
; the queue (InflateQueued) once everybody is in it. Returns whether her fill is in it.
bool Function QueueSceneFill(Actor a, Actor[] sources, int pool)
	int gender = SexOf(a)
	If !((gender == 1 && config.femaleEnabled) || (gender == 0 && config.maleEnabled))
		return false
	EndIf
	String callback = ""
	If a == player && sr_CumEffectsEnabled.GetValueInt() > 0
		dialogue.modMod(30)
		currentActors = sources
		currentType = pool
		RegisterForModEvent("fhu.playerInflated", "PlayerInflationDone")
		callback = "fhu.playerInflated"
	EndIf
	int tid = QueueActor(a, true, pool, GetCumAmountForActor(a, sources), 3.0, callback)
	If tid < 0
		warn("Inflaton slots full, skipping " + a.GetLeveledActorBase().GetName() + "!")
		return false
	EndIf
	log(a.GetLeveledActorBase().GetName() + ": fill queued as job " + tid + ".")
	return true
EndFunction

; Somebody in an OStim scene climaxed, player or NPC. The scene is the one he climaxes in:
; OStim changes to a climax animation first. There is nothing to do when the scene ends,
; because a fill outside SexLab resolves its oral overflow itself (sr_inflateThread).
Event OStimOrgasm(string eventName, string sceneId, float threadId, Form sender)
	Actor donor = sender as Actor
	If !donor
		return
	EndIf
	String donorName = donor.GetLeveledActorBase().GetName()
	If SexOf(donor) == 1 && !IsFFCumAllowed()
		log("OStim: " + donorName + " climaxed, not a cum source by the settings.")
		return
	EndIf
	Actor[] actors = sr_IntOStim.SceneActors(threadId as int)
	int pos = -1
	If actors && actors.length > 0
		pos = actors.Find(donor)
	EndIf
	If pos < 0
		log("OStim: " + donorName + " climaxed, but scene " + (threadId as int) + " is over already.")
		return
	EndIf

	Actor[] cumSource = new Actor[1]
	cumSource[0] = donor
	int filled = 0
	int holes
	int i = actors.length
	while i > 0
		i -= 1
		If i != pos && actors[i]
			holes = sr_IntOStim.HolesFilled(sceneId, pos, i)
			If holes != 0
				log("OStim: " + donorName + " came in " + actors[i].GetLeveledActorBase().GetName() + ", holes " + holes + ", scene " + sceneId)
				If QueueSceneFill(actors[i], cumSource, holes)
					filled += 1
					AddInjector(actors[i], holes, donor)
				EndIf
			EndIf
		EndIf
	EndWhile
	If filled > 0
		InflateQueued()
	Else
		log("OStim: " + donorName + " climaxed, nobody is filled, scene " + sceneId)
	EndIf
EndEvent

; Remembers who came in her, for the pregnancy mods and for how the leak looks. Oral has
; no such list.
Function AddInjector(Actor a, int holes, Actor donor)
	If Math.LogicalAnd(holes, VAGINAL) != 0
		If a == player
			sr_InjectorFormlist.AddForm(donor)
		Else
			FormListAdd(a, "sr.inflater.injector", donor, false)
		EndIf
	EndIf
	If Math.LogicalAnd(holes, ANAL) != 0
		FormListAdd(a, "sr.inflater.analinjector", donor, false)
	EndIf
EndFunction

bool Function SeparateOrgasmEventsAvailable()
	; Only SLSO's patched actor alias (classic SexLab) or SexLab p+ actually emit
	; the "SexLabOrgasmSeparate" mod event. Base SexLab's own "Separate Orgasms"
	; MCM toggle sends per-actor "SexLabOrgasm" instead - nothing sends
	; ...Separate there, so deferring to it would make FHU deaf to orgasms.
	If Game.GetModByName("SLSO.esp") != 255
		return true
	EndIf
	; Not SKSE.GetPluginVersion("SexLabUtil"): classic SexLab ships that DLL too, so
	; the test was true everywhere and classic + "Separate Orgasms" never inflated.
	return sr_IntSexLab.IsPPlus()
EndFunction

Event Orgasm(int thread, bool hasPlayer)
	; When separate orgasms are the active system AND something can actually emit
	; SexLabOrgasmSeparate (SLSO or p+), OrgasmSeparate handles each orgasm - the
	; legacy combined hook still fires in p+ SCENE/LEGACY climax modes (and via
	; SLSO's "always orgasm" options), so ignore it here to avoid inflating twice.
	; With base SexLab's own "Separate Orgasms" toggle this hook is the ONLY
	; signal we get, so it must be handled here.
	If !sexlab
		return
	EndIf
	If sr_IntSexLab.SeparateOrgasms(sexlab) && SeparateOrgasmEventsAvailable()
		log("Orgasm hook for thread " + thread + ": deferred to separate-orgasm events.")
		return
	EndIf
	log("Orgasm hook for thread " + thread + ": handling on the legacy path.")
	Actor[] actors = sr_IntSexLab.SceneActors(sexlab, thread)
	int pool = sr_IntSexLab.SceneHoles(sexlab, thread)
	If pool == 0 || !HasCumSource(actors)
		return
	EndIf
	logAndPrint(">> Everybody climaxed, holes " + pool)

	Actor[] receivers = sr_IntSexLab.Receivers(sexlab, thread)
	int i = receivers.length
	while i > 0
		i -= 1
		If receivers[i]
			QueueSceneFill(receivers[i], actors, pool)
		EndIf
	EndWhile
	InflateQueued()
EndEvent

bool Function UpdateFHUmoan(ObjectReference aksource, int cumType)
	Actor DeflateActor = aksource as Actor
	If !DeflateActor
		return false
	EndIf
	MfgConsoleFuncExt.ResetMfg(DeflateActor)
	EmotionWhenLeakage(DeflateActor)
	bool needUpdate = false
	if DeflateActor.isinfaction(inflaterAnimatingFaction)
		needUpdate = true ; the leak sound goes on by itself: KeepLeakSound
		if cumType < 3
			if HeldInflationPercentage(DeflateActor) < 50
				FHUmoanSoundEffect(aksource, 1, cumType)
			else
				FHUmoanSoundEffect(aksource, 2, cumType)
			endif
			MouthOpen(DeflateActor, 0)
		elseif cumType == 3
			MouthOpen(DeflateActor, 0)
			if HeldOralPercentage(DeflateActor) < 0.5 ; a share, 0 to 1
				FHUmoanSoundEffect(aksource, 1, cumType)
			else
				FHUmoanSoundEffect(aksource, 2, cumType)
			endif
		endif
	else
		FHUmoanSoundAfterEffect(aksource, 0, cumType)
		MouthOpen(DeflateActor, 5)
	endif
	return needUpdate
EndFunction

Function FHUmoanSoundEffect(ObjectReference aksource, int type, int CumType); looping
{type 1 = mild, type 2 = hard, type 3 = deflation fail}
	Actor a = aksource as Actor
	if !a || sr_MoanSound.getvalue() != 1
		return
	endif
	if sr_SexlabMoanSound.getvalue() == 1
		; the moans of her own voice pack: its FHU line for this moment if it has one
		sr_IntAudioUtil.PlayExpelMoan(a, CumType, type)
		return
	endif
	String line = "FHU_CumDenial"
	if CumType == 1;Vaginal
		if type == 1
			line = "FHU_DeflateVaginalMild"
		elseif type == 2
			line = "FHU_DeflateVaginalHard"
		endif
	elseif CumType == 2
		if type == 1
			line = "FHU_DeflateAnalMild"
		elseif type == 2
			line = "FHU_DeflateAnalHard"
		endif
	elseif CumType == 3
		line = "FHU_DeflateOral"
		if type == 3
			line = "FHU_DeflateOralFail"
		endif
	else
		return
	endif
	log("FHUmoanSoundEffect " + line + " " + aksource)
	sr_IntAudioUtil.PlayLine(a, line)
EndFunction

Function FHUmoanSoundAfterEffect(ObjectReference aksource, int type, int CumType);No loop
	if CumType == 3 && sr_MoanSound.getvalue() == 1
		; the gasps afterwards, whichever moans are chosen
		sr_IntAudioUtil.PlayLine(aksource as Actor, "FHU_DeflateOralAfter")
	endif
	Utility.wait(6.0)
	MfgConsoleFuncExt.ResetMfg(aksource as Actor)
EndFunction

; 0 male, 1 female, 2 or 3 a creature. SexLab knows it better than the body does: there
; the player can choose what somebody counts as.
int Function SexOf(Actor a)
	If sexlab
		return sr_IntSexLab.Gender(sexlab, a)
	EndIf
	If !a.HasKeyword(ActorTypeNPC)
		return 2
	EndIf
	return a.GetLeveledActorBase().GetSex()
EndFunction

float Function GetCumAmountForActor(Actor a, Actor[] all)
	float tot = 0.0
	int i = all.length
	Actor current = none
	while i > 0
		i -= 1
		current = all[i]
		If current != a && (SexOf(current) != 1 || IsFFCumAllowed())
			If current.haskeyword(ActortypeNPC)
				tot += (RaceAmount(current.GetLeveledActorBase().GetRace()) * cumMult)
			Else
				tot += VerifyRace(current)
			EndIf
		EndIf
	endWhile
	return tot
EndFunction

; The creature type in SexLab's words ("Wolves"), "" without SexLab or for a creature it
; does not know
String Function GetCreatureRaceKey(Actor Target)
	If !sexlab
		return ""
	EndIf
	return sr_IntSexLab.CreatureKey(Target.GetLeveledActorBase().GetRace())
EndFunction

int Function GetRaceIndex(string RaceName)
        if RaceName == "Ashhoppers"
                return 0
        elseIf RaceName == "Bears"
                return 1
        elseIf RaceName == "Boars" || RaceName == "BoarsAny" || RaceName == "BoarsMounted"
                return 2
        elseIf RaceName == "Canines" || RaceName == "Wolf" || RaceName == "Wolves" ; https://www.loverslab.com/topic/156185-fill-her-up-baka-edition/page/57/#findComment-4238590
                return 3
        elseIf RaceName == "Chaurus"
                return 4
        elseIf RaceName == "ChaurusHunters"
                return 5
        elseIf RaceName == "ChaurusReapers"
                return 6
        elseIf RaceName == "Chickens"
                return 7
        elseIf RaceName == "Cows"
                return 8
        elseIf RaceName == "Deers"
                return 9
        elseIf RaceName == "Dogs"
                return 10
        elseIf RaceName == "DragonPriests"
                return 11
        elseIf RaceName == "Dragons"
                return 12
        elseIf RaceName == "Draugrs"
                return 13
        elseIf RaceName == "DwarvenBallistas"
                return 14
        elseIf RaceName == "DwarvenCenturions"
                return 15
        elseIf RaceName == "DwarvenSpheres"
                return 16
        elseIf RaceName == "DwarvenSpiders"
                return 17
        elseIf RaceName == "Falmers"
                return 18
        elseIf RaceName == "FlameAtronach"
                return 19
        elseIf RaceName == "Foxes"
                return 20
        elseIf RaceName == "FrostAtronach"
                return 21
        elseIf RaceName == "Gargoyles"
                return 22
        elseIf RaceName == "Giants"
                return 23
        elseIf RaceName == "Goats"
                return 24
        elseIf RaceName == "Hagravens"
                return 25
        elseIf RaceName == "Horkers"
                return 26
        elseIf RaceName == "Horses"
                return 27
        elseIf RaceName == "IceWraiths"
                return 28
        elseIf RaceName == "Lurkers"
                return 29
        elseIf RaceName == "Mammoths"
                return 30
        elseIf RaceName == "Mudcrabs"
                return 31
        elseIf RaceName == "Netches"
                return 32
        elseIf RaceName == "Rabbits"
                return 33
        elseIf RaceName == "Rieklings"
                return 34
        elseIf RaceName == "SabreCats"
                return 35
        elseIf RaceName == "Seekers"
                return 36
        elseIf RaceName == "Skeevers"
                return 37
        elseIf RaceName == "Slaughterfishes"
                return 38
        elseIf RaceName == "StormAtronach"
                return 39
        elseIf RaceName == "Spiders"
                return 40
        elseIf RaceName == "LargeSpiders"
                return 41
        elseIf RaceName == "GiantSpiders"
                return 42
        elseIf RaceName == "Spriggans"
                return 43
        elseIf RaceName == "Trolls"
                return 44
        elseIf RaceName == "VampireLords"
                return 45
        elseIf RaceName == "Werewolves"
                return 46
        elseIf RaceName == "WispMothers" || RaceName == "Wisps"
                return 47
        endif
        return -1
EndFunction

int Function GetCreatureRaceint(Actor Target)
        ;a stale/deleted injector form can cast to None - treat as "not a known creature"
        if Target == None
                return -1
        endif
        ;humans don't have a RaceName string so it has to be checked first
        if Target.HasKeyword(ActorTypeNPC)
                return -1
        endif

        return GetRaceIndex(GetCreatureRaceKey(Target))
EndFunction

Float Function VerifyRace(Actor CreatureActor)
String RaceName = GetCreatureRaceKey(CreatureActor)
	If hasNative
		; every SexLab creature type has an amount under [creatures_ml] of FillHerUp.toml;
		; one that is met for the first time is added there at the unlisted amount
		return FHUNative.GetCreatureAmount(RaceName) * cumMult
	EndIf
float CreatureCumAmount = 0
        int idx = GetRaceIndex(RaceName)
        if idx >= 0
                CreatureCumAmount = GetFloatValue(sr_CreatureRaceList.getat(idx) as race, CREATURERACE_CUM_AMOUNT, 0.75) * cumMult
        endif
Return CreatureCumAmount
EndFunction

; ---- race amounts ----------------------------------------------------------------
; How much one orgasm of a partner adds, before cumMult. Since 3.0.0 the amounts are
; in FillHerUp.toml ([races_ml] by editor ID, [creatures_ml] by SexLab race key, in
; millilitres there and in steps of belly here, like every amount) and no race
; has to be registered; the amounts stored on the race forms are only read when
; FillHerUp.dll is missing.
float Function RaceAmount(Race r)
	If hasNative
		return FHUNative.GetRaceAmount(r)
	EndIf
	return GetFloatValue(r, RACE_CUM_AMOUNT, 0.75)
EndFunction

; idx: one of the 48 creatures of the old race list (GetRaceIndex)
float Function CreatureAmountAt(int idx)
	If hasNative
		return FHUNative.GetLegacyCreatureAmount(idx)
	EndIf
	return GetFloatValue(sr_CreatureRaceList.getat(idx) as race, CREATURERACE_CUM_AMOUNT, 0.75)
EndFunction

; Fill hole h UP TO targetLevel; the amount queued is the gap (FillGap), measured again
; when the job starts because it may have waited behind another fill.
; A call that queues nothing still fires the callback: callers chain scenes on it.
Function InflateTo(Actor akActor, int h, float targetLevel = -1.0, float time = 2.0, String callback = "")
	if !akActor
		return
	endIf
	int poolMask = 0
	float amount = 0.0
	If h == 1
		poolMask = VAGINAL
	ElseIf h == 2
		poolMask = ANAL
	ElseIf h == 3
		poolMask = ORAL
	Else
		warn("InflateTo: unknown hole " + h)
	EndIf
	If poolMask
		amount = FillGap(akActor, h, targetLevel)
	EndIf
	if amount > 0.0 && QueueJob(akActor, true, poolMask, amount, time, callback, 0, true, h, targetLevel) >= 0
		InflateQueued()
		return
	endIf
	log("InflateTo: nothing queued for hole " + h + " of " + akActor.GetLeveledActorBase().GetName() + " (target " + targetLevel + ", gap " + amount + ")")
	If callback != ""
		Int eid = ModEvent.Create(callback)
		ModEvent.PushForm(eid, akActor)
		ModEvent.PushFloat(eid, GetVaginalCum(akActor))
		ModEvent.PushFloat(eid, GetAnalCum(akActor))
		ModEvent.PushFloat(eid, GetOralCum(akActor))
		ModEvent.Send(eid)
	EndIf
EndFunction

; How much hole h (1 vaginal, 2 anal, 3 oral) takes to reach targetLevel; <= 0 = it is
; there already. InflateTo used to queue targetLevel itself, so a "fill to max" on a
; belly that already held cum added a whole max on top and burst. With no target (<= 0)
; it fills as far as the belly goes without bursting: the pool max less the other two
; pools (the sum the burst check reads), less 0.01 so float rounding can't tip it over.
; An explicit target is honored up to the limit Inflate itself enforces, the overflow
; zone, since quests overfill on purpose (the FTU favor retry adds 20% on a full belly).
float Function FillGap(Actor akActor, int h, float targetLevel)
	If !EngineReady()
		return 0.0
	EndIf
	TakeOver(akActor)
	; worked out in the DLL from the pools as they are at this moment (an oral gap is
	; divided by 0.75, because a fill keeps three quarters of its oral share)
	return FHUNative.FillGap(akActor, h, targetLevel, config.maxInflation, config.OralmaxInflation)
EndFunction

Function InflateDeflate(Actor akActor, Bool Inflation, int poolMask, float targetLevel = -1.0, float time, String callback = "")
	if targetLevel <= 0.0
		targetLevel = config.maxInflation
	endIf
	QueueActor(akActor, Inflation, poolMask, targetLevel, time, callback)
	InflateQueued()
EndFunction

Function Absorbto(Actor akActor, int poolMask, float targetLevel = -1.0, float time, String callback = "")
	if targetLevel <= 0.0
		targetLevel = config.maxInflation
	endIf
	QueueAbsorbActor(akActor, false, poolmask, targetLevel, time, callback)
	AbsorptionQueued()
EndFunction

Function RemoveSpermFromActor(actor akactor, int type = 1, String ReserveRace = "", bool bEvent = false)
int i
	if type == 1
		If akactor == player
			i = sr_InjectorFormlist.getsize()
		Else
			i = FormListCount(akactor, "sr.inflater.injector")
		EndIf
	elseif type == 2
		i = FormListCount(akactor,  "sr.inflater.analinjector")
	endif
	
	if i > 0
		int randomi = Utility.randomint(0, i - 1)
		actor injector
		if type == 1
			If akactor == player
				injector = sr_InjectorFormlist.getat(randomi) as Actor
			else
				injector = FormListGet(akactor, "sr.inflater.injector", randomi) as Actor
			endif
		elseif type == 2
			injector = FormListGet(akactor, "sr.inflater.analinjector", randomi) as Actor
		endif

		int actori = GetCreatureRaceint(injector)
		if ReserveRace == "Chaurus" && (actori >= 4 && actori <= 6)
			; bEvent is unused: the hourly egg event is EggCheck, which leaves the
			; other partners in the list (they feed fertility mods and leak types)
			if !akactor.IsInFaction(EggFaction(type))
				Impregnate(akactor, type)
			endif
			return
		elseif ReserveRace == "Chaurus" && (actori < 4 || actori > 6)
			if type == 1
				If akactor == player
					sr_InjectorFormlist.RemoveAddedForm(injector)
				else
					FormListRemove(akactor, "sr.inflater.injector", injector)
				endif
			elseif type == 2
				FormListRemove(akactor, "sr.inflater.analinjector", injector)
			endif
		endif

	endif

EndFunction

Int Function GetSpermLastActor(actor akactor, int type = 1)
	;type == 1 vaginal type == 2 anal 
	form MaleForm
	Actor Male
	race malerace
	float chaurusnum = 0
	float spidernum = 0
	float humannum = 0
	float ashHoppernum = 0
	float Draugrnum = 0
	float Spriggannum = 0
	float StoneAtronachnum = 0
	float FlameAtronachnum = 0
	float FrostAtronachnum = 0
	float sr_Deathwormnum = 0
	float sr_Mimicnum = 0
	float beastcumnum = 0
	float RaceAmount
	int actori = -1
	int spermtype = 0
	string stringinjector
	int i

	if type == 1
		stringinjector = "sr.inflater.injector"
		If akactor == player
			i = sr_InjectorFormlist.getsize()
		Else
			i = FormListCount(akactor, stringinjector)
		EndIf
	elseif type == 2
		stringinjector = "sr.inflater.analinjector"
		i = FormListCount(akactor, stringinjector)
	endif
	
	while i > 0
		i -= 1
		If akactor == player && type == 1
			MaleForm = sr_InjectorFormlist.getat(i)
		Else
			MaleForm = FormListGet(akactor, stringinjector, i)
		EndIf

		Male = MaleForm as Actor
		if Male
			actori = GetCreatureRaceint(Male as actor)
            if actori == -1
				humannum += 0.5
			elseif actori == 0
				ashHoppernum += CreatureAmountAt(actori)
			elseif actori == 4
				chaurusnum += CreatureAmountAt(actori)
			elseif actori == 5
				chaurusnum += CreatureAmountAt(actori)
			elseif actori == 6
				chaurusnum += CreatureAmountAt(actori)
			elseif actori == 13
				Draugrnum += CreatureAmountAt(actori)
			elseif actori == 19
				FlameAtronachnum += CreatureAmountAt(actori)
			elseif actori == 21
				FrostAtronachnum += CreatureAmountAt(actori)
			elseif actori == 39
				StoneAtronachnum += CreatureAmountAt(actori)
			elseif actori == 40
				spidernum += CreatureAmountAt(actori)
			elseif actori == 41
				spidernum += CreatureAmountAt(actori)
			elseif actori == 42
				spidernum += CreatureAmountAt(actori)
			elseif actori == 43
				Spriggannum += CreatureAmountAt(actori)
			;elseif actori == 48
			;	sr_Deathwormnum += GetFloatValue(sr_CreatureRaceList.getat(actori) as race, CREATURERACE_CUM_AMOUNT, 0.75);WIP
			;elseif actori == 49
			;	sr_Mimicnum += GetFloatValue(sr_CreatureRaceList.getat(actori) as race, CREATURERACE_CUM_AMOUNT, 0.75)
			else
				beastcumnum += 1
			endif
		else
			If akactor == player && type == 1
				sr_InjectorFormlist.RemoveAddedForm(MaleForm)
			EndIf
		endif
	endwhile

	RaceAmount = chaurusnum + Draugrnum + spidernum + humannum + ashHoppernum + beastcumnum + Spriggannum + StoneAtronachnum + FlameAtronachnum + FrostAtronachnum
	float RandomSperm = Utility.randomfloat(0, RaceAmount)

	if RandomSperm > 0
		if RandomSperm <= humannum
			spermtype = 0;human
		elseif RandomSperm <= humannum + beastcumnum
			spermtype = 1;beastcum
		elseif RandomSperm <= humannum + beastcumnum + Draugrnum
			spermtype = 2;dragur
		elseif RandomSperm <= humannum + beastcumnum + Draugrnum + spidernum
			spermtype = 3;spider
		elseif RandomSperm <= humannum + beastcumnum + Draugrnum + spidernum + chaurusnum
			spermtype = 4;Chaurus
		elseif RandomSperm <= humannum + beastcumnum + Draugrnum + spidernum + chaurusnum + Spriggannum
			spermtype = 5;Spriggan
		elseif RandomSperm <= humannum + beastcumnum + Draugrnum + spidernum + chaurusnum + Spriggannum + StoneAtronachnum
			spermtype = 6;StoneAtronach
		elseif RandomSperm <= humannum + beastcumnum + Draugrnum + spidernum + chaurusnum + Spriggannum + StoneAtronachnum + ashHoppernum
			spermtype = 7;ashHopper
		elseif RandomSperm <= humannum + beastcumnum + Draugrnum + spidernum + chaurusnum + Spriggannum + StoneAtronachnum + ashHoppernum + FlameAtronachnum
			spermtype = 8;FlameAtronach
		elseif RandomSperm <= humannum + beastcumnum + Draugrnum + spidernum + chaurusnum + Spriggannum + StoneAtronachnum + ashHoppernum + FlameAtronachnum + FrostAtronachnum
			spermtype = 9;FrostAtronach
		endif
	else
		spermtype = 0
	endif
	akactor.setfactionrank(sr_DARAnimatingType, spermtype)
	return spermtype
EndFunction

;0human
;1;beastcum
;2;dragur
;3;spider
;4;Chaurus
;5;Spriggan
;6;StoneAtronach
;7;ashHopper
;8;FlameAtronach
;9;FrostAtronach

Function EquiprandomTongue(actor akActor, Bool BEquip)
	if BEquip
		int Tongueri = Utility.RandomInt(1, 10)
		if Tongueri == 1
			akActor.addItem(sr_linga1armor, 1, true)
			akActor.equipItem(sr_linga1armor, abSilent=true)
			FormListAdd(akActor, "sr.inflater.equipped_tongue", sr_linga1armor)
		elseif Tongueri == 2
			akActor.addItem(sr_linga2armor, 1, true)
			akActor.equipItem(sr_linga2armor, abSilent=true)
			FormListAdd(akActor, "sr.inflater.equipped_tongue", sr_linga2armor)
		elseif Tongueri == 3
			akActor.addItem(sr_linga3armor, 1, true)
			akActor.equipItem(sr_linga3armor, abSilent=true)
			FormListAdd(akActor, "sr.inflater.equipped_tongue", sr_linga3armor)
		elseif Tongueri == 4
			akActor.addItem(sr_linga4armor, 1, true)
			akActor.equipItem(sr_linga4armor, abSilent=true)
			FormListAdd(akActor, "sr.inflater.equipped_tongue", sr_linga4armor)
		elseif Tongueri == 5
			akActor.addItem(sr_linga5armor, 1, true)
			akActor.equipItem(sr_linga5armor, abSilent=true)
			FormListAdd(akActor, "sr.inflater.equipped_tongue", sr_linga5armor)
		elseif Tongueri == 6
			akActor.addItem(sr_linga6armor, 1, true)
			akActor.equipItem(sr_linga6armor, abSilent=true)
			FormListAdd(akActor, "sr.inflater.equipped_tongue", sr_linga6armor)
		elseif Tongueri == 7
			akActor.addItem(sr_linga7armor, 1, true)
			akActor.equipItem(sr_linga7armor, abSilent=true)
			FormListAdd(akActor, "sr.inflater.equipped_tongue", sr_linga7armor)
		elseif Tongueri == 8
			akActor.addItem(sr_linga8armor, 1, true)
			akActor.equipItem(sr_linga8armor, abSilent=true)
			FormListAdd(akActor, "sr.inflater.equipped_tongue", sr_linga8armor)
		elseif Tongueri == 9
			akActor.addItem(sr_linga9armor, 1, true)
			akActor.equipItem(sr_linga9armor, abSilent=true)
			FormListAdd(akActor, "sr.inflater.equipped_tongue", sr_linga9armor)
		elseif Tongueri == 10
			akActor.addItem(sr_linga10armor, 1, true)
			akActor.equipItem(sr_linga10armor, abSilent=true)
			FormListAdd(akActor, "sr.inflater.equipped_tongue", sr_linga10armor)
		endif
	else
		int i = FormListCount(akActor, "sr.inflater.equipped_tongue")
		while(i > 0)
			i -= 1
			Armor aTongue = FormListGet(akActor, "sr.inflater.equipped_tongue", i) as Armor
			akActor.unequipItem(aTongue, abSilent=true)
			akActor.removeItem(aTongue, 99, true)
		endwhile
		FormListClear(akActor, "sr.inflater.equipped_tongue")
	endif
EndFunction

; Not to be taken off: a NoStrip keyword, a Devious Devices device, pubic hair
bool Function StaysOn(Armor worn)
	return hasNative && FHUNative.StaysOn(worn)
EndFunction

Function EquipLeak(Actor akActor, Armor leak)
	Armor curr_armor = akActor.GetWornForm(leak.GetSlotMask()) as Armor
	if curr_armor && StaysOn(curr_armor)
		return
	endif
	If curr_armor
		log("EquipLeak "+leak+" for " + akActor.GetLeveledActorBase().GetName() + " replace armor " + curr_armor)
		FormListAdd(akActor, "sr.inflater.unequipped", curr_armor)
	Else	
		log("EquipLeak "+leak+" for " + akActor.GetLeveledActorBase().GetName())
	EndIf
	akActor.addItem(leak, 1, true)
	Utility.Wait(0.2)
	akActor.equipItem(leak, abSilent=true)
	FormListAdd(akActor, "sr.inflater.equipped_leak", leak)
EndFunction

; FHU's own white leak item for a hole
Function EquipWhiteLeak(Actor akActor, int CumType)
	if CumType == 1
		EquipLeak(akActor, sr_VagLeak)
	elseif CumType == 2
		EquipLeak(akActor, sr_AnalLeak)
	elseif CumType == 3
		EquipLeak(akActor, sr_OralLeak)
	endif
EndFunction

; ---- leaks drawn by Accurate Penetration --------------------------------------------
; With its cum system switched on, cum runs out of the hole and down the skin instead of
; SexLab's cum textures. It needs an opening to work with: no clothes, no male bodies.
; PourFX (below) works at the same time. FHU's leak items show a leak neither can draw.

; It has one color for all cum: draugr and spriggan leaks stay FHU's own
bool Function PPADraws(int spermtype)
	return config.ppaLeaks && hasNative && spermtype != 2 && spermtype != 5
EndFunction

; Starts one. False = it draws nothing here. undressing: her clothes are on their way off
bool Function StartPPALeak(Actor akActor, int CumType, int spermtype, bool undressing = false)
	If !PPADraws(spermtype)
		return false
	EndIf
	int can = FHUNative.LeakCheck(akActor, CumType)
	int tries = 0
	While can == 2 && undressing && tries < 5
		Utility.Wait(0.2)
		can = FHUNative.LeakCheck(akActor, CumType)
		tries += 1
	EndWhile
	If can < 3
		return false
	EndIf
	FHUNative.LeakPour(akActor, CumType, PPA_GUSH)
	; it never says no: with its cum system off the hole just stays empty
	tries = 0
	While tries < 5
		Utility.Wait(0.1)
		If FHUNative.LeakHeld(akActor, CumType) > 0.0
			SetIntValue(akActor, PPA_LEAK, CumType)
			log("Accurate Penetration draws the leak of " + akActor.GetLeveledActorBase().GetName() + " from hole " + CumType)
			return true
		EndIf
		tries += 1
	EndWhile
	log("Accurate Penetration took no cum: its cum system is switched off")
	return false
EndFunction

; amount leaves the pool now: that much more runs out
Function PourLeak(Actor akActor, int CumType, float amount)
	If GetIntValue(akActor, PPA_LEAK) != CumType
		return
	EndIf
	float volume = amount * BellyMl() / PPA_ML * PPA_VOLUME * config.leakStrength
	If sr_Cumvariation.GetValue() == 1 && GetIntValue(akActor, ANIMATING_SPERMTYPE) == 1
		volume *= 1.5 ; beasts: there is more of it
	EndIf
	If volume > PPA_MAX_VOLUME
		volume = PPA_MAX_VOLUME
	EndIf
	FHUNative.LeakPour(akActor, CumType, volume)
EndFunction

; ---- leaks poured by PourFX ---------------------------------------------------------
; Spurts that fall out of the hole, strong at first when she is full, then weaker. With clothes
; and without, from every body, until StopLeakage.

; Its liquid for this cum: draugr and spriggans have a color of their own
String Function PourLiquid(int spermtype)
	If spermtype == 2
		return "cum_yellow"
	ElseIf spermtype == 5
		return "cum_green"
	EndIf
	return "cum"
EndFunction

; How full the pool behind this hole is: 1.0 at its size, up to 1.2 in the burst zone
float Function Fullness(Actor akActor, int CumType)
	If CumType == 3
		return GetOralCum(akActor) / GetOralPoolSize(akActor)
	EndIf
	return HeldInflationPercentage(akActor) / 100.0
EndFunction

; Starts one. False = PourFX pours nothing here
bool Function StartPour(Actor akActor, int CumType, int spermtype)
	If !config.pourLeaks || !hasNative
		return false
	EndIf
	float full = Fullness(akActor, CumType)
	If !FHUNative.PourSpurts(akActor, CumType, PourLiquid(spermtype), (POUR_SPURT + POUR_SPURT_FULL * full) * config.leakStrength, 0.0)
		return false
	EndIf
	SetIntValue(akActor, POUR_LEAK, CumType)
	log("PourFX pours the leak of " + akActor.GetLeveledActorBase().GetName() + " from hole " + CumType)
	return true
EndFunction

; perSecond of the pool runs out from now on: PourFX pours the millilitres that leave her
Function PourOut(Actor akActor, int CumType, float perSecond)
	If GetIntValue(akActor, POUR_LEAK) != CumType
		return
	EndIf
	int spermtype = GetIntValue(akActor, ANIMATING_SPERMTYPE)
	float flow = perSecond * BellyMl() * config.leakStrength
	If sr_Cumvariation.GetValue() == 1 && spermtype == 1
		flow *= 1.5 ; beasts: there is more of it
	EndIf
	FHUNative.PourSpurts(akActor, CumType, PourLiquid(spermtype), 0.0, flow)
	If GetIntValue(akActor, POUR_LEAK) != CumType ; the leak was stopped meanwhile: this may have begun a new pour
		FHUNative.PourStop(akActor)
	EndIf
EndFunction

; ---- every leak, whoever draws it -----------------------------------------------------
; Other mods hear of it: RegisterForModEvent("FHU_LeakStart", ...) and "FHU_LeakStop", with
; (string eventName, string hole, float full, Form who). hole: "Vaginal", "Anal" or "Oral".
; full: 0.0 to 1.0, how full she is there. Every start gets its stop, with full = 0.0.

String Function HoleName(int CumType)
	If CumType == 1
		return "Vaginal"
	ElseIf CumType == 2
		return "Anal"
	EndIf
	return "Oral"
EndFunction

Function LeakStarted(Actor akActor, int CumType)
	LeakEnded(akActor) ; one that never got to its end
	float full = Fullness(akActor, CumType)
	If full > 1.0
		full = 1.0
	EndIf
	SetIntValue(akActor, LEAK_TOLD, CumType)
	OpenHole(akActor, CumType, full)
	akActor.SendModEvent("FHU_LeakStart", HoleName(CumType), full)
	log("Leak starts: " + akActor.GetLeveledActorBase().GetName() + ", " + HoleName(CumType) + ", full " + full)
	If !RecordingsPlay()
		LeakSound(akActor, CumType)
	EndIf
EndFunction

; FHU's own expelling recordings have the leak mixed in: while they are the moans, no
; leak sound of its own. The two toggles are independent otherwise.
bool Function RecordingsPlay()
	return sr_MoanSound.GetValue() == 1 && sr_SexlabMoanSound.GetValue() != 1
EndFunction

Function LeakEnded(Actor akActor)
	int hole = GetIntValue(akActor, LEAK_TOLD)
	If hole <= 0
		return
	EndIf
	UnsetIntValue(akActor, LEAK_TOLD)
	UnsetIntValue(akActor, LEAK_SOUND) ; a sound that still plays rings out
	CloseHole(akActor)
	akActor.SendModEvent("FHU_LeakStop", HoleName(hole), 0.0)
	log("Leak ends: " + akActor.GetLeveledActorBase().GetName() + ", " + HoleName(hole))
EndFunction

; ---- the opening: the body opens where the leak comes out -------------------------------
; Apropos's wear-and-tear morphs (its WearAndTear_Morphs.txt) under our own NiOverride key.
; NiOverride adds the values of every key on a morph, so Apropos's wear and this opening
; stack. A leak is exclusive per actor (LEAK_TOLD), so one key is enough and closing clears
; all of it. Oral has no opening: the mouth is MFG's. Each body has its own sliders: a 3BA
; body (femalebody.tri) has Labiaspread, VaginaHole and AnalLoose_v2, a UBE body none of
; them but Vagina_spread and AnusSpread, so a UBE race gets UBE's (IsUbeActor), every other
; race 3BA's. Every change rebuilds the whole body on the main thread (UpdateModelWeight), so
; nothing is set where it cannot change anything: switched off (deflation.leak_morphs), a
; male body, or the value already there.
Function OpenHole(Actor akActor, int CumType, float full)
	If CumType == 3 || full < 0.05 || !FHUNative.GetBool("deflation.leak_morphs", true)
		return
	EndIf
	If akActor.GetLeveledActorBase().GetSex() != 1
		return
	EndIf
	FormListAdd(self, HOLE_LIST, akActor, false)
	SetHoleOpen(akActor, CumType, full * HOLE_OPEN_MAX)
EndFunction

Function SetHoleOpen(Actor akActor, int CumType, float value)
	bool changed = false
	bool ube = IsUbeActor(akActor)
	If CumType == 1
		If ube
			changed = SetHoleMorph(akActor, "Vagina_spread", value * UBE_VAGINA_SCALE)
		Else
			changed = SetHoleMorph(akActor, "Labiaspread", value)
			changed = SetHoleMorph(akActor, "VaginaHole", value) || changed
		EndIf
	ElseIf CumType == 2
		If ube
			changed = SetHoleMorph(akActor, "AnusSpread", value * UBE_ANUS_SCALE)
		Else
			changed = SetHoleMorph(akActor, "AnalLoose_v2", value)
		EndIf
	EndIf
	If changed && akActor.Is3DLoaded()
		NiOverride.UpdateModelWeight(akActor)
	EndIf
EndFunction

; True when the morph held another value under our key
bool Function SetHoleMorph(Actor akActor, String morph, float value)
	If Math.abs(NiOverride.GetBodyMorph(akActor, morph, HOLE_KEY) - value) < 0.001
		return false
	EndIf
	NiOverride.SetBodyMorph(akActor, morph, HOLE_KEY, value)
	return true
EndFunction

; True when the actor's race comes from UBE_AllRace.esp, the same test Apropos makes. By the
; plugin's load-order index, so every UBE race counts without a list. The plugin ships as a
; full esp: an ESL-flagged copy has no index of its own and reads as not UBE.
bool Function IsUbeActor(Actor akActor)
	int ubeIndex = Game.GetModByName("UBE_AllRace.esp")
	If ubeIndex == 255
		return false
	EndIf
	Race actorRace = akActor.GetRace()
	If !actorRace
		return false
	EndIf
	return Math.LogicalAnd(Math.RightShift(actorRace.GetFormID(), 24), 0xFF) == ubeIndex
EndFunction

; The leak ended, or the actor was reset: the body closes at once. One clear, no wait.
Function CloseHole(Actor akActor)
	FormListRemove(self, HOLE_LIST, akActor, false)
	If NiOverride.HasBodyMorphKey(akActor, HOLE_KEY)
		NiOverride.ClearBodyMorphKeys(akActor, HOLE_KEY)
		If akActor.Is3DLoaded()
			NiOverride.UpdateModelWeight(akActor)
		EndIf
	EndIf
EndFunction

; A save keeps the openings of leaks that were running when it was made: close them on load.
; Only the ones listed when this starts: every NiOverride call lets other threads in, and a
; leak that starts meanwhile adds its own entry, which must stay (its LeakEnded closes it).
Function CloseAllHoles()
	Form[] listed = FormListToArray(self, HOLE_LIST)
	If !listed
		return
	EndIf
	int gone = 0 ; entries of forms that no longer exist
	int i = 0
	While i < listed.Length
		Actor a = listed[i] as Actor
		If a
			CloseHole(a)
		Else
			gone += 1
		EndIf
		i += 1
	EndWhile
	i = FormListCount(self, HOLE_LIST)
	While gone > 0 && i > 0
		i -= 1
		If !FormListGet(self, HOLE_LIST, i)
			FormListRemoveAt(self, HOLE_LIST, i)
			gone -= 1
		EndIf
	EndWhile
EndFunction

; The leak is heard, under whatever she moans, or alone with the moans off
Function LeakSound(Actor akActor, int CumType)
	If !config.leakSounds
		return
	EndIf
	int playing = GetIntValue(akActor, LEAK_SOUND)
	int handle = sr_IntAudioUtil.PlayLeak(akActor, CumType, Fullness(akActor, CumType) >= 0.5, playing)
	If handle > 0 && handle != playing
		SetIntValue(akActor, LEAK_SOUND, handle)
		log("Leak sound " + handle + ": " + akActor.GetLeveledActorBase().GetName() + ", " + HoleName(CumType))
	EndIf
EndFunction

; Every second of a leak that runs (the expel key's push, WaitLeaking): when a clip has ended
; the next one starts, so it is heard for as long as it leaks. Only a leak that has a sound of
; its own (LEAK_SOUND), so the rule of LeakStarted and StartSpill holds to the end.
Function KeepLeakSound(Actor akActor, int CumType)
	If GetIntValue(akActor, LEAK_TOLD) == CumType && GetIntValue(akActor, LEAK_SOUND) > 0
		LeakSound(akActor, CumType)
	EndIf
EndFunction

; ---- overflow: in a scene, what a full pool cannot hold leaves by the other end ----------

; The open ends for FHUNative.FillSpill: ANAL and ORAL added up, 0 = nothing spills
int Function SpillExits(Actor akActor)
	If !config.overflowLeak || !config.animDeflate || !akActor.Is3DLoaded() || !InScene(akActor)
		return 0
	EndIf
	int exits = 0
	int plugged = isPlugged(akActor)
	If plugged != 2 && plugged != 3 && !isBelted(akActor, 2)
		exits += ANAL
	EndIf
	If !WearsOne(akActor, zad_DeviousGag) || isGagged(akActor) != 2
		exits += ORAL
	EndIf
	return exits
EndFunction

; The scene goes on meanwhile: no animation, no undressing, and her face and her voice stay
; the scene's
Function StartSpill(Actor akActor, int CumType)
	UnsetIntValue(akActor, PPA_LEAK)
	StopPour(akActor)
	int spermtype = GetSpermLastActor(akActor, CumType)
	SetIntValue(akActor, ANIMATING_SPERMTYPE, spermtype)
	LeakStarted(akActor, CumType)
	If RecordingsPlay()
		LeakSound(akActor, CumType) ; no recording plays here, so LeakStarted left it out for one
	EndIf
	StartPour(akActor, CumType, spermtype)
	If !StartPPALeak(akActor, CumType, spermtype)
		StartLeakageAddCum(akActor, CumType)
	EndIf
EndFunction

Function StopSpill(Actor akActor)
	UnsetIntValue(akActor, PPA_LEAK) ; what is still in the hole runs out by itself
	StopPour(akActor)
	LeakEnded(akActor)
EndFunction

Function StopPour(Actor akActor)
	If GetIntValue(akActor, POUR_LEAK) > 0
		UnsetIntValue(akActor, POUR_LEAK)
		FHUNative.PourStop(akActor)
	EndIf
EndFunction

; About a second into a leak. An empty hole then means that Accurate Penetration found no
; opening after all and dropped the cum, and a pour that has ended that PourFX found no body
; to pour from. With neither left, FHU's own item shows the rest of this leak.
Function CheckLeak(Actor akActor, int CumType)
	bool lost = false
	If GetIntValue(akActor, PPA_LEAK) == CumType && FHUNative.LeakHeld(akActor, CumType) <= 0.0
		UnsetIntValue(akActor, PPA_LEAK)
		log("Accurate Penetration found no opening on " + akActor.GetLeveledActorBase().GetName() + " for hole " + CumType)
		lost = true
	EndIf
	If GetIntValue(akActor, POUR_LEAK) == CumType && !FHUNative.PourRuns(akActor, CumType)
		UnsetIntValue(akActor, POUR_LEAK)
		log("PourFX does not pour the leak of " + akActor.GetLeveledActorBase().GetName() + " from hole " + CumType)
		lost = true
	EndIf
	If !lost || GetIntValue(akActor, PPA_LEAK) == CumType || GetIntValue(akActor, POUR_LEAK) == CumType
		return
	EndIf
	If akActor.Is3DLoaded() && !akActor.IsInCombat() && !isAnimating(akActor)
		EquipWhiteLeak(akActor, CumType)
		If GetIntValue(akActor, ANIMATING) == 0
			ScheduleLeakUnequip(akActor) ; no animation: it stays a while after the drain
		EndIf
	EndIf
EndFunction

Function StartLeakageSoundEffect(Actor akActor, int CumType)
	if CumType < 3
		if HeldInflationPercentage(akactor) < 50
			FHUmoanSoundEffect(akActor as ObjectReference, 1, CumType)
		else
			FHUmoanSoundEffect(akActor as ObjectReference, 2, CumType)
		endif
	elseif CumType == 3
		if HeldOralPercentage(akactor) < 0.5 ; a share, 0 to 1
			FHUmoanSoundEffect(akActor as ObjectReference, 1, CumType)
		else
			FHUmoanSoundEffect(akActor as ObjectReference, 2, CumType)
		endif
	endif
EndFunction


Function StartLeakageAddCum(Actor akActor, int CumType)
	If sexlab
		sr_IntSexLab.AddCum(sexlab, akActor, CumType)
	EndIf
EndFunction

Function StartLeakageEmotionAndTongue(Actor akActor, int CumType)
	EquiprandomTongue(akActor, false) ; unequip any leftover tongue; clearing the list while one is worn orphans it equipped forever
	MfgConsoleFuncExt.ResetMfg(akActor)
	If Utility.RandomInt(0, 99) < 40 && sr_TongueEffect.getvalue() == 1
		EquiprandomTongue(akactor, true)
	EndIf
	EmotionWhenLeakage(akActor)
	MouthOpen(akActor, 0)
EndFunction

; A leak she is not held for: its sound, her face, and whatever draws it. In a fight, in a
; scene, or when her weapon would not go away
Function LeakWithoutIdle(Actor akActor, int CumType, int spermtype, String asWhy)
	StartLeakageSoundEffect(akActor, CumType)
	StartLeakageEmotionAndTongue(akActor, CumType)
	LeakStarted(akActor, CumType)
	StartPour(akActor, CumType, spermtype)
	If !StartPPALeak(akActor, CumType, spermtype)
		StartLeakageAddCum(akActor, CumType)
	EndIf
	SetIntValue(akActor, ANIMATING, 0)
	log("StartLeakage Animation blocked for " + akActor.GetLeveledActorBase().GetName() + asWhy)
EndFunction

; Her weapon away, and really away, before an idle holds her. A draw or a sheathe ends only
; when its animation says so. An idle played over it swallows that, the game has her
; "drawing" for good, and she never draws or fights again until her 3D is rebuilt (the
; follower who walked along unarmed after an expel). It happened beside a player with weapons
; out: a follower told to sheathe draws again at once, and IsWeaponDrawn() is false while she
; draws, so the old wait took that for "sheathed" and played the idle into the draw.
; One request only. If she draws again by herself somebody wants her armed, and a second
; request would only start the same race. "Drawn" on the look right after the request is
; not that yet: the request may not have reached her. False = no idle for this leak
bool Function SheatheForIdle(Actor akActor)
	bool asked = false
	bool going = false ; seen on its way into the sheath since the request
	int tries = WEAPON_TRIES
	While tries > 0
		int where = FHUNative.WeaponState(akActor)
		If where == 1 ; sheathed
			return true
		ElseIf where == 0 ; FillHerUp.dll does not answer: all that Papyrus can tell
			If !akActor.IsWeaponDrawn()
				return true
			ElseIf !asked
				akActor.SheatheWeapon()
				asked = true
			EndIf
		ElseIf where >= 5 ; asked to sheathe, sheathing: on its way
			going = asked
		ElseIf asked
			If where < 4 || going ; she draws again
				return false
			EndIf
		ElseIf where == 4 ; drawn
			akActor.SheatheWeapon()
			asked = true
		EndIf ; 2, 3 before the request: she draws, and is asked once it is out
		tries -= 1
		Utility.Wait(0.2)
	EndWhile
	return false
EndFunction

; Her weapon is still away (one look, after SheatheForIdle said so)
bool Function WeaponAway(Actor akActor)
	int where = FHUNative.WeaponState(akActor)
	If where == 0 ; FillHerUp.dll does not answer
		return !akActor.IsWeaponDrawn()
	EndIf
	return where == 1
EndFunction

; SetIntValue(akActor, ANIMATING, [VALUE])
; ANIMATING = -1 -> NoAnim + NoTongue + NoEmotion
; ANIMATING = 0 -> NoAnim + Tongue + Emotion
; ANIMATING = 1 -> NoAnim + Tongue + Emotion
Function StartLeakage(Actor akActor, int CumType, int animate)
	UnsetIntValue(akActor, PPA_LEAK) ; from a leak that never reached StopLeakage
	StopPour(akActor)
	bool ppa = false ; Accurate Penetration draws this leak
	bool pour = false ; PourFX pours it. Both can, and with neither FHU's own items show it
	bool isAnal
	if Cumtype == 2
		isAnal = true
	else
		isAnal = false
	endif

	If !akActor.Is3DLoaded()
	;	log("Skipping animation for " + akActor.GetLeveledActorBase().GetName())
		SetIntValue(akActor, ANIMATING, -1)
		SetIntValue(akActor, ANIMATING_SPERMTYPE, GetSpermLastActor(akActor, CumType))
		return
	EndIf
;	log("Starting animation for " + akActor.GetLeveledActorBase().GetName())

	If !config.animDeflate
		StartLeakageSoundEffect(akActor, CumType)
		SetIntValue(akActor, ANIMATING, -1)
		SetIntValue(akActor, ANIMATING_SPERMTYPE, GetSpermLastActor(akActor, CumType))
		return
	EndIf

	int spermtype = GetSpermLastActor(akActor, CumType) ; a roll among all of her partners: once per leak
	SetIntValue(akActor, ANIMATING_SPERMTYPE, spermtype)

	if animate < 0
		; silent leak: no idle, no control theater - but still visibly drip.
		; sweep orphans first (this branch returns before the main sweep below,
		; and the sweep must precede our own tongue/overlay equips)
		SweepUnlessBare(akActor)
		StartLeakageSoundEffect(akActor, CumType)
		StartLeakageEmotionAndTongue(akActor, CumType)
		LeakStarted(akActor, CumType)
		pour = StartPour(akActor, CumType, spermtype)
		ppa = StartPPALeak(akActor, CumType, spermtype)
		if !ppa && !pour
			EquipWhiteLeak(akActor, CumType)
		endif
		if !ppa
			StartLeakageAddCum(akActor, CumType)
		endif
		if !ppa && !pour
			; let the drip linger after the drain (removed after config.silentLeakSeconds,
			; or by the next cycle/full drain/reset) so the leak is actually visible
			ScheduleLeakUnequip(akActor)
		endif
		SetIntValue(akActor, ANIMATING, 0)
		return
	endIf

	If akActor.IsInCombat() || isAnimating(akActor)
		LeakWithoutIdle(akActor, CumType, spermtype, "")
		return
	EndIf

	bool isStripArmorExpected = false
	Armor leak1ForEquip = None
	Armor leak2ForEquip = None
	int animnum = 0

	log("StartLeakage for " + akActor.GetLeveledActorBase().GetName() + "; animate:" + animate + "; CumType: " + CumType + "; spermtype: " + spermtype)

	; sweep overlays orphaned by a prior interrupted cycle - must run BEFORE the
	; equip branches below (the burst path equips its leak inside the branch, and
	; sweeping later would strip it again)
	SweepUnlessBare(akActor)

	If animate == 2
		; Burst deflate 
	;	log("	burst deflate")
		SetIntValue(akActor, ANIMATING, 2)
		int handle
		If akActor == player
			Game.ForceThirdPerson()
			; held like a normal deflation (StopLeakage re-enables): a player who
			; walks out of the loop would get yanked into its End idle later
			Game.DisablePlayerControls()
			handle = ModEvent.Create("dhlp-weapondrop")
			ModEvent.PushBool(handle, true)
			ModEvent.PushFloat(handle, 1.5)
			ModEvent.PushString(handle, "$FHU_BURST_WEAPON_DROP")
			ModEvent.PushString(handle, "$FHU_BURST_SPELL_DROP")
			If animate >= 10
				TryPlayIdle(akactor, BaboAnimsStart[animate - 10])
			Else
				animnum = Utility.RandomInt(0, BaboAnimsStart.length - 1)
				TryPlayIdle(akactor, BaboAnimsStart[animnum])
			EndIf
		EndIf 
		LeakStarted(akActor, CumType)
		pour = StartPour(akActor, CumType, spermtype)
		ppa = StartPPALeak(akActor, CumType, spermtype)
		If !ppa && !pour
			EquipWhiteLeak(akActor, CumType)
		EndIf
		If akActor == player
			If ModEvent.Send(handle)
				Utility.Wait(1.2)
			EndIf
		EndIf
		;Debug.SendAnimationEvent(akActor, "BleedOutStart");WIP need animation
	ElseIf animate == 1 || (animate == 0 && Utility.RandomInt(0, 99) < 80) || animate >= 10
		; normal, less-violent deflate 
		;	log("	normal deflate")

		SetIntValue(akActor, ANIMATING, 1)
		if akActor == player
			Game.ForceThirdPerson()
			If !Game.UsingGamepad()
				; nudge the player into a step so the full-body deflate idle takes over
				; cleanly. Skip on gamepad: a controller's "Forward" is the analog stick.
				; The keyboard's key is asked for by name: with a controller connected the
				; default lookup is the controller's, which answers -1 for "Forward", and a
				; tap of -1 crashed the game (GitHub 15). No key, no tap
				int forward = Input.GetMappedKey("Forward", 0)
				If forward > 0
					Input.TapKey(forward)
				EndIf
			EndIf
			Game.DisablePlayerControls()
			SheatheForIdle(akActor) ; with the controls off she cannot draw again: on, either way
		Else
			; Her weapon away before she is restrained and the idle plays, or not held at
			; all: see SheatheForIdle
			ActorUtil.AddPackageOverride(akActor, stayStillPackage, 100, 1)
			akActor.EvaluatePackage()
			If !SheatheForIdle(akActor)
				ActorUtil.RemovePackageOverride(akActor, stayStillPackage)
				akActor.EvaluatePackage()
				LeakWithoutIdle(akActor, CumType, spermtype, ": her weapon stays out")
				return
			EndIf
			akActor.SetRestrained(true)
			akActor.SetDontMove(true)
			akActor.StopTranslation()
			(akActor as ObjectReference).SetAnimationVariableInt("IsNPC", 0)
			; One more look now that she is held: holding her took a few frames, and a draw
			; she began in them would be cut off by the idle just the same. Let go as
			; StopLeakage does
			If !WeaponAway(akActor)
				ActorUtil.RemovePackageOverride(akActor, stayStillPackage)
				akActor.EvaluatePackage()
				akActor.SetRestrained(False)
				akActor.SetDontMove(False)
				(akActor as ObjectReference).SetAnimationVariableInt("IsNPC", 1)
				LeakWithoutIdle(akActor, CumType, spermtype, ": she drew her weapon while held")
				return
			EndIf
		EndIf

		If animate >= 10
			TryPlayIdle(akactor, BaboAnimsStart[animate - 10])
		Else
			if spermtype == 0
				if CumType == 1
					animnum = Utility.RandomInt(0, BaboAnimsStart.length - 1)
					TryPlayIdle(akactor, BaboAnimsStart[animnum])
					leak1ForEquip = sr_VagLeak
				elseif CumType == 2
					animnum = Utility.RandomInt(0, BaboAnimsAnusStart.length - 1)
					TryPlayIdle(akactor, BaboAnimsAnusStart[animnum])
					leak1ForEquip = sr_AnalLeak
				elseif CumType == 3
					;animnum = Utility.RandomInt(0, BaboAnimsOral.length - 1)
					;TryPlayIdle(akactor, BaboAnimsOral[animnum])
					TryPlayIdle(akactor, BaboAnimsOralStart[0])
					leak1ForEquip = sr_OralLeak
				endif
			elseif spermtype == 1;BeastCum
				if CumType == 1
					animnum = Utility.RandomInt(0, BaboAnimsStart.length - 1)
					TryPlayIdle(akactor, BaboAnimsStart[animnum])
					leak1ForEquip = sr_vagLeakBeast
				elseif CumType == 2
					animnum = Utility.RandomInt(0, BaboAnimsAnusStart.length - 1)
					TryPlayIdle(akactor, BaboAnimsAnusStart[animnum])
					leak1ForEquip = sr_analLeakBeast
				elseif CumType == 3
					;animnum = Utility.RandomInt(0, BaboAnimsOral.length - 1)
					;TryPlayIdle(akactor, BaboAnimsOral[animnum])
					TryPlayIdle(akactor, BaboAnimsOralStart[0])
					leak1ForEquip = sr_OralLeakBeast
				endif
				if sr_Cumvariation.getvalue() == 1
					if GetInflation(akactor) > 3.0 && CumType < 3
						leak2ForEquip = sr_ThickCum
					elseif GetOralCum(akactor) > 1.0 && CumType == 3
						leak2ForEquip = sr_ThickCum
					endif
				endif
			elseif spermtype == 2;dragur
				if CumType == 1
					animnum = Utility.RandomInt(0, BaboAnimsStart.length - 1)
					TryPlayIdle(akactor, BaboAnimsStart[animnum])
					leak1ForEquip = sr_vagLeakRotten
				elseif CumType == 2
					animnum = Utility.RandomInt(0, BaboAnimsAnusStart.length - 1)
					TryPlayIdle(akactor, BaboAnimsAnusStart[animnum])
					leak1ForEquip = sr_analLeakRotten
				elseif CumType == 3
					;animnum = Utility.RandomInt(0, BaboAnimsOral.length - 1)
					;TryPlayIdle(akactor, BaboAnimsOral[animnum])
					TryPlayIdle(akactor, BaboAnimsOralStart[0])
					leak1ForEquip = sr_OralLeakRotten
				endif
			elseif spermtype == 3;Spider
				if CumType == 1
					animnum = 3
					TryPlayIdle(akactor, BaboAnimsStart[animnum])
					leak1ForEquip = sr_VagLeak
				elseif CumType == 2
					animnum = Utility.RandomInt(0, BaboAnimsAnusStart.length - 1)
					TryPlayIdle(akactor, BaboAnimsAnusStart[animnum])
					leak1ForEquip = sr_AnalLeak
				elseif CumType == 3
					;animnum = Utility.RandomInt(0, BaboAnimsOral.length - 1)
					;TryPlayIdle(akactor, BaboAnimsOral[animnum])
					TryPlayIdle(akactor, BaboAnimsOralStart[0])
					leak1ForEquip = sr_OralLeak
				endif
				if sr_Cumvariation.getvalue() == 1
					leak2ForEquip = sr_SpiderEggs
				endif
			elseif spermtype == 4;Chaurus
				if CumType == 1
					animnum = 3
					TryPlayIdle(akactor, BaboAnimsStart[animnum])
					leak1ForEquip = sr_VagLeak
				elseif CumType == 2
					animnum = Utility.RandomInt(0, BaboAnimsAnusStart.length - 1)
					TryPlayIdle(akactor, BaboAnimsAnusStart[animnum])
					leak1ForEquip = sr_AnalLeak
				elseif CumType == 3
					TryPlayIdle(akactor, BaboAnimsOralStart[0])
					leak1ForEquip = sr_OralLeak
				endif
				if sr_Cumvariation.getvalue() == 1
					;if GetInflation(akactor) >= 3.0 && CumType < 3;WIP Larva hatches after few days later
					;	EquipLeak(akActor, sr_ChaurusLarvaeEggs)
					;elseif GetInflation(akactor) < 3.0 && CumType < 3
					;	EquipLeak(akActor, sr_ChaurusEggs)
					;elseif CumType == 3
					;	EquipLeak(akActor, sr_ChaurusEggs)
					;endif
					if CumType == 1
						if akActor.getfactionrank(sr_Impregnated) == 1
							leak2ForEquip = sr_ChaurusLarvaeEggs
						else
							leak2ForEquip = sr_ChaurusEggs
						endif
					elseif CumType == 2
						if akActor.getfactionrank(sr_Impregnatedanal) == 1
							leak2ForEquip = sr_ChaurusLarvaeEggs
						else
							leak2ForEquip = sr_ChaurusEggs
						endif
					elseif CumType == 3
						leak2ForEquip = sr_ChaurusEggs
					endif
				endif
			elseif spermtype == 5;Spriggan
				if CumType == 1
					animnum = 3
					TryPlayIdle(akactor, BaboAnimsStart[animnum])
					leak1ForEquip = sr_vagLeakGreen
				elseif CumType == 2
					animnum = Utility.RandomInt(0, BaboAnimsAnusStart.length - 1)
					TryPlayIdle(akactor, BaboAnimsAnusStart[animnum])
					leak1ForEquip = sr_analLeakGreen
				elseif CumType == 3
					;animnum = Utility.RandomInt(0, BaboAnimsOral.length - 1)
					;TryPlayIdle(akactor, BaboAnimsOral[animnum])
					TryPlayIdle(akactor, BaboAnimsOralStart[0])
					leak1ForEquip = sr_OralLeakGreen
				endif
				if sr_Cumvariation.getvalue() == 1
					if GetInflation(akactor) >= 3.0 && CumType < 3
						leak2ForEquip = sr_SprigganSlug
					elseif GetInflation(akactor) < 3.0 && CumType < 3
						leak2ForEquip = sr_ThickCumGreen
					elseif CumType == 3
						leak2ForEquip = sr_ThickCumGreen
					endif
				endif
			elseif spermtype == 6;StoneAtronach
				if CumType == 1
					animnum = 3
					TryPlayIdle(akactor, BaboAnimsStart[animnum])
					leak1ForEquip = sr_VagLeak
				elseif CumType == 2
					animnum = Utility.RandomInt(0, BaboAnimsAnusStart.length - 1)
					TryPlayIdle(akactor, BaboAnimsAnusStart[animnum])
					leak1ForEquip = sr_AnalLeak
				elseif CumType == 3
					;animnum = Utility.RandomInt(0, BaboAnimsOral.length - 1)
					;TryPlayIdle(akactor, BaboAnimsOral[animnum])
					TryPlayIdle(akactor, BaboAnimsOralStart[0])
					leak1ForEquip = sr_OralLeak
				endif
				if sr_Cumvariation.getvalue() == 1
					leak2ForEquip = sr_AtronachStones
				endif
			elseif spermtype == 7;AshHopper
				if CumType == 1
					animnum = 3
					TryPlayIdle(akactor, BaboAnimsStart[animnum])
					leak1ForEquip = sr_VagLeak
				elseif CumType == 2
					animnum = Utility.RandomInt(0, BaboAnimsAnusStart.length - 1)
					TryPlayIdle(akactor, BaboAnimsAnusStart[animnum])
					leak1ForEquip = sr_AnalLeak
				elseif CumType == 3
					;animnum = Utility.RandomInt(0, BaboAnimsOral.length - 1)
					;TryPlayIdle(akactor, BaboAnimsOral[animnum])
					TryPlayIdle(akactor, BaboAnimsOralStart[0])
					leak1ForEquip = sr_OralLeak
				endif
				if sr_Cumvariation.getvalue() == 1
					leak2ForEquip = sr_AshHopperEggs
				endif
			endif
		EndIf
		if Cumtype < 3 ;Nostrip when oral
			isStripArmorExpected = true
		endif
	endif

	StartLeakageSoundEffect(akActor, CumType)
	SetIntValue(akActor, ANIMATE_NUM, animnum)
	StartLeakageEmotionAndTongue(akActor, CumType)

	If animate != 2
		bool canPPA = PPADraws(spermtype) && FHUNative.LeakCheck(akActor, CumType) >= 2
		bool undressing = false
		If canPPA && isStripArmorExpected
			; clothes first: it needs the opening bare
			undressing = StripForLeak(akActor, CumType)
			isStripArmorExpected = false
		EndIf
		LeakStarted(akActor, CumType)
		pour = StartPour(akActor, CumType, spermtype)
		If canPPA
			ppa = StartPPALeak(akActor, CumType, spermtype, undressing)
		EndIf
		If ppa || pour
			leak1ForEquip = None
			If leak2ForEquip == sr_ThickCum || leak2ForEquip == sr_ThickCumGreen
				leak2ForEquip = None ; eggs, larvae and stones stay: they are no cum
			EndIf
		EndIf
	EndIf

	If leak1ForEquip
		EquipLeak(akActor, leak1ForEquip)
	EndIf
	If leak2ForEquip
		EquipLeak(akActor, leak2ForEquip)
	EndIf

	If !ppa
		StartLeakageAddCum(akActor, CumType)
	EndIf

	If isStripArmorExpected
		StripForLeak(akActor, CumType)
	EndIf
EndFunction

Function DeflateFailMotion(actor akactor, int CumType, bool btongue = true, int spermtype = 0)

	; TODO: Need DisablePlayerControl for player
	;If akActor.IsWeaponDrawn()
	;	akActor.SheatheWeapon()
	;	int attempts = 100
	;	While attempts > 0 && akActor.IsWeaponDrawn()
	;		attempts -= 1
	;		Utility.Wait(0.2)
	;	EndWhile
	;EndIf

	; sweep overlays orphaned by a prior interrupted cycle - must run before this
	; cycle equips its own tongue/eggs below
	RemoveAllLeakItems(akActor)

	if CumType == 1
		TryPlayIdle(akactor, BaboSpermExpel)
	elseif CumType == 2
		TryPlayIdle(akactor, BaboSpermAnusExpelFail)
	elseif CumType == 3
		TryPlayIdle(akactor, BaboSpermOralOut)
	elseif CumType == 4
		TryPlayIdle(akactor, BaboSpermExpelPanting);Stamina out
	elseif CumType == 5
		TryPlayIdle(akactor, BaboSpermExpelRefuse);I don't want to expel in front of people
	endif

	bool btongueout = false
	MfgConsoleFuncExt.ResetMfg(akActor)
	EmotionWhenLeakage(akactor)
	if Utility.RandomInt(0, 99) < 40 && sr_TongueEffect.getvalue() == 1 && btongue
		EquiprandomTongue(akactor, true)
		btongueout = true
	endif
	MouthOpen(akActor, 0);checks tongue

	;if spermtype == 1;BeastCum WIP
		;if sr_Cumvariation.getvalue() == 1
		;	if GetInflation(akactor) > 3.0 && CumType < 3
		;		EquipLeak(akActor, sr_ThickCum)
		;	elseif GetOralCum(akactor) > 1.0 && CumType == 3
		;		EquipLeak(akActor, sr_ThickCum)
		;	endif
		;endif
	FHUmoanSoundEffect(akactor as objectreference, 3, CumType)

	if spermtype == 3;Spider
		if sr_Cumvariation.getvalue() == 1 && CumType < 3
			EquipLeak(akActor, sr_SpiderEggs)
			StripForLeak(akActor, CumType)
			Utility.wait(10.0)
		endif
	elseif spermtype == 4;Chaurus
		if sr_Cumvariation.getvalue() == 1
			if CumType == 1
				if akActor.getfactionrank(sr_Impregnated) == 1
					EquipLeak(akActor, sr_ChaurusLarvaeEggs)
				else
					EquipLeak(akActor, sr_ChaurusEggs)
				endif
				StripForLeak(akActor, CumType)
				Utility.wait(10.0)
			elseif CumType == 2
				if akActor.getfactionrank(sr_Impregnatedanal) == 1
					EquipLeak(akActor, sr_ChaurusLarvaeEggs)
				else
					EquipLeak(akActor, sr_ChaurusEggs)
				endif
				StripForLeak(akActor, CumType)
				Utility.wait(10.0)
			elseif CumType == 3
				EquipLeak(akActor, sr_ChaurusEggs)
				Utility.wait(10.0)
			endif
		endif
	;elseif spermtype == 5;Spriggan WIP
	elseif spermtype == 6;StoneAtronach
		if sr_Cumvariation.getvalue() == 1
			EquipLeak(akActor, sr_AtronachStones)
			if Cumtype < 3
				StripForLeak(akActor, CumType)
			endif
			Utility.wait(10.0)
		endif
	elseif spermtype == 7;AshHopper
		if sr_Cumvariation.getvalue() == 1
			EquipLeak(akActor, sr_AshHopperEggs)
			if Cumtype < 3
				StripForLeak(akActor, CumType)
			endif
			Utility.wait(10.0)
		endif
	Else
		Utility.wait(5)
	endif

	;RegisterForSingleUpdate(10.0)
	if btongueout
		equiprandomtongue(akactor, false)
	endif
	MfgConsoleFuncExt.ResetMfg(akActor)
	EquipArmor(akactor)
	;infplayer.RegisterForSingleUpdate(15.0); Just in case when the actor is interrupted and the animation stops 
	;if akActor.WaitForAnimationEvent("IdleForceDefaultState") || EmergencySwitch || bDeflateAnimation ; WaitForAnimationEvent is wonky
	;/ if EmergencySwitch || bDeflateAnimation /;
		;/ EmergencySwitch = false /;
		;/ bDeflateAnimation = false /;
		;/ ;Debug.notification("DeflateFailMotion End Debug Text") /;
		;/ MfgConsoleFunc.ResetPhonemeModifier(akActor) /;
		;/ if btongueout /;
			;/ EquiprandomTongue(akactor, false) /;
		;/ endif /;
		;/ EquipArmor(akactor) /;
EndFunction

Function TryPlayIdle(Actor akActor, Idle akIdle, int retryCount = 3, float delay = 0.5)
    If akActor == None || akIdle == None
        log("Invalid actor or idle passed.")
        return
    EndIf

    int attempts = 0
    bool result = false

    while attempts < retryCount
        if akActor.Is3DLoaded() && !akActor.IsDead() && !akActor.IsInCombat()
            result = akActor.PlayIdle(akIdle)
            if result
                return
            else
                log("PlayIdle failed on attempt " + (attempts + 1))
            endif
        else
            log("Actor state not ready on attempt " + (attempts + 1))
        endif

        Utility.Wait(delay)
        attempts += 1
    endwhile

    log("PlayIdle failed after " + retryCount + " attempts.")
EndFunction

Function MouthOpen(actor akActor, int randomi)
{randomi 1-3 normal, 4-5 oralcum, 0 covers all}
int aTongue = FormListCount(akActor, "sr.inflater.equipped_tongue")
if randomi == 0
	randomi = Utility.RandomInt(1, 5)
elseif randomi < 4
	randomi = Utility.RandomInt(1, 3)
endif
	if randomi == 1
		if aTongue > 0
			MfgConsoleFuncExt.SetPhoneme(akActor,1,70)
			MfgConsoleFuncExt.SetPhoneme(akActor,14,30)
		Else
			MfgConsoleFuncExt.SetPhoneme(akActor,1,10)
			MfgConsoleFuncExt.SetPhoneme(akActor,2,40)
			MfgConsoleFuncExt.SetPhoneme(akActor,7,50)
		Endif
	elseif randomi == 2
		if aTongue > 0
			MfgConsoleFuncExt.SetPhoneme(akActor,1,70)
			MfgConsoleFuncExt.SetPhoneme(akActor,14,30)
		Else
			MfgConsoleFuncExt.SetPhoneme(akActor,11,60)
			MfgConsoleFuncExt.SetPhoneme(akActor,12,70)
		Endif
	elseif randomi == 3
		if aTongue > 0
			MfgConsoleFuncExt.SetPhoneme(akActor,0,40)
			MfgConsoleFuncExt.SetPhoneme(akActor,0,50)
		Else
			MfgConsoleFuncExt.SetPhoneme(akActor,0,30)
			MfgConsoleFuncExt.SetPhoneme(akActor,6,20)
		Endif
	elseif randomi == 4
		MfgConsoleFuncExt.SetPhoneme(akActor,0,70)
		MfgConsoleFuncExt.SetPhoneme(akActor,15,40)
	elseif randomi == 5
		MfgConsoleFuncExt.SetPhoneme(akActor,11,60)
		MfgConsoleFuncExt.SetPhoneme(akActor,5,30)
	endif
EndFunction

Function EmotionWhenLeakage(actor akActor)
;	MfgConsoleFunc.ResetPhonemeModifier(akActor) ; Remove any previous modifiers and phenomes

	Int random = Utility.RandomInt(1, 3)
	If random == 1
		;akActor.SetExpressionOverride(3,100)	; Sad!!!  "This is... Sad!"
		MfgConsoleFuncExt.SetExpression(akActor,3,100)
		MfgConsoleFuncExt.SetModifier(akActor,2,50)
		MfgConsoleFuncExt.SetModifier(akActor,3,50)
		MfgConsoleFuncExt.SetModifier(akActor,4,50)
		MfgConsoleFuncExt.SetModifier(akActor,5,50)
		MfgConsoleFuncExt.SetModifier(akActor,8,50)
		MfgConsoleFuncExt.SetModifier(akActor,12,30)
		MfgConsoleFuncExt.SetModifier(akActor,13,30)
	ElseIf random == 2
		MfgConsoleFuncExt.SetExpression(akActor,1,100)
		;akActor.SetExpressionOverride(1,100)	; "So much Orgasm!!"
		MfgConsoleFuncExt.SetModifier(akActor,0,40)
		MfgConsoleFuncExt.SetModifier(akActor,1,40)
		MfgConsoleFuncExt.SetModifier(akActor,11,70)
		MfgConsoleFuncExt.SetModifier(akActor,12,30)
		MfgConsoleFuncExt.SetModifier(akActor,13,30)
	Else
		MfgConsoleFuncExt.SetExpression(akActor,3,100)
		;akActor.SetExpressionOverride(3,100)	; "I cna't bear it any longer!!"
		MfgConsoleFuncExt.SetModifier(akActor,0,20)
		MfgConsoleFuncExt.SetModifier(akActor,1,20)
		MfgConsoleFuncExt.SetModifier(akActor,11,70)
		MfgConsoleFuncExt.SetModifier(akActor,12,30)
		MfgConsoleFuncExt.SetModifier(akActor,13,30)
	EndIf
EndFunction

Function StopLeakage(Actor akActor, int cumType)
	int runsOn = 0 ; the hole of a leak that would end under her clothes if she put them on now
	If config.strip && cumType < 3 && FormListCount(akActor, "sr.inflater.unequipped") > 0 && RunsStill(akActor, GetIntValue(akActor, PPA_LEAK))
		runsOn = GetIntValue(akActor, PPA_LEAK)
	EndIf
	UnsetIntValue(akActor, PPA_LEAK) ; what is still in the hole runs out by itself
	StopPour(akActor)
	LeakEnded(akActor)
	int anim = GetIntValue(akActor, ANIMATING, 0)
	int animnum = GetIntValue(akActor, ANIMATE_NUM, 0)
	If anim > 0
		If anim == 1
			if cumType == 1
				TryPlayIdle(akactor, BaboAnimsEnd[animnum])
			elseif cumType == 2
				TryPlayIdle(akactor, BaboAnimsAnusEnd[animnum])
			elseif cumType == 3
				TryPlayIdle(akactor, BaboAnimsOralEnd[0])
			endif
		ElseIf anim == 2
			; the burst release plays a Babo Start->Loop->End sequence on the
			; player only; BleedOutStop never ended its loop, the End idle does.
			; If End can't play (in combat, unloaded) force the loop off anyway.
			If akActor == player
				If !(akActor.Is3DLoaded() && akActor.PlayIdle(BaboAnimsEnd[animnum]))
					Debug.SendAnimationEvent(akActor, "IdleForceDefaultState")
				EndIf
			EndIf
		EndIf
		UnsetIntValue(akActor, ANIMATING)
		UnsetIntValue(akActor, ANIMATE_NUM)
	Else
		If GetFloatValue(akActor, LEAK_UNEQUIP_AT) > 0.0
			; silent leak: the drip lingers - the scheduled unequip in OnUpdate
			; restores gear and removes it when the clean delay elapses
		Else
			; interrupted cycles end here: remove the leak overlay and restore
			; any gear its slot displaced (EquipArmor->RemoveLeak)
			UnstripActor(akActor)
		EndIf
		If anim < 0
			return
		EndIf
	EndIf
	
	if akActor == player
		If anim > 0
			Game.EnablePlayerControls()
			;Debug.SendAnimationEvent(akActor as ObjectReference,"IdleForceDefaultState")
		EndIf
	Else
		MfgConsoleFunc.ResetPhonemeModifier(akActor);Player expression is controlled here(OnKeyUp)

		If anim == 1 ; only the normal deflation holds an NPC; a burst never does
			ActorUtil.RemovePackageOverride(akActor, stayStillPackage)
			akActor.EvaluatePackage()
			akActor.SetRestrained(False)
			akActor.SetDontMove(False)
			(akActor as ObjectReference).SetAnimationVariableInt("IsNPC", 1)
			;Debug.SendAnimationEvent(akActor as ObjectReference,"IdleForceDefaultState")
			; A draw the idle cut off all the same leaves her "drawing" for good: mended
			; in the next seconds (SheatheForIdle can only see a draw begun before the idle)
			FHUNative.WeaponWatch(akActor)
		EndIf
	EndIf
	
	EquiprandomTongue(akactor, false)
	StopExpelSpell(akActor)
	
	If runsOn > 0 && anim > 0
		StayBare(akActor, runsOn)
	ElseIf anim > 0
		UnstripActor(akActor)
	EndIf
EndFunction

; Accurate Penetration still has cum to let out of this hole, and nothing forbids to wait for it
bool Function RunsStill(Actor akActor, int hole)
	return hole > 0 && akActor.Is3DLoaded() && !akActor.IsInCombat() && FHUNative.LeakHeld(akActor, hole) > PPA_EMPTY
EndFunction

; She keeps off what UncoverHole took off until the hole has run out: clothes would hide the
; opening, and Accurate Penetration drops what it cannot let out. OnUpdate dresses her again:
; when it is empty, when nothing comes out of it any more, or after PPA_BARE_SECONDS
Function StayBare(Actor akActor, int hole)
	RemoveLeak(akActor) ; eggs, larvae and stones end with the animation
	UnsetFloatValue(akActor, PPA_BARE_HELD)
	SetIntValue(akActor, PPA_BARE, hole)
	SetFloatValue(akActor, LEAK_UNEQUIP_AT, Utility.GetCurrentGameTime() + ((PPA_BARE_SECONDS * GetTimeScale()) / 86400.0))
	FormListAdd(self, LEAK_UNEQUIP_LIST, akActor, false)
	RegisterForSingleUpdate(1.0)
	log(akActor.GetLeveledActorBase().GetName() + " stays undressed until hole " + hole + " has run out, it holds " + FHUNative.LeakHeld(akActor, hole))
EndFunction

; OnUpdate's look at somebody StayBare left undressed, a second or more after the last one:
; true while cum still comes out of the hole
bool Function StillLeaks(Actor akActor, int hole)
	If !RunsStill(akActor, hole)
		return false
	EndIf
	float before = GetFloatValue(akActor, PPA_BARE_HELD)
	float held = FHUNative.LeakHeld(akActor, hole)
	SetFloatValue(akActor, PPA_BARE_HELD, held)
	If before > 0.0 && held > before * PPA_STUCK
		log("Nothing comes out of hole " + hole + " of " + akActor.GetLeveledActorBase().GetName() + ", it still holds " + held)
		return false
	EndIf
	return true
EndFunction

Function RestoreActors()
	int n = FormListCount(self, INFLATED_ACTORS) 
	while n > 0
		n -= 1
		Form f = FormListGet(self, INFLATED_ACTORS, n)
		Actor a = f as Actor
		If a == None
			ResetActorState(f)
			FormListRemove(self, INFLATED_ACTORS, f, true)
			; stale/deleted entry cleaned up above - skip the rest so we don't deref None
		Else
		log("Restoring inflation for " + a.GetLeveledActorBase().GetName() + "...")
		ApplyBellyMorphs(a)
		UpdateFaction(a)
		UpdateOralFaction(a)
		EncumberActor(a)
		EndIf
	EndWhile
EndFunction

; ---------------------------------------------------------------------------------
; The engine in FillHerUp.dll
; The DLL keeps the books: what every actor holds, and the queue of fill, expel and
; absorb jobs. This script and the sr_inflateThread executors do everything the player
; sees. What follows up to QueueActor is FHU's own plumbing; other mods use QueueActor,
; InflateTo, InflateDeflate, Absorbto and the Get... functions, which work as they did.
; ---------------------------------------------------------------------------------

; The DLL was there when this save was loaded, and its natives answer
bool Function UseNative()
	return hasNative && FHUNative.GetPluginVersion() != 0
EndFunction

; Before anything that needs the DLL's books. False = FillHerUp.dll is missing (or is
; another build) and nothing can be filled or drained.
bool Function EngineReady()
	If !UseNative()
		hasNative = FHUNative.IsLoaded()
	EndIf
	return hasNative
EndFunction

; How many millilitres one step of belly is (inflation.belly_ml). Everything in these
; scripts counts in steps, as it always did: FillHerUp.dll keeps millilitres, and its
; natives turn one into the other.
float Function BellyMl()
	float ml = config.bellyMl
	If ml <= 0.0
		return 30.0 ; a save from before there was such a setting, not read yet
	EndIf
	return ml
EndFunction

; A step is another number of millilitres than before. Everybody holds the millilitres she
; held, which is another number of steps: her belly follows, and so do the copy other mods
; read and the meters of the player. False: FillHerUp.dll is not ready, nothing was done.
bool Function UnitChanged()
	If !UseNative()
		return false
	EndIf
	Actor a
	int n = FormListCount(self, INFLATED_ACTORS)
	While n > 0
		n -= 1
		a = FormListGet(self, INFLATED_ACTORS, n) as Actor
		If a && TakeOver(a)
			Mirror(a)
			ApplyBellyMorphs(a)
		EndIf
	EndWhile
	If FormListFind(self, INFLATED_ACTORS, player) >= 0
		SendPlayerCumUpdate(GetVaginalCum(player), false)
		SendPlayerCumUpdate(GetAnalCum(player), true)
	EndIf
	return true
EndFunction

; Every load: the DLL learns how many executors there are, actors who are gone are
; forgotten, and jobs that were waiting when the game was saved go on
Function StartEngine()
	int i = threads.length
	While i > 0
		i -= 1
		If threads[i]
			threads[i].SetSlot(i)
		EndIf
	EndWhile
	FHUNative.SetExecutors(threads.length)
	Actor a
	int n = FormListCount(self, INFLATED_ACTORS)
	While n > 0
		n -= 1
		a = FormListGet(self, INFLATED_ACTORS, n) as Actor
		If a && TakeOver(a)
			Mirror(a) ; the copy other mods read, in case this save's StorageUtil data is behind
		EndIf
	EndWhile
	FHUNative.PruneActors(GameDaysPassed.GetValue())
	Dispatch()
EndFunction

; A save from before 3.0.0 has the pools in StorageUtil only. Each actor is taken over the
; first time anything looks at her, so on the first load nobody has to be in memory, or done
; with a job of the older version. True: the DLL's numbers are hers. False: StorageUtil's
; are, because an older version's job or push still holds her (inflaterAnimatingFaction) and
; writes them there until it lets her go. mine: the caller is the one who holds her.
; The same way back works when the DLL's data is lost, say in a game saved without the DLL:
; StorageUtil has a copy of all of it.
bool Function TakeOver(Actor a, bool mine = false)
	If FHUNative.KnowsActor(a)
		return true
	EndIf
	float vag = GetFloatValue(a, CUM_VAGINAL)
	float an = GetFloatValue(a, CUM_ANAL)
	float ora = GetFloatValue(a, CUM_ORAL)
	If vag <= 0.0 && an <= 0.0 && ora <= 0.0
		return true ; there is nothing in her, and that is what the DLL says
	EndIf
	If !mine && a.IsInFaction(inflaterAnimatingFaction)
		return false
	EndIf
	; the copy counts in the steps it was written in, the native takes steps of today
	float today = 1.0
	If config.drawnMl > 0.0
		today = config.drawnMl / BellyMl()
	EndIf
	If FHUNative.ImportPools(a, vag * today, an * today, ora * today, GetFloatValue(a, INFLATION_AMOUNT) * today, GetFloatValue(a, LAST_TIME_VAG), GetFloatValue(a, LAST_TIME_ANAL), GetFloatValue(a, LAST_TIME_ORAL), GetFloatValue(a, ORAL_OVERFLOW) * today)
		DropOldBelly(a)
		; an actor who is out of memory at an hourly tick is taken off the list with her cum
		; still in her: put her back, or it would never leave
		FormListAdd(self, INFLATED_ACTORS, a, false)
		If GetState() == ""
			GoToState("MonitoringInflation")
		EndIf
	EndIf
	return true ; taken over just now, here or by another stack that was at it too
EndFunction

; The list the hourly tick goes through loses an actor when the game unloads her (a lookup
; gives None then, as for one who is deleted), but her cum stays with her. The DLL knows who
; that is: she is put back as soon as she is here again.
; True = somebody is filled, here or away, so the tick has to go on.
bool Function RelistActors()
	If !UseNative()
		return false
	EndIf
	Actor a = FHUNative.NextFilled(None)
	While a ; ends: NextFilled goes through the actors in one direction
		If FormListFind(self, INFLATED_ACTORS, a) < 0
			log(a.GetLeveledActorBase().GetName() + " is here again, and still filled")
			FormListAdd(self, INFLATED_ACTORS, a, false)
			; a step may be another amount than when she left (UnitChanged only reaches who is listed)
			Mirror(a)
			ApplyBellyMorphs(a)
			DelistIfEmpty(a) ; emptied just now, by somebody who took her off before this put her on
		EndIf
		a = FHUNative.NextFilled(a)
	EndWhile
	return FHUNative.AnyoneFilled()
EndFunction

; One of an actor's numbers, by its place in FHUNative.GetPools, from where it is right: the
; DLL, or StorageUtil while the DLL is missing or an older version's job is still on her
float Function PoolValue(Actor a, int index, String oldKey)
	If UseNative() && TakeOver(a)
		return FHUNative.GetPool(a, index)
	EndIf
	return GetFloatValue(a, oldKey)
EndFunction

; A job an older version had started has ended and let her go (sr_inflateThread.ResetThread):
; what its stack wrote to StorageUtil is what she holds
Function ImportActor(Actor a)
	If !a || !EngineReady() || !TakeOver(a)
		return ; the next job has her already, and takes her over itself
	EndIf
	If GetTotalCum(a) > 0.0
		UpdateFaction(a)
	EndIf
	If GetOralCum(a) > 0.0
		UpdateOralFaction(a)
	EndIf
	If !InSexLabScene(a)
		HandleOralOverflow(a) ; her scene may have ended while that job still held her
	EndIf
EndFunction

; Copies what the DLL holds for a into the StorageUtil keys other mods read
; (sr.inflater.cum.vaginal, sr.inflater.amount, ...). Called after every change. Two
; changes close together can finish their copies in the wrong order, so each copy is
; checked against the DLL's change counter and made again if it was overtaken.
Function Mirror(Actor a)
	If !a
		return
	EndIf
	int tries = 0
	While tries < 3
		tries += 1
		int seq = FHUNative.GetPoolSeq(a)
		If seq == 0 && !FHUNative.KnowsActor(a)
			return ; the DLL never had anything of hers: what StorageUtil holds is no copy
		EndIf
		float[] p = FHUNative.GetPools(a)
		If !p || p.length < 8
			return
		EndIf
		MirrorValue(a, CUM_VAGINAL, p[0])
		MirrorValue(a, CUM_ANAL, p[1])
		MirrorValue(a, CUM_ORAL, p[2])
		MirrorValue(a, INFLATION_AMOUNT, p[3])
		MirrorValue(a, LAST_TIME_VAG, p[4])
		MirrorValue(a, LAST_TIME_ANAL, p[5])
		MirrorValue(a, LAST_TIME_ORAL, p[6])
		MirrorValue(a, ORAL_OVERFLOW, p[7])
		If FHUNative.GetPoolSeq(a) == seq
			EndBurst(a)
			return
		EndIf
	EndWhile
EndFunction

; The burst is over as soon as she is back under the limit, whatever took the cum out: an
; expulsion, another mod that absorbs it, digestion. It counts what a fill counts when it
; starts one (vaginal + anal + oral). True: this call ended it.
bool Function EndBurst(Actor a)
	If !a.HasSpell(sr_inflateBurstSpell) || GetTotalCum(a) + GetOralCum(a) > GetPoolSize(a)
		return false
	EndIf
	log(a.GetLeveledActorBase().GetName() + " is back under the limit, the burst ends")
	a.RemoveSpell(sr_inflateBurstSpell)
	If a == player
		Notify("$FHU_BURST_END")
	EndIf
	return true
EndFunction

Function MirrorValue(Form f, String valueKey, float value)
	If value > 0.0
		SetFloatValue(f, valueKey, value)
	Else
		UnsetFloatValue(f, valueKey)
	EndIf
EndFunction

; Wakes the executors the DLL picked and sends the callbacks of jobs it dropped. Called
; after everything that can free an actor or an executor; calling it again does no harm.
Function Dispatch()
	If !hasNative
		return
	EndIf
	Actor a
	String callback
	float[] d
	int guard = 0
	int id = FHUNative.NextDropped()
	While id > 0 && guard < 256
		guard += 1
		a = FHUNative.GetJobActor(id)
		callback = FHUNative.GetJobCallback(id)
		d = FHUNative.GetJobData(id)
		FHUNative.ForgetJob(id)
		If a && d && d.length >= 8
			SendDroppedCallback(a, callback, d[0] == 0.0)
		EndIf
		id = FHUNative.NextDropped()
	EndWhile
	guard = 0
	int wake = FHUNative.NextWake() ; an executor's index + 1
	While wake > 0 && guard < 256
		guard += 1
		If wake <= threads.length && threads[wake - 1]
			threads[wake - 1].Wake(wake - 1)
		Else
			FHUNative.DisableSlot(wake - 1)
		EndIf
		wake = FHUNative.NextWake()
	EndWhile
EndFunction

; The callback of a job that never ran, with the pools as they are: a fill reports all
; three, an expulsion or absorption vaginal and anal (the two shapes callers handle). A
; script chained on it (a cum pump holding the player's controls) would wait forever
; without it. Not FHU's own player callback: that one applies the partner's cum effect,
; and no cum landed.
Function SendDroppedCallback(Actor a, String callback, bool isFill)
	If !a || callback == "" || callback == "fhu.playerInflated"
		return
	EndIf
	Int eid = ModEvent.Create(callback)
	ModEvent.PushForm(eid, a)
	ModEvent.PushFloat(eid, GetVaginalCum(a))
	ModEvent.PushFloat(eid, GetAnalCum(a))
	If isFill
		ModEvent.PushFloat(eid, GetOralCum(a))
	EndIf
	ModEvent.Send(eid)
EndFunction

; A slider on the Debug page of the SKSE menu. strArg: the hole, numArg: what it holds now,
; in millilitres
Event OnDebugSetPool(string eventName, string strArg, float numArg, Form sender)
	SetHole(sender as Actor, strArg as int, numArg / BellyMl())
EndEvent

; For testing (the Debug page, "fhu set"): hole 1 (vaginal), 2 (anal) or 3 (oral) holds amount
; from now on, 0 = empty. At once, without an animation, a message or a callback. False = nothing
; was changed: the mod is off, or a job is on the actor.
bool Function SetHole(Actor a, int hole, float amount)
	If !a || !config.enabled || GetState() == "maintenance" || !EngineReady() || !TakeOver(a)
		return false
	EndIf
	float[] r = FHUNative.SetPool(a, hole, amount, GameDaysPassed.GetValue(), GetPoolSize(a), GetOralPoolSize(a))
	If !r || r.length < 5 || r[0] <= 0.0
		return false
	EndIf
	log("Set by hand: " + a.GetLeveledActorBase().GetName() + ", vaginal " + r[1] + ", anal " + r[2] + ", oral " + r[3])
	Mirror(a) ; ends a burst too
	If hole == 1 && r[1] <= 0.0
		EndImpregnation(a, 1)
		If a == player
			sr_InjectorFormlist.revert()
		Else
			FormListClear(a, "sr.inflater.injector")
		EndIf
	ElseIf hole == 2 && r[2] <= 0.0
		EndImpregnation(a, 2)
		FormListClear(a, "sr.inflater.analinjector")
	EndIf
	If r[1] + r[2] + r[3] > 0.0
		FormListAdd(self, INFLATED_ACTORS, a, false)
		If GetState() == ""
			GoToState("MonitoringInflation")
		EndIf
		If r[4] > 0.0 && !a.HasMagicEffectWithKeyword(sr_WhyWontYouDispel)
			a.AddSpell(sr_inflateBurstSpell, false)
		EndIf
	EndIf
	ApplyBellyMorphs(a)
	UpdateOralFaction(a)
	If !DelistIfEmpty(a)
		UpdateFaction(a)
		EncumberActor(a)
	EndIf
	If a == player
		SendPlayerCumUpdate(r[1], false)
		SendPlayerCumUpdate(r[2], true)
	EndIf
	return true
EndFunction

; Nobody stays in the list with nothing in her
bool Function DelistIfEmpty(Actor a)
	If GetVaginalCum(a) > 0.0 || GetAnalCum(a) > 0.0 || GetOralCum(a) > 0.0
		return false
	EndIf
	FormListRemove(self, INFLATED_ACTORS, a, true)
	SweepUnlessBare(a)
	RemoveFaction(a)
	UnencumberActor(a)
	If a == Player
		sr_plugged.setValueInt(0)
	EndIf
	return true
EndFunction

; Game days of the last fill of hole 1 (vaginal), 2 (anal) or 3 (oral), 0 = none
float Function LastFillTime(Actor a, int hole)
	String oldKey = LAST_TIME_ORAL
	If hole == 1
		oldKey = LAST_TIME_VAG
	ElseIf hole == 2
		oldKey = LAST_TIME_ANAL
	EndIf
	return PoolValue(a, 3 + hole, oldKey)
EndFunction

; A fill (inflate = true) waits while the actor is busy, and so does any job with a
; callback; a plain deflation is dropped then. Follow it with InflateQueued(): a job that
; gets no start call for a minute is dropped (its callback is still sent).
; Returns the job's number (1 or more), -1 = nothing was queued.
int Function QueueActor(Actor a, bool inflate, int poolmask, float amount, float time = 2.0, String callback = "", int animate = 0)
	return QueueJob(a, inflate, poolmask, amount, time, callback, animate, inflate || callback != "", 0, -1.0)
EndFunction

; QueueActor with the waiting spelled out. hole > 0 = an InflateTo job for that hole
int Function QueueJob(Actor a, bool inflate, int poolmask, float amount, float time, String callback, int animate, bool canWait, int hole, float target)
	int kind = 1 ; expel
	If inflate
		kind = 0
	EndIf
	return EnqueueJob(a, kind, poolmask, amount, time, callback, animate, canWait, hole, target)
EndFunction

; Follow it with AbsorptionQueued()
int Function QueueAbsorbActor(Actor a, bool inflate, int poolmask, float amount, float time = 2.0, String callback = "", int animate = 0)
	return EnqueueJob(a, 2, poolmask, amount, time, callback, animate, callback != "", 0, -1.0)
EndFunction

; The job goes into the DLL's queue and waits there for its start call. kind: 0 fill,
; 1 expel, 2 absorb. A fill for an actor who has the same fill waiting for her turn is
; added to that one, so a mod that sends fills faster than they play does not pile them
; up. There is no limit of ten jobs any more: what the executors can't take yet waits.
int Function EnqueueJob(Actor a, int kind, int poolmask, float amount, float time, String callback, int animate, bool canWait, int hole, float target)
	If !a
		return -1
	EndIf
	If !EngineReady()
		warn("Nothing queued for " + a.GetLeveledActorBase().GetName() + ": FillHerUp.dll is not loaded.")
		return -1
	EndIf
	int id = FHUNative.Enqueue(a, kind, poolmask, amount, time, callback, animate, canWait, hole, target, false)
	If id <= 0
		warn("Failed to queue " + a.GetLeveledActorBase().GetName() + " for processing!")
		return -1
	EndIf
	return id
EndFunction

; TakeThread, ClaimActor and ReleaseActor were the queue before 3.0.0. Nothing calls
; them now; a stack saved by an older version in the middle of queueing still does, and
; the slot it fills hands its job to the DLL (sr_inflateThread.AdoptLegacy).
int Function TakeThread(Actor a)
	int i = 0
	while i < threads.length
		if threads[i].Reserve(i)
			threads[i].ForceRefTo(a)
			return i
		endIf
		i += 1
	endWhile
	warn("Failed to slot " + a.GetLeveledActorBase().GetName() + " for processing!")
	return -1
EndFunction

bool Function ClaimActor(Actor a, int slot)
	If !busyActors
		busyActors = new Actor[32]
	EndIf
	int holder = busyActors.Find(a)
	If holder >= 0 && holder != slot
		return false
	EndIf
	busyActors[slot] = a
	return true
EndFunction

Function ReleaseActor(int slot)
	If busyActors
		busyActors[slot] = None
	EndIf
EndFunction

; The start call for the fills and expulsions queued so far
Function InflateQueued()
	If EngineReady()
		FHUNative.StartQueued(0)
	EndIf
	; the start broadcast of the versions before 3.0.0, still sent for whoever listens
	int eid = ModEvent.Create(START_INFLATION)
	ModEvent.Send(eid)
	Dispatch()
EndFunction

; The start call for the absorptions queued so far
Function AbsorptionQueued()
	If EngineReady()
		FHUNative.StartQueued(1)
	EndIf
	int eid = ModEvent.Create(START_ABSORPTION)
	ModEvent.Send(eid)
	Dispatch()
EndFunction

; Every executor proves it is alive or frees itself (sr_inflateThread.CheckAlive), and
; tells the DLL which job it is on: a job whose stack died otherwise keeps its executor,
; its actor and the actor's animating faction for the rest of the save. Run on every
; load, every MCM close, every game hour while anyone is inflated, and by Reset Actors.
Function CheckThreads()
	bool engine = UseNative()
	int i = threads.length
	while i > 0
		i -= 1
		if threads[i]
			threads[i].CheckAlive()
			if engine
				FHUNative.ReconcileSlot(i, threads[i].CurrentJob())
			endif
		endif
	endWhile
	Dispatch()
EndFunction

; Reset Actors: a job still waiting would land on the actor who was just emptied.
; a = None: everybody's
Function CancelWaitingJobs(Actor a)
	If UseNative()
		FHUNative.CancelJobs(a) ; the ones no executor has taken yet
	EndIf
	int i = threads.length
	while i > 0
		i -= 1
		if threads[i]
			threads[i].CancelWait(a) ; the ones an executor took and has not started
		endif
	endWhile
	Dispatch()
EndFunction

bool Function IsHeldByThread(Actor a)
	int i = threads.length
	while i > 0
		i -= 1
		if threads[i] && threads[i].Holds(a)
			return true
		endif
	endWhile
	return false
EndFunction

Function FlushQueue()
	log("Flushing inflate queue")
	int i = threads.length
	while i > 0
		i -= 1
		threads[i].clear()
	endWhile
EndFunction

Function FertilityEventGo(string eventname, Form akactor, string fatherName, Form father)
	int handle = ModEvent.Create(eventname)
	if (handle)
		ModEvent.Pushform(handle, akactor)
		ModEvent.PushString(handle, fatherName)
		if father
			ModEvent.Pushform(handle, father)
		endif
		ModEvent.Send(handle)
	endIf
EndFunction

Function FertilityChance(Actor a)

int ri = Utility.randomint(1, 100)
if ri > sr_SendingSpermDataChance.getvalue() as int
	return
endif

int fullness = (HeldVaginalPercentage(a) * 100) as int
actor Male = none
int i
	if sr_Fertility.getvalue() == 1
	
	if a == Player
		i = sr_InjectorFormlist.getsize()
		while i > 0
			i -= 1
			Male = sr_InjectorFormlist.getat(i) as actor
			if Male && (Male.GetBaseObject() as Actorbase).getsex() == 0
				FertilityEventGo("FertilityModeAddSperm", a as form, Male.Getleveledactorbase().getname(), Male as form)
				If fullness > sr_SendingSpermDataCriterion.getvalue() as int
					FertilityEventGo("FertilityModeImpregnate", a as form, Male.Getleveledactorbase().getname(), None)
				EndIf
				Utility.wait(1.0)
			endif
		endwhile
	else
		i = FormListCount(a, "sr.inflater.injector")
		while i > 0
			i -= 1
			Male = FormListGet(a, "sr.inflater.injector", i) as Actor
			if Male && (Male.GetActorBase()).getsex() == 0
				log("FertilityModeAddSperm to " + a + " from " + Male)
				FertilityEventGo("FertilityModeAddSperm", a as form, Male.Getleveledactorbase().getname(), Male as form)
				If fullness > sr_SendingSpermDataCriterion.getvalue() as int
					FertilityEventGo("FertilityModeImpregnate", a as form, Male.Getleveledactorbase().getname(), None)
				EndIf
				Utility.wait(1.0)
			endif
		endwhile
	endif

	endif
	
	if sr_BeeingFemale.getvalue() == 1
	
	if a == Player
		i = sr_InjectorFormlist.getsize()
		while i > 0
			i -= 1
			Male = sr_InjectorFormlist.getat(i) as actor
			if Male && (Male.GetBaseObject() as Actorbase).getsex() == 0
				Male.SendModEvent("BeeingFemale", "AddSperm", a.GetFormID())
				Utility.wait(1.0)
			endif
		endwhile
	else
		i = FormListCount(a, "sr.inflater.injector")
		while i > 0
			i -= 1
			Male = FormListGet(a, "sr.inflater.injector", i) as Actor
			if (Male && (Male.GetActorBase()).getsex() == 0) && (Player != Male)
				;debug.notification("yes male")
				log("BeeingFemale AddSperm to " + a + " from " + Male)
				Male.SendModEvent("BeeingFemale", "AddSperm", a.GetFormID())
				Utility.wait(1.0)
			else
				;debug.notification("No male")
			endif
		endwhile
	endif

	If fullness > sr_SendingSpermDataCriterion.getvalue() as int
		a.SendModEvent("BeeingFemale", "CanBecomePregnant", 1)
	EndIf

	endif
EndFunction

State maintenance
	Event OnBeginState()
		log("Starting maintenance")
	EndEvent

	Function ResetActors()
		;
	EndFunction
	
	Function ResetActor(Form f)
		;
	EndFunction

	Function maintenance()
		;
	EndFunction

	Event OnUpdateGameTime()
		;
	EndEvent

	Function RestoreActors()
		;
	EndFunction
	
	Event OnEndState()
		log("Stopping maintenance")
		UnregisterForUpdateGameTime()
	EndEvent
EndState

State MonitoringInflation
	Event OnBeginState()
		log("Starting inflation monitor")
		RegisterForSingleUpdateGameTime(1.0)
	EndEvent

	; Once a game hour, for everyone in the list who is here and not busy: the DLL plans
	; what leaves her (FHUNative.PlanHours: the minimum time, one belly hole per hour, the
	; chance that grows with the fill, plugs, absorbing, digestion), and this queues it.
	; The game sends this once for a wait, a sleep or a journey: the plan covers all of its
	; hours then, and what they took leaves her in one go.
	Event OnUpdateGameTime()
		If FormListCount(self, LEAK_UNEQUIP_LIST) > 0
			RegisterForSingleUpdate(1.0) ; somebody who was away may be here again
		EndIf
		bool anyone = RelistActors()
		int n = FormListCount(self, INFLATED_ACTORS)
		if n > 0
			If dhlpSuspend ; another mod requested a suspend - defer auto-deflation
				If EngineReady()
					FHUNative.SkipHours(None, GameDaysPassed.GetValue()) ; not made up for later
				EndIf
				RegisterForSingleUpdateGameTime(0.5)
				return
			EndIf
			If !EngineReady()
				; FillHerUp.dll is missing: nothing leaves on its own until it is back
				RegisterForSingleUpdateGameTime(1.0)
				return
			EndIf
			float startTime = Utility.GetCurrentGameTime()
			float now = GameDaysPassed.GetValue()
			; Absorb Sperm is the body taking cum up, not an expel: it works from the first
			; tick on and a new creampie only adds to the pool, so the minimum inflation
			; time (which every refill restarts) and the deflate-chance roll don't apply
			int mode = 0
			If sr_OnEventNoDeflation.getvalue() != 0
				mode += 1
			EndIf
			If sr_OnEventAbsorbSperm.getvalue() == 1
				mode += 2
			EndIf
			If sr_OnEventAbsorbSpermOral.getvalue() == 1
				mode += 4
			EndIf
			If config.countSkippedHours
				mode += 8
			EndIf
			bool expelQueued
			bool absorbQueued
			bool several
			Actor a
			int plugged
			int plan
			float[] hours
			float defTime
			While n > 0
				n -= 1
				a = FormListGet(self, INFLATED_ACTORS, n) as Actor
				if a && a.Is3DLoaded() && !a.IsDead() && !a.IsInCombat() && !InScene(a) ; && a.GetCurrentScene() == none - we need it? moved to `isAnimating` function
					plugged = isPlugged(a)
					If a == player
						sr_plugged.setValueInt(plugged)
					EndIf
					plan = 0
					If TakeOver(a) ; not while a job from before 3.0.0 still has her
						hours = FHUNative.PlanHours(a, plugged, now, config.minInflationTime, mode, GetPoolSize(a), GetOralPoolSize(a), config.SpermRemovalAmountVag, config.SpermRemovalAmountAnal, config.SpermRemovalAmountOral, config.digestionRatio)
						If hours && hours.length >= 7
							plan = hours[0] as int
							; more than one job can come out of several hours, and one that may
							; not wait is dropped while another is on her
							several = hours[1] > 1.0
						EndIf
					EndIf
					log("Hourly plan for " + a.GetLeveledActorBase().GetName() + ": " + plan)
					If plan != 0 && several
						log("	" + (hours[1] as int) + " hours went by: vaginal -" + hours[2] + ", anal -" + hours[3] + ", oral -" + hours[4] + ", digestion steps " + (hours[5] as int))
					EndIf

					If Math.LogicalAnd(plan, FHUNative.TICK_FERTILITY()) != 0
						if sr_OnEventSpermNPC.getvalue() == 1 && !(a == player)
							FertilityChance(a)
						elseif sr_OnEventSpermPlayer.getvalue() == 1 && (a == player)
							FertilityChance(a)
						endif
					EndIf

					defTime = Utility.Randomint(2, 4) * config.animMult

					If Math.LogicalAnd(plan, FHUNative.TICK_PLUGGED_VAG()) != 0 && a == Player
						notify("$FHU_PLUGGED_VAG")
					EndIf
					If Math.LogicalAnd(plan, FHUNative.TICK_PLUGGED_ANAL()) != 0 && a == Player
						notify("$FHU_PLUGGED_AN")
					EndIf

					; digestion first: it draws the belly again, which must not happen in the
					; middle of the ramp one of the jobs below starts
					If Math.LogicalAnd(plan, FHUNative.TICK_DIGEST_ORAL()) != 0
						; "Digest Sperm" on - swallowed cum digests and transits to the anal pool over time
						DigestSteps(a, hours[5] as int, hours[6])
					EndIf

					; a job that is not queued here (the queue is full, which takes hundreds
					; of jobs) is simply planned again next hour
					expelQueued = false
					absorbQueued = false
					If Math.LogicalAnd(plan, FHUNative.TICK_EXPEL_VAG()) != 0
						If QueueJob(a, false, VAGINAL, hours[2], defTime, "", 0, several, 0, -1.0) >= 0
							expelQueued = true
						EndIf
					ElseIf Math.LogicalAnd(plan, FHUNative.TICK_ABSORB_VAG()) != 0
						If EnqueueJob(a, 2, VAGINAL, hours[2], defTime, "", 0, several, 0, -1.0) >= 0
							absorbQueued = true
						EndIf
					EndIf

					If Math.LogicalAnd(plan, FHUNative.TICK_EXPEL_ANAL()) != 0
						If QueueJob(a, false, ANAL, hours[3], defTime, "", 0, several, 0, -1.0) >= 0
							expelQueued = true
						EndIf
					ElseIf Math.LogicalAnd(plan, FHUNative.TICK_ABSORB_ANAL()) != 0
						If EnqueueJob(a, 2, ANAL, hours[3], defTime, "", 0, several, 0, -1.0) >= 0
							absorbQueued = true
						EndIf
					EndIf

					If Math.LogicalAnd(plan, FHUNative.TICK_EXPEL_ORAL()) != 0
						If QueueJob(a, false, ORAL, hours[4], defTime, "", 0, several, 0, -1.0) >= 0
							expelQueued = true
						EndIf
					EndIf

					; Started here and not after the loop: FertilityChance waits a second per
					; partner, and a job that waits too long for its start call is dropped.
					; The DLL runs as many at once as there are executors, the rest wait.
					If expelQueued
						InflateQueued()
					EndIf
					If absorbQueued
						AbsorptionQueued()
					EndIf
				ElseIf a == none || a.isDead() || a.isdisabled()
					; dead, deleted, disabled or unloaded: RelistActors puts her back if she returns
					log("Taking an actor off the list who is dead or not here")
					FormListRemoveAt(self, INFLATED_ACTORS, n)
					FormListClear(a, "sr.inflater.injector")
					FormListClear(a, "sr.inflater.analinjector")
				;	FormListRemove(self, INFLATED_ACTORS, FormListGet(self, INFLATED_ACTORS, n), true)
				Else
					log("QueueActor blocked for " + a.GetLeveledActorBase().GetName())
					If a.Is3DLoaded()
						FHUNative.SkipHours(a, now) ; busy; one who is only not here catches up later
					EndIf
				EndIf
			EndWhile

			CheckThreads() ; a job whose stack died is found within the hour, not at the next load
			FHUNative.PruneActors(now)
		;	SendModEvent("dhlp-Resume")
			float duration = (Utility.GetCurrentGameTime() - startTime) * 24
			float nextUpdate = 1.0 - duration
			If nextUpdate < 0.1
				nextUpdate = 0.1
			EndIf
			RegisterForSingleUpdateGameTime(nextUpdate)
		ElseIf anyone
			; only actors who are away or disabled: look again in an hour. One who never comes
			; back is forgotten by PruneActors, 30 days after her last fill.
			FHUNative.PruneActors(GameDaysPassed.GetValue())
			RegisterForSingleUpdateGameTime(1.0)
		Else
			GoToState("")
		EndIf
	EndEvent

	Event OnEndState()
		log("Stopping inflation monitor")
		UnregisterForUpdateGameTime()
	EndEvent
EndState

; The chance per hour that a due pool leaves: a third when empty, up to 90. The hourly
; plan works this out in the DLL now; kept for whoever calls it.
int Function GetDeflateChance(Actor akActor)
	int chance = (HeldInflationPercentage(akActor) + 0.5) as int
	chance += 33
	If chance > 90
		chance = 90
	endIf
;	log("Deflate chance: " + chance)
	return chance
EndFunction

; A flat third on purpose (33, or 34 from half full on): FHU always had it so, and the hourly
; plan in the DLL keeps it (OralLeaveChance). With a chance that grows like the belly's,
; swallowed cum would be gone more than twice as fast
int Function GetOralDeflateChance(Actor akActor)
	int chance = (HeldOralPercentage(akActor) + 0.5) as int
	chance += 33
	If chance > 90
		chance = 90
	endIf
	return chance
EndFunction

Function ResetActors()
        
	String previousState = GetState()
	GoToState("maintenance")

	CancelWaitingJobs(None) ; also for actors who aren't in the list yet

	int n = FormListCount(self, INFLATED_ACTORS)
	bool resetPlayerState = true
	while n > 0
		n -= 1
		Form f = FormListGet(self, INFLATED_ACTORS, n)
		ResetActorState(f)
		if f == player
			resetPlayerState = false
		EndIf
	EndWhile
	FormListClear(self, INFLATED_ACTORS)
	If hasNative
		FHUNative.ForgetAllActors() ; also whoever was not in the list, if she is in memory
	EndIf

	; Make sure player is always reset
	log("Resetting Player...")
	If resetPlayerState
		ResetActorState(player)
	EndIf
	SendPlayerCumUpdate(0.0, true)
	SendPlayerCumUpdate(0.0, false)
	sr_InjectorFormlist.revert()
	CheckThreads()

	notify("$FHU_ACTORS_RESET")

	GoToState("")
EndFunction

Function ResetActorState(Form f)
		Actor a = f as Actor
		String name = "None"
		If(a)
			name = a.GetLeveledActorBase().GetName()
		EndIf
        log("Resetting " + name + ": " + f + "...")
        if a
			SLIFNG.UnregisterMod(a, SLIF_MOD)
        EndIf
        FormListClear(f, "sr.inflater.injector")
        FormListClear(f, "sr.inflater.analinjector")

        ; the DLL first: from then on nothing takes what StorageUtil holds for hers, and a
        ; copy another script is just making (Mirror) ends up empty too
        If a && hasNative
			StopPour(a)
			LeakEnded(a)
			CloseHole(a)
			FHUNative.ForgetActor(a)
        EndIf
        UnsetFloatValue(f, INFLATION_AMOUNT)
        UnsetFloatValue(f, CUM_ANAL)
        UnsetFloatValue(f, CUM_VAGINAL)
        UnsetFloatValue(f, CUM_ORAL)
        UnsetFloatValue(f, LAST_TIME_ANAL)
        UnsetFloatValue(f, LAST_TIME_VAG)
        UnsetFloatValue(f, LAST_TIME_ORAL)
        UnsetFloatValue(f, ORAL_OVERFLOW)
        UnsetIntValue(f, ANIMATING)
        UnsetIntValue(f, ANIMATE_NUM)
;        UnsetFormValue(f, CHEST_ARMOR) ; obsolete
		If(a)
			RemoveAllLeakItems(a) ; restores displaced gear, then sweeps overlays orphaned outside the tracking list
			EquiprandomTongue(a, false)
			a.RemoveSpell(sr_inflateBurstSpell)
			UnencumberActor(a)
			RemoveFaction(a)
			; a fill whose thread died leaves this rank set and every FHU check
			; refuses the actor from then on. A thread still running a job on the
			; actor keeps it: CheckThreads, which Reset Actors runs, frees a dead one
			if !IsHeldByThread(a)
				a.RemoveFromFaction(inflaterAnimatingFaction)
			endif
		EndIf
EndFunction

Function ResetActor(Form f)
        If f as Actor
			CancelWaitingJobs(f as Actor)
        EndIf
        ResetActorState(f)
        FormListRemove(self, INFLATED_ACTORS, f, true)
        If f == player
			SendPlayerCumUpdate(0.0, true)
			SendPlayerCumUpdate(0.0, false)
			sr_InjectorFormlist.revert()
        EndIf
EndFunction

Function UpdateFaction(Actor a)
	If !a.IsInFaction(inflateFaction)
		a.addToFaction(inflateFaction)
	EndIf
	int rank = HeldInflationPercentage(a) as int
	if rank < 0
		rank = 0
	elseif rank > 101
		rank = 101
	endIf
	a.SetFactionRank(inflateFaction, rank)
EndFunction

Function RemoveFaction(Actor a)
	a.RemoveFromFaction(inflateFaction)
	EndImpregnation(a, 1)
	; every caller has both holes empty; anal eggs used to outlive even a reset
	EndImpregnation(a, 2)
EndFunction

Function RemoveAnalFaction(Actor a)
	EndImpregnation(a, 2)
EndFunction

bool Function AddImpregnatedFaction(Actor a)
	If !a.IsInFaction(sr_Impregnated)
		Impregnate(a, 1)
		return false
	else
		return true
	EndIf
EndFunction

bool Function AddImpregnatedAnalFaction(Actor a)
	If !a.IsInFaction(sr_Impregnatedanal)
		Impregnate(a, 2)
		return false
	else
		return true
	EndIf
EndFunction

Function UpdateOralFaction(Actor a)
	If !a.IsInFaction(SR_InflateOralFaction)
		a.addToFaction(SR_InflateOralFaction)
	EndIf
	int rank = (HeldOralPercentage(a) * 100.0) as int ; the share as a percentage, like the belly's rank
	if rank < 0
		rank = 0
	elseif rank > 101
		rank = 101
	endIf
	a.SetFactionRank(SR_InflateOralFaction, rank)
EndFunction

Function RemoveOralFaction(Actor a)
	a.RemoveFromFaction(SR_InflateOralFaction)
EndFunction

Function PlayerInflationDone(Form a, float startVag, float startAn, float startOr)
	if a != player
		return
	EndIf
	UnregisterForModEvent("fhu.playerInflated")
	
	log("PlayerInflationDone()")
	int n = currentActors.length
	log(n + " actors")
	while n > 0
		n -= 1
		If currentActors[n] != none && currentActors[n] != player && currentActors[n].haskeyword(ActorTypeNPC)
			ApplyCumEffect(currentActors[n].GetLeveledActorBase().GetRace(), currentType, startVag, startAn, startOr)
		Elseif currentActors[n] != none && currentActors[n] != player && !currentActors[n].haskeyword(ActorTypeNPC)
			int craceIdx = GetCreatureRaceint(currentActors[n])
			If craceIdx >= 0
				ApplyCreatureCumEffect(sr_CreatureRaceList.getat(craceIdx) as race, currentType, startVag, startAn, startOr)
			EndIf
		EndIf

	EndWhile
	currentType = 0
	currentActors = new Actor[1]
EndFunction

Function ApplyCreatureCumEffect(Race rce, int pool, float startVag, float startAn, float startOr)
	if rce == None
		warn("Tried to apply creature cum effect with no race (unlisted creature).")
		return
	EndIf
	if pool <= 0
		warn("Tried to apply cum effect without a pool.")
		return
	EndIf
	log("Trying to apply cum effect for " + rce.GetName() + "; startVag=" + startVag + "; startAn=" + startAn + "; startOr=" + startOr)
	int n = FormListCount(rce, CREATURERACE_CUM_EFFECTS)
	log("Found " + n + " effects.")
	if n < 1
		return
	EndIf
	;Spell theSpell = FormListGet(rce, CREATURERACE_CUM_EFFECTS, Utility.RandomInt(0, n  - 1)) as Spell
	;log("Applying " + theSpell.GetName())
	
	bool isVaginal = false
	bool isAnal = false
	bool isOral = false
	if(Math.LogicalAnd(pool, ANAL) && !Math.LogicalAnd(pool, VAGINAL))
		isAnal = true
	elseIf(!Math.LogicalAnd(pool, ANAL) && Math.LogicalAnd(pool, VAGINAL))
		isVaginal = true
	ElseIf (Math.LogicalAnd(pool, ANAL) || Math.LogicalAnd(pool, VAGINAL)); both
		isAnal = Utility.RandomInt(0,1) == 1
		isVaginal = !isAnal
	EndIf

	If isAnal || isVaginal ;No Oral state is needed. Oral is Wip
		Spell theSpell = FormListGet(rce, CREATURERACE_CUM_EFFECTS, Utility.RandomInt(0, n  - 1)) as Spell
		log("Applying " + theSpell.GetName())
		player.AddSpell(theSpell, abVerbose = false)
		int evnt = ModEvent.Create("fhu.playerCumEffectStart")
		If isAnal
			ModEvent.pushFloat(evnt, startAn)
		Else
			ModEvent.pushFloat(evnt, startVag)
		EndIf
		ModEvent.pushBool(evnt, isAnal)
		ModEvent.pushForm(evnt, theSpell) 
		Utility.Wait(0.75)
		ModEvent.Send(evnt)
	EndIf
EndFunction

Function ApplyCumEffect(Race rce, int pool, float startVag, float startAn, float startOr)
	if pool <= 0 
		warn("Tried to apply cum effect without a pool.")
		return
	EndIf
	log("Trying to apply cum effect for " + rce.GetName() + "; startVag=" + startVag + "; startAn=" + startAn + "; startOr=" + startOr)
	int n = FormListCount(rce, RACE_CUM_EFFECTS)
	log("Found " + n + " effects.")
	if n < 1
		return
	EndIf
	;Spell theSpell = FormListGet(rce, RACE_CUM_EFFECTS, Utility.RandomInt(0, n  - 1)) as Spell
	;log("Applying " + theSpell.GetName())
	
	bool isVaginal = false
	bool isAnal = false
	bool isOral = false
	if(Math.LogicalAnd(pool, ANAL) && !Math.LogicalAnd(pool, VAGINAL))
		isAnal = true
	elseIf(!Math.LogicalAnd(pool, ANAL) && Math.LogicalAnd(pool, VAGINAL))
		isVaginal = true
	ElseIf (Math.LogicalAnd(pool, ANAL) || Math.LogicalAnd(pool, VAGINAL)); both
		isAnal = Utility.RandomInt(0,1) == 1
		isVaginal = !isAnal
	EndIf
	
	If isAnal || isVaginal ;No Oral state is needed. Oral is Wip
		Spell theSpell = FormListGet(rce, RACE_CUM_EFFECTS, Utility.RandomInt(0, n  - 1)) as Spell
		log("Applying " + theSpell.GetName())
		player.AddSpell(theSpell, abVerbose = false)
		int evnt = ModEvent.Create("fhu.playerCumEffectStart")
		If isAnal
			ModEvent.pushFloat(evnt, startAn)
		Else
			ModEvent.pushFloat(evnt, startVag)
		EndIf
		ModEvent.pushBool(evnt, isAnal)
		ModEvent.pushForm(evnt, theSpell) 
		Utility.Wait(0.75)
		ModEvent.Send(evnt)
	EndIf
EndFunction

Function SendPlayerCumUpdate(float current, bool isAnal)
	int evnt = ModEvent.Create("fhu.playerCumUpdate")
	ModEvent.PushFloat(evnt, current)
	ModEvent.PushBool(evnt, isAnal)
	ModEvent.Send(evnt)
EndFunction

Function StripActor(Actor akActor)
	If config.strip
		log("StripActor " + akActor)
		UnequipArmor(akActor)
	endIf
EndFunction

; Unused
;Function StripCover(Actor akActor, bool isAnal)
;	If config.strip
;		int slot = 0x1000000
;		If isAnal
;			slot = 0x40000
;		EndIf
;		Form current = SexLab.StripSlot(akActor, slot)
;		If current
;			SetFormValue(akActor, COVER_PIECE, current)
;		EndIf
;	EndIf
;EndFunction

Function UnstripActor(Actor akActor)
	;log("UnstripActor " + akActor)
	EquipArmor(akActor)
EndFunction

Function UnequipArmor(Actor target)
	UncoverHole(target, 0)
EndFunction

; What StripActor does for one leak: only the hole it runs out of. True when something came off
bool Function StripForLeak(Actor akActor, int CumType)
	return config.strip && UncoverHole(akActor, CumType) > 0
EndFunction

; Takes off what lies on a hole (1 vaginal, 2 anal, 0 either) and nothing else; EquipArmor
; puts it back. Returns how many items came off
int Function UncoverHole(Actor target, int hole)
	If !hasNative || !target
		return 0
	EndIf
	Form[] items = FHUNative.FindCovering(target, hole)
	If !items ; nothing found arrives as None
		return 0
	EndIf
	int taken = 0
	int i = 0
	While i < items.Length
		; the leak item and the tongue FHU itself put on her stay
		If items[i] && FormListFind(target, "sr.inflater.equipped_leak", items[i]) == -1 && FormListFind(target, "sr.inflater.equipped_tongue", items[i]) == -1
			log("UncoverHole " + hole + " of " + target + ": " + items[i])
			FormListAdd(target, "sr.inflater.unequipped", items[i], false)
			target.UnequipItem(items[i], false, true)
			taken += 1
		EndIf
		i += 1
	EndWhile
	return taken
EndFunction

Function EquipArmor(Actor target)

	int i = FormListCount(target, "sr.inflater.unequipped")

	while(i > 0)
		i -= 1
		Armor curr_armor = FormListGet(target, "sr.inflater.unequipped", i) as Armor
		if curr_armor && !target.IsEquipped(curr_armor)
			If target.GetItemCount(curr_armor) > 0 ; equipping what she gave away would make a new one
				log("EquipArmor to " + target + ": " + curr_armor)
				Target.EquipItemEx(curr_armor, 0, false, false) ; EquipItem leaves a player-made enchantment off
			Else
				log("EquipArmor to " + target + ": " + curr_armor + " failed by !inInventory")
			EndIf
		Else
			if(!curr_armor)
				log("EquipArmor to " + target + ": " + curr_armor + " failed by !curr_armor")
			endif
			if(target.IsEquipped(curr_armor))
				log("EquipArmor to " + target + ": " + curr_armor + " failed by IsEquipped")
			endif
		endif
		FormListRemoveAt(target, "sr.inflater.unequipped", i)
	endwhile
	; no FormListClear: a leak that started meanwhile may have added what it took off
	RemoveLeak(target)
	;/ i = FormListCount(target, "sr.inflater.equipped_leak") /;
	;/ while(i > 0) /;
		;/ i -= 1 /;
		;/ Armor leak = FormListGet(target, "sr.inflater.equipped_leak", i) as Armor /;
		;/ target.unequipItem(leak, abSilent=true) /;
		;/ target.removeItem(leak, 99, true) /;
	;/ endwhile /;
	;/ FormListClear(target, "sr.inflater.equipped_leak") /;
EndFunction

Function RemoveLeak(Actor target)
	int i = FormListCount(target, "sr.inflater.equipped_leak")
	while(i > 0)
		i -= 1
		Armor leak = FormListGet(target, "sr.inflater.equipped_leak", i) as Armor
		target.unequipItem(leak, abSilent=true)
		target.removeItem(leak, 99, true)
	endwhile
	FormListClear(target, "sr.inflater.equipped_leak")
EndFunction

Function RemoveLeakItem(Actor target, Armor leak)
	If leak && target.GetItemCount(leak) > 0
		target.unequipItem(leak, abSilent=true)
		target.removeItem(leak, 99, true)
	EndIf
EndFunction

; 1.0.x could also equip the items of TullAnimatedCreampie.esp. Whoever still wore one when
; the game was saved is in this list, and nothing else would take it off her any more.
Function RemoveCreampieItems()
	String wearers = "sr.inflater.tull.unequip.list"
	int n = FormListCount(self, wearers)
	If n <= 0
		return
	EndIf
	log("Taking Animated Creampie items off " + n + " actors")
	Armor vag = Game.GetFormFromFile(0x00000807, "TullAnimatedCreampie.esp") as Armor
	Armor an = Game.GetFormFromFile(0x00000809, "TullAnimatedCreampie.esp") as Armor
	Armor ora = Game.GetFormFromFile(0x00000803, "TullAnimatedCreampie.esp") as Armor
	Actor a
	While n > 0
		n -= 1
		a = FormListGet(self, wearers, n) as Actor
		If a
			RemoveLeakItem(a, vag)
			RemoveLeakItem(a, an)
			RemoveLeakItem(a, ora)
			UnsetFloatValue(a, "sr.inflater.tull.unequip.at")
		EndIf
	EndWhile
	FormListClear(self, wearers)
EndFunction

; unused does nothing. It stays because a script call that 1.0.x was in the middle of when
; the game was saved passes it, and the game refuses a call with another number of arguments.
Function RemoveAllLeakItems(Actor target, bool unused = true)
	; Failsafe cleanup that does not depend on the "sr.inflater.equipped_leak"
	; tracking list - a leak overlay orphaned by an interrupted cycle can only
	; be found by checking every known leak item directly.
	; restore gear a prior cycle displaced; EquipArmor equips over the worn
	; overlay (no naked frame) and ends with RemoveLeak for the tracked items
	EquipArmor(target)
	SweepLeakItems(target)
	; cancel any pending silent-drip removal - the overlay it targets is gone now
	UnsetFloatValue(target, LEAK_UNEQUIP_AT)
	UnsetIntValue(target, PPA_BARE)
	UnsetFloatValue(target, PPA_BARE_HELD)
	FormListRemove(self, LEAK_UNEQUIP_LIST, target, true)
EndFunction

; RemoveAllLeakItems, but who is still undressed for a leak stays so: OnUpdate dresses her
Function SweepUnlessBare(Actor target)
	If GetIntValue(target, PPA_BARE) > 0 && GetFloatValue(target, LEAK_UNEQUIP_AT) > Utility.GetCurrentGameTime()
		RemoveLeak(target)
		SweepLeakItems(target)
	Else
		RemoveAllLeakItems(target)
	EndIf
EndFunction

; Every leak item and tongue of Fill Her Up she has, in the tracking lists or not
Function SweepLeakItems(Actor target)
	RemoveLeakItem(target, sr_VagLeak)
	RemoveLeakItem(target, sr_vagLeakBeast)
	RemoveLeakItem(target, sr_vagLeakRotten)
	RemoveLeakItem(target, sr_vagLeakGreen)
	RemoveLeakItem(target, sr_AnalLeak)
	RemoveLeakItem(target, sr_analLeakBeast)
	RemoveLeakItem(target, sr_analLeakRotten)
	RemoveLeakItem(target, sr_analLeakGreen)
	RemoveLeakItem(target, sr_OralLeak)
	RemoveLeakItem(target, sr_OralLeakBeast)
	RemoveLeakItem(target, sr_OralLeakGreen)
	RemoveLeakItem(target, sr_OralLeakRotten)
	RemoveLeakItem(target, sr_ThickCum)
	RemoveLeakItem(target, sr_ThickCumGreen)
	RemoveLeakItem(target, sr_ChaurusEggs)
	RemoveLeakItem(target, sr_ChaurusLarvaeEggs)
	RemoveLeakItem(target, sr_SpiderEggs)
	RemoveLeakItem(target, sr_SprigganSlug)
	RemoveLeakItem(target, sr_AtronachStones)
	RemoveLeakItem(target, sr_AshHopperEggs)
	; tongue overlays orphaned outside the "sr.inflater.equipped_tongue" list
	RemoveLeakItem(target, sr_linga1armor)
	RemoveLeakItem(target, sr_linga2armor)
	RemoveLeakItem(target, sr_linga3armor)
	RemoveLeakItem(target, sr_linga4armor)
	RemoveLeakItem(target, sr_linga5armor)
	RemoveLeakItem(target, sr_linga6armor)
	RemoveLeakItem(target, sr_linga7armor)
	RemoveLeakItem(target, sr_linga8armor)
	RemoveLeakItem(target, sr_linga9armor)
	RemoveLeakItem(target, sr_linga10armor)
	FormListClear(target, "sr.inflater.equipped_tongue")
EndFunction

Function StopExpelSpell(Actor a)
	if sr_ExpelCumMGEF && a.HasMagicEffect(sr_ExpelCumMGEF) ; guard: property is None on saves that predate its assignment
		a.RemoveSpell(sr_expelcumspell)
	endif
EndFunction

Function EncumberActor(Actor a)
	If !config.encumber || a == None
		return
	EndIf
	int fullness = a.GetFactionRank(inflateFaction)
	Spell wanted = None
	If fullness > 86
		wanted = encumber25
	ElseIf fullness > 72
		wanted = encumber20
	ElseIf fullness > 58
		wanted = encumber15
	ElseIf fullness > 44
		wanted = encumber10
	ElseIf fullness > 20
		wanted = encumber05
	EndIf
	; the tier is already on: leave it. The old remove-everything-then-re-add of the
	; very spell the actor held is what needed a 2 s wait (and held the caller, the
	; hourly tick included, for those 2 s per actor)
	If wanted && a.HasSpell(wanted)
		return
	EndIf
	UnencumberActor(a)
	If wanted
		a.AddSpell(wanted, false)
	EndIf
EndFunction

Function UnencumberActor(Actor a)
	If a == None
		return
	EndIf
	a.RemoveSpell(encumber05)
	a.RemoveSpell(encumber10)
	a.RemoveSpell(encumber15)
	a.RemoveSpell(encumber20)
	a.RemoveSpell(encumber25)
EndFunction

Function UnencumberAllActors()
	int n = FormListCount(self, INFLATED_ACTORS) 
	while n > 0
		n -= 1
		Actor a = FormListGet(self, INFLATED_ACTORS, n) as Actor
		UnencumberActor(a)
	EndWhile
EndFunction

Function EncumberAllActors()
	int n = FormListCount(self, INFLATED_ACTORS) 
	while n > 0
		n -= 1
		Actor a = FormListGet(self, INFLATED_ACTORS, n) as Actor
		EncumberActor(a)
	EndWhile
EndFunction


; a moan of her own voice pack, stronger the fuller she is
Function Moan(Actor akActor)
	sr_IntAudioUtil.PlayMoan(akActor, ( HeldInflationPercentage(akActor) + 0.5 ) as int)
EndFunction

; -------
; Helpers
; -------

int function GetAvailableExpelPool(Actor a)
	return GetintValue(a, EXPEL_SWITCH)
	;{0: expel available 1: expel unavailable 2: auto deflate unavailable as well}
	;Abort - {0: expel available 1: vaginal expel unavailable 2: Anal expel unavailable 3: both vaginal and anal unavailable 4: Oral expel unavailable 5: vaginal + oral unavailable 6: anal + oral unavailable 9: All the holes unavailable}
endfunction

float Function GetOralPoolSize(Actor a)
	return config.OralmaxInflation
EndFunction

float Function GetPoolSize(Actor a)
	return config.maxInflation
EndFunction

; What she holds
float Function GetOralCum(Actor a)
	return PoolValue(a, 2, CUM_ORAL)
EndFunction

float Function GetAnalCum(Actor a)
	return PoolValue(a, 1, CUM_ANAL)
EndFunction

float Function GetVaginalCum(Actor a)
	return PoolValue(a, 0, CUM_VAGINAL)
EndFunction

; ---- for the meters of other mods ---------------------------------------------------
; GetAnalPercentage, GetVaginalPercentage, GetOralPercentage and GetInflationPercentage are
; what a widget of another mod reads (SL Widgets does). The pools lose what an expulsion
; takes in one step at its end, so such a widget stood still until then. Now these four
; fall while the cum leaves: the expulsion says how much has left so far (Leaving) and they
; are less by it. Nothing else moves: the pools, their StorageUtil copy and all that FHU
; counts with keep the amount until the end. FHU itself reads the Held ones below.
float Function GetAnalPercentage(Actor a)
	return MeterValue(a, 1, CUM_ANAL) / GetPoolSize(a)
EndFunction

float Function GetVaginalPercentage(Actor a)
	return MeterValue(a, 0, CUM_VAGINAL) / GetPoolSize(a)
EndFunction

float Function GetOralPercentage(Actor a)
	return MeterValue(a, 2, CUM_ORAL) / GetOralPoolSize(a)
EndFunction

; PoolValue, as a meter shows it
float Function MeterValue(Actor a, int index, String oldKey)
	If UseNative() && TakeOver(a)
		return FHUNative.GetMeter(a, index)
	EndIf
	return GetFloatValue(a, oldKey)
EndFunction

; The same numbers as FHU counts with them: what she holds, also while some of it is on
; its way out. The vaginal and the oral one are shares of their pool, 0 to 1 (as the public
; ones are); only the inflation one is a percentage, 0 to 100
float Function HeldVaginalPercentage(Actor a)
	return GetVaginalCum(a) / GetPoolSize(a)
EndFunction

float Function HeldOralPercentage(Actor a)
	return GetOralCum(a) / GetOralPoolSize(a)
EndFunction

float Function HeldInflationPercentage(Actor a)
	return ((GetInflation(a)) / (config.maxInflation)) * 100.0
EndFunction

; An expulsion under way: amount has left hole 1 / 2 / 3 so far. Called about once a
; second; 0 ends it, and so does the drain that takes the amount out of the pool
; (FHUNative.Drain). For the player, every METER_EVERY-th call also tells other mods' meters
; to look again: fhu.playerCumUpdate is what they refresh on. It carries what the pool
; holds, as it always did, so nothing that acts on the number sees a change.
int Property METER_EVERY = 2 autoreadonly hidden
int meterBeat = 0
Function Leaving(Actor a, int hole, float amount)
	If !a || !UseNative()
		return
	EndIf
	FHUNative.SetLeaving(a, hole, amount)
	If a != player || amount <= 0.0
		return
	EndIf
	meterBeat += 1
	If meterBeat < METER_EVERY
		return
	EndIf
	meterBeat = 0
	If hole == 2
		SendPlayerCumUpdate(GetAnalCum(a), true)
	Else
		SendPlayerCumUpdate(GetVaginalCum(a), false)
	EndIf
EndFunction

; belly growth was switched on or off: bring everyone in line, nobody has to be reset
Function ApplyAllBellies()
	Actor a
	int n = FormListCount(self, INFLATED_ACTORS)
	while n > 0
		n -= 1
		a = FormListGet(self, INFLATED_ACTORS, n) as Actor
		If a
			ApplyBellyMorphs(a)
		EndIf
	endWhile
	If FormListFind(self, INFLATED_ACTORS, player) < 0
		ApplyBellyMorphs(player)
	EndIf
EndFunction

; Bring the belly in line with what is in her now.
Function ApplyBellyMorphs(Actor a)
	SlifBelly(a, GetInflation(a) + GetOralCum(a), BELLY_SECONDS)
EndFunction

; Resolve oral cum that overflowed the oral pool this scene (queued in ORAL_OVERFLOW).
; The overflow is pushed down into the anal pool (up to that pool's remaining room).
Function HandleOralOverflow(Actor a)
	If !a || !UseNative() || !TakeOver(a)
		return ; ImportActor comes here again when an older version's job lets her go
	EndIf
	; one step in the DLL: the overflow leaves its queue and the anal pool takes what it
	; has room for, up to the same limit Inflate fills to (the pool size * BURST_MULT)
	float[] r = FHUNative.ResolveOverflow(a, GameDaysPassed.GetValue(), GetPoolSize(a))
	If !r || r.length < 4 || r[0] <= 0.0
		return ; nothing was waiting
	EndIf
	Mirror(a)

	If r[1] <= 0.0
		return ; both holes already full - nowhere for it to go
	EndIf
	If a == player
		SendPlayerCumUpdate(r[2], true) ; keep the player's anal cum HUD in sync
	EndIf
	; she may have been emptied, and taken off the list, since the fill that overflowed
	FormListAdd(self, INFLATED_ACTORS, a, false)
	If GetState() == ""
		GoToState("MonitoringInflation")
	EndIf
	ApplyBellyMorphs(a)
	UpdateFaction(a)
	EncumberActor(a)
EndFunction

; Digestion sim: move a portion of an actor's swallowed (oral) cum into the anal
; pool over time. Gated by the "Digest Sperm" toggle in the passive game-time tick.
;
; Anal-full handling: the transit portion is limited by the remaining anal pool
; capacity. If the gut is full it backs up - only the absorbed share leaves the
; oral pool and the transit part waits in the mouth until anal space frees up. With
; ratio at 100% and a full anal pool, oral digestion stalls entirely until then.
; (The anal timer is only started if it isn't running: digestion ticks every hour, and
; starting it again each time would starve auto-deflation.)
Function DigestOral(Actor a)
	DigestSteps(a, 1, GameDaysPassed.GetValue())
EndFunction

; Several hours of it at once. at: the game day of the first, which starts the anal timer
; if it was not running
Function DigestSteps(Actor a, int steps, float at)
	If !a || !UseNative() || !TakeOver(a)
		return
	EndIf
	; in the DLL, at the same rate as the normal oral drain
	float[] r = FHUNative.Digest(a, config.SpermRemovalAmountOral, config.digestionRatio, at, GetPoolSize(a), steps)
	If !r || r.length < 5 || r[0] <= 0.0
		return ; nothing swallowed
	EndIf
	Mirror(a)
	If r[1] > 0.0 && a == player
		SendPlayerCumUpdate(r[3], true) ; keep the player's anal cum HUD in sync
	EndIf

	ApplyBellyMorphs(a)
	log("Digestion: " + a.GetLeveledActorBase().GetName() + " oral -" + r[2] + " (anal +" + r[1] + ", absorbed " + (r[2] - r[1]) + ")")
	If DelistIfEmpty(a)
		return ; the last of it was absorbed
	EndIf
	UpdateFaction(a)
	UpdateOralFaction(a)
	EncumberActor(a)
EndFunction

float Function GetTimeScale()
	GlobalVariable ts = Game.GetForm(0x0000003A) as GlobalVariable ; Skyrim.esm TimeScale
	If ts && ts.GetValue() > 0.0
		return ts.GetValue()
	EndIf
	return 20.0 ; vanilla default; also guards a frozen or unresolvable timescale
EndFunction

Function ScheduleLeakUnequip(Actor akActor)
	; timed removal for the silent-leak drip overlay. The setting is REAL seconds; the
	; deadline is stored in game time so it survives save/load (real time restarts every
	; session), hence the timescale conversion here and back again in OnUpdate
	if !akActor
		return
	endif
	SetFloatValue(akActor, LEAK_UNEQUIP_AT, Utility.GetCurrentGameTime() + ((config.silentLeakSeconds * GetTimeScale()) / 86400.0))
	FormListAdd(self, LEAK_UNEQUIP_LIST, akActor, false)
	RegisterForSingleUpdate(1.0)
EndFunction

Event OnUpdate()
	int m = FormListCount(self, LEAK_UNEQUIP_LIST)
	if m <= 0
		return
	endif

	float now = Utility.GetCurrentGameTime()
	float nextWait = 0.0
	bool hasPending = false

	while m > 0
		m -= 1
		Actor a = FormListGet(self, LEAK_UNEQUIP_LIST, m) as Actor
		if !a
			; not in memory: she keeps her place, and is dressed at the next look after she is
			; back. Somebody who was deleted never is, so a long list lets them go
			if m >= 32
				FormListRemoveAt(self, LEAK_UNEQUIP_LIST, m)
			endif
		else
			float due = GetFloatValue(a, LEAK_UNEQUIP_AT)
			int bare = GetIntValue(a, PPA_BARE)
			if due <= 0.0 || now >= due || (bare > 0 && !StillLeaks(a, bare))
				if a.IsInFaction(inflaterAnimatingFaction) || (bare > 0 && InScene(a))
					; a new cycle is running - it manages the overlays now; check back shortly.
					; In a scene nobody wants her clothes back on either
					if !hasPending || nextWait > 2.0
						nextWait = 2.0
						hasPending = true
					endif
				else
					; off the books first and by name: dressing takes a while, and a leak that
					; starts meanwhile puts her, or somebody else, on the list again
					UnsetFloatValue(a, LEAK_UNEQUIP_AT)
					UnsetIntValue(a, PPA_BARE)
					UnsetFloatValue(a, PPA_BARE_HELD)
					FormListRemove(self, LEAK_UNEQUIP_LIST, a, true)
					UnstripActor(a) ; restore displaced gear and remove the lingering drip
				endif
			else
				float remaining = ((due - now) * 86400.0) / GetTimeScale() ; game-time delta back to real seconds
				if bare > 0 && remaining > 1.0
					remaining = 1.0 ; to see whether the hole has run out
				endif
				if !hasPending || remaining < nextWait
					nextWait = remaining
					hasPending = true
				endif
			endif
		endif
	endWhile

	if hasPending
		if nextWait < 1.0
			nextWait = 1.0
		endif
		RegisterForSingleUpdate(nextWait)
	endif
EndEvent


float Function GetTotalCum(Actor a)
	; vaginal + anal only - this is what the burst effect can actually deflate (it
	; targets those pools). The burst *trigger* separately accounts for oral; oral
	; itself drains on its own timer, so it is not included here.
	return GetAnalCum(a) + GetVaginalCum(a)
EndFunction

; Whether female/female (and futa) partners count as cum sources. SexLab p+ ships
; the AllowFFCum property but hides its MCM toggle, so honor FHU's own option too.
bool Function IsFFCumAllowed()
	return config.allowFFCum || (sexlab && sr_IntSexLab.AllowsFFCum(sexlab))
EndFunction

; The vaginal + anal belly as last drawn (behind the pools while a fill ramps)
float Function GetInflation(Actor a)
	return PoolValue(a, 3, INFLATION_AMOUNT)
EndFunction

; For the meters of other mods: it falls while cum leaves (see GetAnalPercentage). FHU
; itself counts with HeldInflationPercentage
float Function GetInflationPercentage(Actor a)
	return ((MeterValue(a, 3, INFLATION_AMOUNT)) / (config.maxInflation)) * 100.0
EndFunction

Function notify(String msg)
	Debug.Notification(msg)
EndFunction

; -1 	- DDi not installed
;  0	- Not plugged
;  1 	- Vaginal plug
;  2 	- Anal plug
;  3 	- Both plugs
int Function isPlugged(Actor akActor);4Oral is not ready WIP
	if !zad
		return -1
	EndIf

	bool slaVaginal = WearsOne(akActor, SLA_VaginalBeads)
	If WearsOne(akActor, SLA_AnalPlug) && (slaVaginal || SexOf(akActor) == 0)
		return 3
	endif

	If akActor.WornHasKeyword(zad_DeviousPlugAnal) && (akActor.WornHasKeyword(zad_DeviousPlugVaginal) || SexOf(akActor) == 0)
		return 3
	ElseIf akActor.WornHasKeyword(zad_DeviousPlugVaginal) || slaVaginal
		return 1
	ElseIf akActor.WornHasKeyword(zad_DeviousPlugAnal) || WearsOne(akActor, SLA_AnalPlug) || WearsOne(akActor, SLA_AnalPlugBeads) || WearsOne(akActor, SLA_AnalPlugTail)
		return 2
	Else
		return 0
	EndIf		
EndFunction

; akKeyword may be None: its mod is not installed
bool Function WearsOne(Actor akActor, Keyword akKeyword)
	return akKeyword && akActor.WornHasKeyword(akKeyword)
EndFunction

int Function isGagged(Actor akActor);0 = Not gagged, 1 = PermitOral Gagged, 2 = Gagged
	If akActor.WornHasKeyword(zad_DeviousGag)
		if akActor.WornHasKeyword(zad_PermitOral)
			return 1
		else
			return 2
		endif
	else
		return 0
	endif
Endfunction

bool Function isFilledAndPlugged(Actor akActor)
	int plugged = isPlugged(akActor)
	if plugged <= 0 || akActor.GetFactionRank(inflateFaction) <= 0
		return false
	EndIf
	
	return plugged == 3 || ( plugged == 1 && GetVaginalCum(akActor) > 0.0 ) || ( plugged == 2 && GetAnalCum(akActor) > 0.0 )
EndFunction

bool Function IsFilledAndPluggedType(Actor akActor, int type)
	int plugged = isPlugged(akActor)
	If plugged > 0 && akActor.GetFactionRank(inflateFaction) > 0
		return (plugged == 3 && type == 3) || (plugged == 1 && type == 1 && GetVaginalCum(akActor) > 0.0) || (plugged == 2 && type == 2 && GetAnalCum(akActor) > 0.0)
	EndIf
	return false
EndFunction

bool Function isBelted(Actor akActor, int h)
	if !zad
		return false
	EndIf

	if h == 1
		return akActor.WornHasKeyword(zad_DeviousBelt)
	ElseIf h == 2
		return akActor.WornHasKeyword(zad_DeviousBelt) && !akActor.WornHasKeyword(zad_PermitAnal)
	EndIf
	return false
EndFunction

; 0 - Neither, no cum
; 1 - Vaginal
; 2 - Anal
; 3 - Oral
int Function GetMostRecentInflationType(Actor a)
	float vag = GetVaginalCum(a)
	float an = GetAnalCum(a)
	float ora = GetOralCum(a)
	
	If an > 0.0 || vag > 0.0 || ora > 0.0
		If vag > an
			if ora > vag
				return 3
			else
				return 1
			endif
		Else
			if ora > 0.0
				return 3
			else
				return 2
			endif
		EndIf
	Else
		return 0
	EndIf	
EndFunction

int Function GetMoreInflationType(Actor a, int itype);exclude type 1: Vaginal 2: Anal 3: Oral

	float vag = GetVaginalCum(a)
	float an = GetAnalCum(a)
	float ora = GetOralCum(a)

	if itype == 1
		If an > 0.0 || ora > 0.0
			if an >= ora
				return 2
			elseif an < ora
				return 3
			endif
		else
			return 0
		endif
	elseif itype == 2
		If vag > 0.0 || ora > 0.0
			if vag >= ora
				return 1
			elseif vag < ora
				return 3
			endif
		else
			return 0
		endif
	elseif itype == 3
		If vag > 0.0 || an > 0.0
			if vag >= an
				return 1
			elseif vag < an
				return 2
			endif
		else
			return 0
		endif
	endif

EndFunction

float Function GetHoursSinceLastInflation(Actor a)
	float an = LastFillTime(a, 2)
	float vag = LastFillTime(a, 1)
	float ora = LastFillTime(a, 3)
	
	If an > 0.0 || vag > 0.0 || ora > 0.0
		If vag > an
			if ora > vag
				return (GameDaysPassed.GetValue() - ora) * 24
			else
				return (GameDaysPassed.GetValue() - vag) * 24
			endif
		Else
			if ora > an
				return (GameDaysPassed.GetValue() - ora) * 24
			else
				return (GameDaysPassed.GetValue() - an) * 24
			endif
		EndIf
	Else
		return -1.0
	EndIf	
EndFunction

float Function GetHoursSinceInflation(Actor a, int type)
	If type == 1
		float vag = LastFillTime(a, 1)
		If vag > 0.0 
			return (GameDaysPassed.GetValue() - vag) * 24
		Else
			return -1.0
		EndIf
	ElseIf type == 2
		float an = LastFillTime(a, 2)
		If an > 0.0 
			return (GameDaysPassed.GetValue() - an) * 24
		Else
			return -1.0
		EndIf
	ElseIf type == 3
		return GetHoursSinceLastInflation(a)
	Elseif type == 4
		float ora = LastFillTime(a, 3)
		If ora > 0.0
			return (GameDaysPassed.GetValue() - ora) * 24
		Else
			return -1.0
		EndIf
	Else
		return -1.0
	EndIf
EndFunction

Function log(String msg, int lvl = 0)
	If config.logging
		Debug.Trace("[FillHerUp]: " + msg)
	EndIf
	If sr_debug.getValueInt() == 1
		MiscUtil.PrintConsole("[FillHerUp]: " + msg)
	EndIf
EndFunction

Function logAndPrint(String msg, int lvl = 0)
	If config.logging
		Debug.Trace("[FillHerUp]: " + msg)
		MiscUtil.PrintConsole("[FillHerUp]: " + msg)
	EndIf
EndFunction

Function warn(String msg)
	log(" - Warning - " + msg)
EndFunction

Function error(String msg)
	log(" ================================================================")
	log(" == ERROR == " + msg)
	log(" ================================================================")
EndFunction

; ---- the belly --------------------------------------------------------------------
; SLIF NG shapes it (required since 3.0.0). FHU sends ONE value on the slif_belly key,
; once per change: the engine ramps it there by itself, off the VM, and turns it into the
; sliders of that actor's body. It also keeps the value of an actor who is not here and
; applies it when she comes back.

; amount = all that is in her (vaginal + anal + oral); seconds = how long the change
; should take (0 = land at once). Nothing left, or belly growth switched off: FHU's value
; is taken away.
Function SlifBelly(Actor a, float amount, float seconds)
	If !a
		return
	EndIf
	If amount <= 0.0 || !config.bellyScale
		SLIFNG.UnregisterNode(a, SLIF_BELLY, SLIF_MOD)
		return
	EndIf
	float target = 1.0 + amount * SLIF_UNIT
	float increment = 100.0 ; one step covers the whole distance
	If seconds > 0.0
		float delta = Math.abs(target - SLIFNG.GetValue(a, SLIF_MOD, SLIF_BELLY, 1.0))
		If delta < 0.01
			return ; it is there already, or on its way there
		EndIf
		increment = delta / (seconds * 4.0) ; the engine steps once per quarter second
		If increment < 0.01
			increment = 0.01
		EndIf
	EndIf
	SLIFNG.Inflate(a, SLIF_MOD, SLIF_BELLY, target, -1.0, -1.0, -1.0, increment, "")
EndFunction

; Up to 1.0.7 FHU could also shape the belly by itself, with RaceMenu sliders or a scaled
; belly bone under the two keys below, or send its sliders to SLIF one by one. All of that
; would add to the value above, so it goes when an actor is taken over from there.
String Property FHU_KEY = "sr_FillHerUp.esp" autoreadonly
String Property FHU_MODKEY = "FHU_MODKEY" autoreadonly
String Property BELLY_NODE = "NPC Belly" autoreadonly hidden

Function DropOldBelly(Actor a)
	If NiOverride.HasBodyMorphKey(a, FHU_KEY)
		NiOverride.ClearBodyMorphKeys(a, FHU_KEY)
		NiOverride.UpdateModelWeight(a)
	EndIf
	bool female = a.GetLeveledActorBase().GetSex() == 1
	DropOldBellyBone(a, false, female)
	DropOldBellyBone(a, true, female)
	SLIFNG.UnregisterMod(a, SLIF_MOD)
	SlifBelly(a, GetInflation(a) + GetOralCum(a), 0.0)
EndFunction

Function DropOldBellyBone(Actor a, bool firstPerson, bool female)
	If NiOverride.HasNodeTransformScale(a, firstPerson, female, BELLY_NODE, FHU_MODKEY)
		NiOverride.RemoveNodeTransformScale(a, firstPerson, female, BELLY_NODE, FHU_MODKEY)
		NiOverride.UpdateNodeTransform(a, firstPerson, female, BELLY_NODE)
	EndIf
EndFunction

bool Function InSexLabScene(Actor a)
	return slAnimatingFaction && a.IsInFaction(slAnimatingFaction)
EndFunction

; In a SexLab or an OStim scene
bool Function InScene(Actor a)
	return InSexLabScene(a) || (config.OStimFaction && a.IsInFaction(config.OStimFaction))
EndFunction

bool Function isAnimating(Actor akActor) ; TODO too many dependency
	If (akActor.IsOnMount() || akActor.GetCurrentScene() != none || akActor.GetSitState() != 0)
		return true
	EndIf
	If InScene(akActor)
		return true
	EndIf
	If (config.zadAnimatingFaction && akActor.IsInFaction(config.zadAnimatingFaction) ) 
		return true
	EndIf
	If (config.DefeatFaction && akActor.IsInFaction(config.DefeatFaction) ) 
		return true
	EndIf
	If (config.UDMinigameFaction && akActor.IsInFaction(config.UDMinigameFaction) )
		return true
	EndIf
	; TODO: Not a faction
	;If (config.BathinginSkyrimFaction && akActor.IsInFaction(config.BathinginSkyrimFaction) )
	;	return true
	;EndIf

	return false
EndFunction
