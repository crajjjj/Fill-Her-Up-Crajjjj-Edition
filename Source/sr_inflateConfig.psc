Scriptname sr_inflateConfig extends SKI_ConfigBase

sr_infPlayer property infPlayer auto

sr_inflateQuest Property inflater auto
sr_inflateMessages Property dialogue auto
sr_infEventManager Property eventManager auto
GlobalVariable Property sr_inflatedCommentChance auto
Globalvariable Property sr_OnEventNoDeflation Auto
Globalvariable Property sr_OnEventAbsorbSperm Auto
Globalvariable Property sr_OnEventAbsorbSpermOral Auto

float property SpermRemovalAmountVag auto
float property SpermRemovalAmountVagDefault = 0.2 auto hidden
float property SpermRemovalAmountAnal auto 
float property SpermRemovalAmountAnalDefault = 0.6 auto hidden
float property SpermRemovalAmountOral auto
float property SpermRemovalAmountOralDefault = 0.4 auto hidden

; Digestion sim: swallowed (oral) cum gradually moves into the anal pool over time.
; Gated by the existing "Digest Sperm" toggle (sr_OnEventAbsorbSpermOral).
float property digestionRatio = 0.5 auto hidden ; fraction of digested oral cum that reaches the anal pool (rest is absorbed)
float property digestionRatioDefault = 0.5 autoreadonly hidden

; FHU's own "allow female/futa cum" switch (off by default). SexLab p+ keeps the
; AllowFFCum property but hides its MCM toggle, so turn this on to let female/futa
; partners inflate the receiver.
bool property allowFFCum = false auto hidden

GlobalVariable Property sr_Cumvariation Auto
GlobalVariable Property sr_Cumvariationingredients Auto
Globalvariable Property sr_followerCommentChance Auto
Globalvariable Property sr_ExpelFaliure Auto
Globalvariable Property sr_MoanSound Auto
Globalvariable Property sr_SexlabMoanSound Auto
Globalvariable Property sr_SendingSpermDataChance Auto
Globalvariable Property sr_SendingSpermDataCriterion Auto
bool property MoanSound auto hidden
bool property SexlabMoanSound auto hidden

int property minInflationTime Auto hidden
int property minInflationTimeDefault = 12 autoreadonly hidden
bool Property countSkippedHours = true auto hidden ; waiting, sleeping and travelling count hour by hour
bool Property countSkippedHoursDefault = true autoreadonly hidden

float Property OralmaxInflation auto hidden
float Property OralmaxInflationDefault = 2.0 autoreadonly hidden
float Property maxInflation auto hidden
float property maxInflationDefault = 6.0 autoreadonly hidden
float Property silentLeakSeconds = 20.0 auto hidden
float Property silentLeakSecondsDefault = 20.0 autoreadonly hidden
bool Property ppaLeaks = true auto hidden ; Accurate Penetration draws the leaks where it can
bool Property pourLeaks = true auto hidden ; and PourFX pours them
float Property leakStrength = 1.0 auto hidden ; how much both let out
; FillHerUp.dll keeps every amount in millilitres; these scripts and the mods that call
; them count in steps of belly. bellyMl is how many millilitres one step is
; (inflation.belly_ml). maxInflation, OralmaxInflation and SpermRemovalAmount* are steps:
; what FillHerUp.toml says in millilitres, divided by it (ReadAmounts)
float Property bellyMl = 30.0 auto hidden
; what a step was when this save last drew its bellies and wrote the StorageUtil copy of its
; pools (RedrawForUnit). 30 in a save from before 3.2.0, whose steps were all 30 ml
float Property drawnMl = 30.0 auto hidden
float Property pushRate = 0.1667 auto hidden ; steps a second the expel key lets out (deflation.push_ml_per_second)
bool Property overflowLeak = true auto hidden ; in a scene, what a full pool cannot hold leaves by the other end
bool Property leakSounds = true auto hidden ; the leak is heard under the voice pack's moans

bool property logging auto hidden
bool property loggingDefault = true autoreadonly hidden

bool property animDeflate auto hidden
bool property animDeflateDefault = true autoreadonly hidden

float property animMult auto hidden
float property animMultDefault = 1.0 autoreadonly hidden 

bool property encumber auto hidden
bool property encumberDefault = false autoreadonly hidden

Bool Property SFU_PlacePuddles Auto
bool property SFU_PlacePuddlesDefault = true autoreadonly hidden

bool property VariousCumIngredients = true auto hidden
bool property VariousCum = true auto hidden
bool property VariousCumDefault = true autoreadonly hidden
bool property VariousCumIngredientsDefault = true autoreadonly hidden
bool property strip auto hidden
String property stripKeepSlots auto hidden ; not used, saves hold it
bool property stripDefault = true autoreadonly hidden

bool property statusMsg auto hidden
bool property statusMsgDefault = true autoreadonly hidden

float property DeflatechanceDefault = 50.0 autoreadonly hidden
float property statusMsgChanceDefault = 50.0 autoreadonly hidden
float property Deflatechance = 50.0 Auto hidden

bool property followerComments auto hidden
bool property npcComments auto hidden
bool property npcCommentsDefault = true autoreadonly hidden
bool property followerCommentsDefault = true autoreadonly hidden

bool property bellyScale auto hidden
bool property bellyScaleDefault = true autoreadonly hidden

; Settings Page
string userSettingsFile = "FillHerUp/UserSettings.json"
bool LoadConfigCONFIRM = false

bool resetting = false
bool resettingquest = false

bool property enabled = true auto hidden

bool property femaleEnabled = true auto hidden

bool property maleEnabled = true auto hidden

String RACE_LIST = "sr.inflater.race.list"
String CREATURERACE_LIST = "sr.inflater.creaturerace.list"

Race[] Property defaultRaceList auto
Race[] Property defaultCreatureRaceList auto

int property defKey = -1 auto hidden
int property defKeyDefault = 81 autoreadonly hidden

float property eventIntervalDefault = 1.0 autoreadonly hidden
int property SendeventChance Auto hidden
int property SendeventChanceDefault = 70 autoreadonly hidden
int property SendeventCriterion Auto hidden
int property SendeventCriterionDefault = 50 autoreadonly hidden

bool events 
bool property eventsImpregnation auto hidden
bool property eventAnimation auto hidden
bool property eventsDefault = true autoreadonly hidden

formlist property sr_InjectorFormlist auto

GlobalVariable Property SRSlotMask auto ; not read since 3.0.3, like the next one
GlobalVariable Property SRSlotMaskB auto

float Property debugAmount auto hidden
bool Property debugVaginalPool auto hidden
bool Property debugAnalPool auto hidden
bool Property debugOralPool auto hidden


GlobalVariable Property sr_CumEffectsEnabled auto 
bool property cumEffects hidden
	bool Function get()
		return sr_CumEffectsEnabled.GetValueInt() > 0
	EndFunction
	
	Function Set(bool v)
		if v
			sr_CumEffectsEnabled.SetValueInt(1)
		Else
			sr_CumEffectsEnabled.SetValueInt(0)
		EndIf
	EndFunction
EndProperty
bool property cumEffectsDefault = true autoreadonly hidden

GlobalVariable Property sr_messageConsolePrint auto
bool property consolePrint hidden
	bool Function get()
		return sr_messageConsolePrint.GetValueInt() > 0
	EndFunction
	
	Function Set(bool v)
		if v
			sr_messageConsolePrint.SetValueInt(1)
		Else
			sr_messageConsolePrint.SetValueInt(0)
		EndIf
	EndFunction
EndProperty
bool property consolePrintDefault = true autoreadonly hidden

GlobalVariable Property sr_TongueEffect Auto
GlobalVariable Property sr_OnEventSpermPlayer Auto
GlobalVariable Property sr_OnEventSpermNPC Auto

int property addRaceKeyDefault = 83 autoreadonly hidden ; num.
ReferenceAlias Property targetedRace Auto
Message Property AddConfirmationMsg Auto
Message Property AddErrorMsg Auto
Message Property sr_AddCreatureRaceError Auto

GlobalVariable Property sr_InfReInit auto ; obsolete
GlobalVariable Property sr_EstrusChaurus auto
GlobalVariable Property sr_Fertility auto
GlobalVariable Property sr_BeeingFemale auto
GlobalVariable Property sr_SLIF auto ; not used any more; filled in the plugin, so it stays declared

bool EstrusChaurus_Installed
bool Fertility_Installed
bool BeeingFemale_Installed

Faction Property zadAnimatingFaction auto 
Faction Property DefeatFaction auto 
Faction Property UDMinigameFaction auto 
Faction Property OStimFaction auto hidden ; who is in an OStim scene; None without OStim
Faction Property BathinginSkyrimFaction auto 

bool property addedEvents = true autoreadonly hidden
int runCount = 0
Keyword property ActorTypeNPC Auto

Bool IsConfigOpened = false

; =====================================================================================
; 3.0.0: the settings live in SKSE\Plugins\FillHerUp\FillHerUp.toml, owned by
; FillHerUp.dll, and are changed in SKSE Menu Framework > Fill Her Up (or by hand in
; the file). The properties above are only this save's copy of them, which the other
; scripts and other mods keep reading: SyncFromNative fills them on every game load
; and whenever the DLL reports a change. This MCM is left with the status, the actor
; list and the maintenance buttons.
; =====================================================================================

bool syncing = false
bool syncAgain = false
bool migratePending = false ; a save from before 3.0.0 still has to hand its settings over
int resetPending = 0 ; OnVersionUpdate asks for a reset and Startup does it: 1 a new game, 2 a save from before this fork

int resetOID
int resetquestOID
Int LoadConfigOID
int settingsInfoOID
int debugResetOID
int debugAmountOID
int debugVaginalPoolOID
int debugAnalPoolOID
int debugOralPoolOID
int debugFillOID
int debugDeflateOID

int Function GetVersion()
	return FHUNative.GetVersion()
EndFunction

Function VerifyMods()
	If Quest.GetQuest("BF_Main")
		BeeingFemale_Installed = true
		sr_BeeingFemale.setvalue(1)
		
		;BDMonitor._BF_ParentFaction = Game.GetFormFromFile(0x008448, "BeeingFemale.esm") as Faction
		;BDMonitor._BFPlayerState = Game.GetFormFromFile(0x060CC3, "BeeingFemale.esm") as GlobalVariable
		
	Else
		BeeingFemale_Installed = false
		sr_BeeingFemale.setvalue(0)
	Endif
	
	
	If Quest.Getquest("_JSW_BB_ConfigQuest") || Quest.Getquest("_JSW_BB_HandlerQuest")
		Fertility_Installed = true
		sr_Fertility.setvalue(1)
		
		;Quest HandlerQuest = Game.GetFormFromFile(0x000D62, "Fertility Mode.esp") as Quest
		;BDMonitor._JSW_BB_PotionFertility = Game.GetFormFromFile(0x0058D2, "Fertility Mode.esp") as Potion
		;BDMonitor.FertilityLastBirth = (HandlerQuest as _JSW_BB_Storage).LastBirth as float[]
		
	Else
		Fertility_Installed = false
		sr_Fertility.setvalue(0)
	Endif

	
	If Quest.Getquest("zzEstrusChaurusMCM")
		EstrusChaurus_Installed = true
		sr_EstrusChaurus.setvalue(1)

		;BDMonitor.zzEstrusChaurusBreederFaction = Game.GetFormFromFile(0x0160A9, "EstrusChaurus.esp") as Faction
	Else
		EstrusChaurus_Installed = false
		sr_EstrusChaurus.setvalue(0)
	Endif

	If Game.GetModByName("Devious Devices - Integration.esm") != 255
		zadAnimatingFaction		= Game.GetFormFromFile(0x00029567, "Devious Devices - Integration.esm") as Faction
	EndIf

	If Game.GetModByName("SexLabDefeat.esp") != 255
		DefeatFaction			= Game.GetFormFromFile(0x00001D92, "SexLabDefeat.esp") as Faction
	EndIf

	If Game.GetModByName("UnforgivingDevices.esp") != 255
		UDMinigameFaction		= Game.GetFormFromFile(0x00150DA3, "UnforgivingDevices.esp") as Faction
	EndIf

	OStimFaction = sr_IntOStim.SceneFaction()

	If Game.GetModByName("Bathing in Skyrim.esp") != 255
		; TODO:
		; BathinginSkyrimFaction = 
	EndIf

EndFunction

; A line of the status page about a mod FHU needs, by the name it gives SKSE
Function AddRequirement(String label, String plugin)
	If SKSE.GetPluginVersion(plugin) != -1
		AddTextOption(label, "$Installed")
	Else
		AddTextOption(label, "$NotInstalled")
	EndIf
EndFunction

Function SetDefaults()
	minInflationTime = minInflationTimeDefault
	countSkippedHours = countSkippedHoursDefault
	maxInflation = maxInflationDefault
	OralmaxInflation = OralmaxInflationDefault
	silentLeakSeconds = silentLeakSecondsDefault
	logging = loggingDefault
	animDeflate = animDeflateDefault
	animMult = animMultDefault
	encumber = encumberDefault
	enabled = true
	femaleEnabled = true
	maleEnabled = true
	statusMsg = statusMsgDefault
	sr_inflatedCommentChance.SetValueInt(26)
	dialogue.msgChance = statusMsgChanceDefault
	If statusMsg
		dialogue.DoRegister()
	EndIf
	npcComments = npcCommentsDefault
	followerComments = followerCommentsDefault
	If followerComments
		sr_followerCommentChance.SetValueInt(26)
	EndIf
	eventManager.interval = eventIntervalDefault
	SendeventChance = SendeventChanceDefault
	sr_SendingSpermDataChance.setvalue(SendeventChance)
	SendeventCriterion = SendeventCriterionDefault
	sr_SendingSpermDataCriterion.setvalue(SendeventCriterion)
	events = eventsDefault
	bellyScale = bellyScaleDefault
	MoanSound = true
	sr_MoanSound.setvalue(1)
	SexlabMoanSound = true
	sr_SexlabMoanSound.setvalue(1)
	Deflatechance = DeflatechanceDefault
	sr_ExpelFaliure.setvalue(Deflatechance)
	VariousCum = VariousCumDefault
	VariousCumIngredients = VariousCumIngredientsDefault
	SpermRemovalAmountVag = SpermRemovalAmountVagDefault
	SpermRemovalAmountAnal = SpermRemovalAmountAnalDefault
	SpermRemovalAmountOral = SpermRemovalAmountOralDefault
	digestionRatio = digestionRatioDefault
	allowFFCum = false
EndFunction

Function ApplyConfig()
	inflater.RubAnimation = eventAnimation

	If bellyScale && enabled
		StorageUtil.SetIntValue(Game.GetPlayer(), "CI_CumInflation_ON", 1)
	Else
		StorageUtil.UnsetIntValue(Game.GetPlayer(), "CI_CumInflation_ON")
	EndIf
EndFunction

; SkyUI calls this on every load, and on a new game from OnInit (twice, as both OnInits
; run). Until an OnInit is over no other script can read this one, and FHU's scripts read
; it all the time: the start-up below, run from in here, called them, and a key press, a
; mod event or the second OnInit in that moment left all of FHU waiting for good
; (GitHub 16, 17). So nothing in here calls another script: Startup runs from OnUpdate, a
; moment later, and on a new game once the menus of character creation are closed
Event OnGameReload()
	parent.OnGameReload()
	UnregisterForAllKeys() ; the add-race hotkey of older versions: races need no registering now
	RegisterForSingleUpdate(0.5)
EndEvent

Event OnUpdate()
	Startup()
EndEvent

Function Startup()
	If resetPending > 0
		bool restart = resetPending == 2
		resetPending = 0
		resetConfig(restartQuest = restart, resetCumAmounts = !restart)
	EndIf
	VerifyMods()
	If runCount < 2
		Utility.Wait(1.0)
		eventManager.RegisterAllEvents()
		runCount += 1
	EndIf
	RegisterForModEvent("FHU_SettingsChanged", "OnFHUSettingsChanged")
	syncing = false ; a sync the save was made in the middle of
	If migratePending
		MigrateToNative()
	EndIf
	If FHUNative.IsLoaded()
		ReadAmounts() ; before the upkeep takes anybody's pools over: the file may say another step than this save
	EndIf
	inflater.maintenance()
	SyncFromNative()
	PageReset()
EndFunction

; FillHerUp.dll: the menu wrote a setting, or the file was re-read after a hand edit
Event OnFHUSettingsChanged(string eventName, string strArg, float numArg, Form sender)
	SyncFromNative()
EndEvent

; Read every setting from FillHerUp.toml into this script's properties and globals,
; and do what a change asks for (empty everyone when the mod is switched off, take the
; bellies away when they are not to grow, ...). Without FillHerUp.dll nothing is read:
; an unbound native answers 0, which would switch everything off.
Function SyncFromNative()
	If !FHUNative.IsLoaded()
		return
	EndIf
	If syncing
		syncAgain = true ; the pass that is running reads once more when it is done
		return
	EndIf
	syncing = true
	; the inflater's own upkeep (game load, quest restart) finishes first
	int waited = 0
	while inflater.GetState() == "maintenance" && waited < 50
		Utility.WaitMenuMode(0.1)
		waited += 1
	endWhile
	int passes = 0
	bool again = true
	while again && passes < 4
		syncAgain = false
		passes += 1
		ReadSettings()
		again = syncAgain
	endWhile
	syncing = false
EndFunction

; The amounts of FillHerUp.toml are millilitres; in these scripts they are steps of belly.
; The DLL says what a step is (AdoptUnit: it takes a changed inflation.belly_ml over
; unless a fill or an expulsion runs) and turns the pools into steps with the same
; number. From its answer to the last line nothing is called, so no other stack can read
; amounts that belong to two different steps.
Function ReadAmounts()
	float capacity = FHUNative.GetFloat("inflation.capacity_ml", 180.0)
	float stomach = FHUNative.GetFloat("inflation.stomach_ml", 60.0)
	float leaveVag = FHUNative.GetFloat("deflation.vaginal_ml_per_hour", 6.0)
	float leaveAnal = FHUNative.GetFloat("deflation.anal_ml_per_hour", 18.0)
	float leaveOral = FHUNative.GetFloat("deflation.oral_ml_per_hour", 12.0)
	float push = FHUNative.GetFloat("deflation.push_ml_per_second", 5.0)
	If capacity <= 0.0
		capacity = 180.0 ; a pool of no size: she would be full of nothing
	EndIf
	If stomach <= 0.0
		stomach = 60.0
	EndIf
	If push <= 0.0
		push = 5.0
	EndIf
	float ml = FHUNative.AdoptUnit()
	If ml <= 0.0
		ml = 30.0
	EndIf
	bellyMl = ml
	maxInflation = capacity / ml
	OralmaxInflation = stomach / ml
	SpermRemovalAmountVag = leaveVag / ml
	SpermRemovalAmountAnal = leaveAnal / ml
	SpermRemovalAmountOral = leaveOral / ml
	pushRate = push / ml
EndFunction

; A step is another number of millilitres than the bellies of this save were drawn for:
; everybody holds the same millilitres, so her belly, and the numbers other mods read,
; are others now
Function RedrawForUnit()
	float was = drawnMl
	If was <= 0.0
		was = 30.0
	EndIf
	float now = bellyMl
	If now == was
		return
	EndIf
	If !inflater.UnitChanged()
		return ; FillHerUp.dll is not ready yet: the next read of the settings comes here again
	EndIf
	drawnMl = now
	inflater.log("One step of belly is " + now + " ml now (it was " + was + "): every belly was drawn again")
EndFunction

; An amount of these scripts (steps) as the millilitres it is, for the file: to a tenth
float Function StepsToMl(float steps, float ml)
	return Math.Floor(steps * ml * 10.0 + 0.5) / 10.0
EndFunction

; The same as a text, for the menu
String Function MlText(float steps)
	int tenths = (steps * inflater.BellyMl() * 10.0 + 0.5) as int
	return (tenths / 10) + "." + (tenths % 10) + " ml"
EndFunction

Function ReadSettings()
	; ---- general ------------------------------------------------------------------
	bool wasEnabled = enabled
	bool wasEncumber = encumber
	int oldKey = defKey
	enabled = FHUNative.GetBool("general.enabled", true)
	femaleEnabled = FHUNative.GetBool("general.female", true)
	maleEnabled = FHUNative.GetBool("general.male", true)
	allowFFCum = FHUNative.GetBool("general.allow_ff_cum", false)
	cumEffects = FHUNative.GetBool("general.cum_effects", true)
	encumber = FHUNative.GetBool("general.encumber", false)
	defKey = FHUNative.GetInt("general.expel_key", -1)
	logging = FHUNative.GetBool("general.logging", true)
	consolePrint = FHUNative.GetBool("general.console_print", true)

	; ---- cum and capacity ---------------------------------------------------------
	bool hadBelly = bellyScale
	bellyScale = FHUNative.GetBool("inflation.grow_belly", true)
	inflater.cumMult = FHUNative.GetFloat("inflation.cum_mult", 1.0)
	ReadAmounts() ; pool sizes, what leaves per hour and per push, and what a step is
	minInflationTime = FHUNative.GetInt("inflation.min_time", minInflationTimeDefault)
	VariousCum = FHUNative.GetBool("inflation.various_cum", false)
	sr_Cumvariation.SetValueInt(VariousCum as int)
	VariousCumIngredients = FHUNative.GetBool("inflation.cum_ingredients", false)
	sr_Cumvariationingredients.SetValueInt(VariousCumIngredients as int)

	; ---- expelling ----------------------------------------------------------------
	animDeflate = FHUNative.GetBool("deflation.animate", true)
	animMult = FHUNative.GetFloat("deflation.anim_mult", 1.0)
	Deflatechance = FHUNative.GetInt("deflation.fail_chance", 50) as float
	sr_ExpelFaliure.SetValue(Deflatechance)
	sr_TongueEffect.SetValueInt(FHUNative.GetInt("deflation.tongue", 0))
	sr_OnEventNoDeflation.SetValueInt(FHUNative.GetInt("deflation.no_auto", 0))
	sr_OnEventAbsorbSperm.SetValueInt(FHUNative.GetInt("deflation.absorb", 0))
	sr_OnEventAbsorbSpermOral.SetValueInt(FHUNative.GetInt("deflation.digest", 0))
	digestionRatio = FHUNative.GetInt("deflation.digestion_ratio", 50) / 100.0
	countSkippedHours = FHUNative.GetBool("deflation.skipped_hours", true)
	silentLeakSeconds = FHUNative.GetInt("deflation.silent_leak_seconds", 20) as float
	ppaLeaks = FHUNative.GetBool("deflation.ppa_leaks", true)
	pourLeaks = FHUNative.GetBool("deflation.pour_leaks", true)
	leakStrength = FHUNative.GetFloat("deflation.leak_strength", 1.0)
	overflowLeak = FHUNative.GetBool("deflation.overflow_leaks", true)
	SFU_PlacePuddles = FHUNative.GetBool("deflation.puddles", true)
	strip = FHUNative.GetBool("deflation.strip", true)

	; ---- events -------------------------------------------------------------------
	bool wasEvents = events
	events = FHUNative.GetBool("events.enabled", true)
	eventManager.interval = FHUNative.GetFloat("events.interval", eventIntervalDefault)
	eventAnimation = FHUNative.GetBool("events.animations", false)
	eventsImpregnation = FHUNative.GetBool("events.impregnation", false)
	sr_OnEventSpermPlayer.SetValueInt(FHUNative.GetInt("events.sperm_player", 0))
	sr_OnEventSpermNPC.SetValueInt(FHUNative.GetInt("events.sperm_npc", 0))
	SendeventChance = FHUNative.GetInt("events.send_chance", SendeventChanceDefault)
	sr_SendingSpermDataChance.SetValue(SendeventChance)
	SendeventCriterion = FHUNative.GetInt("events.send_criterion", SendeventCriterionDefault)
	sr_SendingSpermDataCriterion.SetValue(SendeventCriterion)
	; one line per registered event; an event the file has not met is added at its default
	int i = 0
	while i < 128 && eventManager.events[i] != none
		eventManager.events[i].chance = FHUNative.GetEventChance(eventManager.events[i].eventName, eventManager.events[i].chanceDefault)
		i += 1
	endWhile

	; ---- messages and sound -------------------------------------------------------
	bool wasStatus = statusMsg
	statusMsg = FHUNative.GetBool("messages.status", true)
	dialogue.msgChance = FHUNative.GetInt("messages.status_chance", 50) as float
	npcComments = FHUNative.GetBool("messages.npc_comments", true)
	If npcComments
		sr_inflatedCommentChance.SetValueInt(26)
	Else
		sr_inflatedCommentChance.SetValueInt(0)
	EndIf
	followerComments = FHUNative.GetBool("messages.follower_comments", true)
	If followerComments
		sr_followerCommentChance.SetValueInt(26)
	Else
		sr_followerCommentChance.SetValueInt(0)
	EndIf
	MoanSound = FHUNative.GetBool("messages.moan", true)
	sr_MoanSound.SetValueInt(MoanSound as int)
	SexlabMoanSound = FHUNative.GetBool("messages.voice_pack_moans", true)
	sr_SexlabMoanSound.SetValueInt(SexlabMoanSound as int)
	leakSounds = FHUNative.GetBool("messages.leak_sounds", true)

	; ---- what a change asks for ---------------------------------------------------
	ApplyConfig()
	If bellyScale != hadBelly
		inflater.ApplyAllBellies()
	EndIf
	RedrawForUnit()
	If enabled != wasEnabled
		If !enabled
			inflater.ResetActors() ; switched off: nobody stays inflated
		EndIf
		inflater.RegisterSexLabEvents() ; it listens to SexLab only while the mod is enabled
	EndIf
	If encumber != wasEncumber
		If encumber
			inflater.EncumberAllActors()
		Else
			inflater.UnencumberAllActors()
		EndIf
	EndIf
	If defKey != oldKey
		inflater.defAlias.Maintenance() ; registers the new expel key
	EndIf
	If events != wasEvents
		If events
			eventManager.StartEvents()
		Else
			eventManager.StopEvents()
		EndIf
	EndIf
	If statusMsg != wasStatus
		If statusMsg
			dialogue.DoRegister()
		Else
			dialogue.StopMessages()
		EndIf
	EndIf
EndFunction

; Write this save's settings to FillHerUp.toml: the hand-over of a save from before
; 3.0.0, and the import of an old UserSettings.json.
Function PushToNative()
	FHUNative.SetBool("general.enabled", enabled)
	FHUNative.SetBool("general.female", femaleEnabled)
	FHUNative.SetBool("general.male", maleEnabled)
	FHUNative.SetBool("general.allow_ff_cum", allowFFCum)
	FHUNative.SetBool("general.cum_effects", cumEffects)
	FHUNative.SetBool("general.encumber", encumber)
	FHUNative.SetInt("general.expel_key", defKey)
	FHUNative.SetBool("general.logging", logging)
	FHUNative.SetBool("general.console_print", consolePrint)

	; only settings from before 3.0.0 come this way (an old save, an old UserSettings.json):
	; their steps are 30 ml each, whatever inflation.belly_ml says now
	float ml = 30.0
	FHUNative.SetFloat("inflation.cum_mult", inflater.cumMult)
	FHUNative.SetBool("inflation.grow_belly", bellyScale)
	FHUNative.SetFloat("inflation.capacity_ml", StepsToMl(maxInflation, ml))
	FHUNative.SetFloat("inflation.stomach_ml", StepsToMl(OralmaxInflation, ml))
	FHUNative.SetInt("inflation.min_time", minInflationTime)
	FHUNative.SetBool("inflation.various_cum", sr_Cumvariation.GetValueInt() != 0)
	FHUNative.SetBool("inflation.cum_ingredients", sr_Cumvariationingredients.GetValueInt() != 0)

	FHUNative.SetBool("deflation.animate", animDeflate)
	FHUNative.SetBool("deflation.puddles", SFU_PlacePuddles)
	FHUNative.SetBool("deflation.strip", strip)
	FHUNative.SetFloat("deflation.anim_mult", animMult)
	FHUNative.SetInt("deflation.fail_chance", (Deflatechance + 0.5) as int)
	FHUNative.SetBool("deflation.tongue", sr_TongueEffect.GetValueInt() != 0)
	FHUNative.SetBool("deflation.no_auto", sr_OnEventNoDeflation.GetValueInt() != 0)
	FHUNative.SetBool("deflation.absorb", sr_OnEventAbsorbSperm.GetValueInt() != 0)
	FHUNative.SetBool("deflation.digest", sr_OnEventAbsorbSpermOral.GetValueInt() != 0)
	FHUNative.SetInt("deflation.digestion_ratio", (digestionRatio * 100.0 + 0.5) as int)
	FHUNative.SetFloat("deflation.vaginal_ml_per_hour", StepsToMl(SpermRemovalAmountVag, ml))
	FHUNative.SetFloat("deflation.anal_ml_per_hour", StepsToMl(SpermRemovalAmountAnal, ml))
	FHUNative.SetFloat("deflation.oral_ml_per_hour", StepsToMl(SpermRemovalAmountOral, ml))

	FHUNative.SetBool("events.enabled", events)
	FHUNative.SetFloat("events.interval", eventManager.interval)
	FHUNative.SetBool("events.animations", eventAnimation)
	FHUNative.SetBool("events.impregnation", eventsImpregnation)
	FHUNative.SetBool("events.sperm_player", sr_OnEventSpermPlayer.GetValueInt() != 0)
	FHUNative.SetBool("events.sperm_npc", sr_OnEventSpermNPC.GetValueInt() != 0)
	FHUNative.SetInt("events.send_chance", SendeventChance)
	FHUNative.SetInt("events.send_criterion", SendeventCriterion)
	int i = 0
	while i < 128 && eventManager.events[i] != none
		FHUNative.SetEventChance(eventManager.events[i].eventName, eventManager.events[i].chance)
		i += 1
	endWhile

	FHUNative.SetBool("messages.status", statusMsg)
	FHUNative.SetInt("messages.status_chance", (dialogue.msgChance + 0.5) as int)
	FHUNative.SetBool("messages.npc_comments", npcComments)
	FHUNative.SetBool("messages.follower_comments", followerComments)
	FHUNative.SetBool("messages.moan", MoanSound)
	FHUNative.SetBool("messages.voice_pack_moans", SexlabMoanSound)
EndFunction

; The race amounts of the old system: a list of registered races on this quest and
; an amount stored on each race form, in steps of 30 ml. Written to [races_ml] and
; [creatures_ml]: the natives take steps of today.
Function PushRaceAmounts()
	Race r
	float today = 1.0
	If FHUNative.GetUnit() > 0.0
		today = 30.0 / FHUNative.GetUnit()
	EndIf
	int n = StorageUtil.FormListCount(self, RACE_LIST)
	while n > 0
		n -= 1
		r = StorageUtil.FormListGet(self, RACE_LIST, n) as Race
		If r && StorageUtil.HasFloatValue(r, inflater.RACE_CUM_AMOUNT)
			FHUNative.SetRaceAmount(r, StorageUtil.GetFloatValue(r, inflater.RACE_CUM_AMOUNT, 0.75) * today)
		EndIf
	endWhile
	int i = 0
	while i < 48
		r = inflater.sr_CreatureRaceList.GetAt(i) as Race
		If r && StorageUtil.HasFloatValue(r, inflater.CREATURERACE_CUM_AMOUNT)
			FHUNative.SetLegacyCreatureAmount(i, StorageUtil.GetFloatValue(r, inflater.CREATURERACE_CUM_AMOUNT, 0.75) * today)
		EndIf
		i += 1
	endWhile
EndFunction

; A save from before 3.0.0 hands its settings to FillHerUp.toml, once, and only while
; nobody has changed a setting there yet: the file is shared by every save, so a save
; that comes later takes the file's settings over instead.
Function MigrateToNative()
	If !FHUNative.IsLoaded() || !FHUNative.IsReady()
		return ; stays pending: tried again on the next load
	EndIf
	migratePending = false
	If !FHUNative.IsPristine()
		inflater.log("3.0.0: FillHerUp.toml already holds changed settings, this save takes them over")
		return
	EndIf
	PushToNative()
	PushRaceAmounts()
	inflater.log("3.0.0: this save's settings and race amounts were written to FillHerUp.toml")
	Debug.Notification("Fill Her Up: your settings moved to the SKSE menu")
EndFunction

;https://forums.nexusmods.com/index.php?/topic/4795300-starting-quests-from-mcm-quest-script-best-method/
Function closeMCM()
	ApplyConfig()
    UI.Invoke("Journal Menu", "_root.QuestJournalFader.Menu_mc.ConfigPanelClose")
    UI.Invoke("Journal Menu", "_root.QuestJournalFader.Menu_mc.CloseMenu")
EndFunction

Event OnConfigInit()
	parent.OnConfigInit()
	PageReset()
EndEvent

Function PageReset()
	pages = new String[2]
	pages[0] = "Status"
	pages[1] = "$FHU_ACTOR_LIST"
EndFunction

Function resetConfig(bool restartQuest = false, bool resetCumAmounts = false)
		VerifyMods()
		ModName = "Fill her up"
		bool monitoring = false
		If inflater.IsRunning()
			monitoring = inflater.GetState() == "MonitoringInflation"
		EndIf

		If restartQuest
			inflater.stop()
			eventManager.stop()
			dialogue.stop()
			Utility.wait(0.2)

			dialogue.start()
			eventManager.start()
			inflater.start()
		EndIf

		int tick = 0
		while (inflater.IsStarting() || dialogue.IsStarting() || eventManager.IsStarting()) && tick < 20
			Utility.wait(0.1)
			tick += 1
		endwhile

		if monitoring
			inflater.GoToState("MonitoringInflation")
		endIf
		SetDefaults()

		; inflater reset
		inflater.versionUpdate()
		If !restartQuest
			inflater.maintenance()
		EndIf

		InitCumMagicEffects()
		If addedEvents
			runCount = 0
		EndIf

		ApplyConfig()
		; SetDefaults only filled this save's copies: the settings themselves are in
		; FillHerUp.toml and are read back here
		SyncFromNative()
		Debug.Notification("Fill Her Up " + FHUNative.GetVersionString() + " initialized.")
EndFunction

Event OnVersionUpdate(int a_version)
	; a_version is the new version, CurrentVersion is the old version
	; The resets call other scripts, which this event must not: Startup does them
	If CurrentVersion == 0
		; a new game
		resetPending = 1
	ElseIf CurrentVersion < 204
		; a save from before this fork: those versions restarted the quests on every update
		resetPending = 2
	EndIf
	If (a_version >= 10100 && CurrentVersion < 10100)
		Debug.Trace(self + ": Updating script to version 10100")
		; 3.0.0 (10100 was its number while it was made): the settings moved from the
		; save to FillHerUp.toml. A save of this fork hands its own over, once.
		; OnGameReload does it: the hand-over calls other scripts, which this event
		; must not.
		If CurrentVersion >= 204
			migratePending = true
		EndIf
	EndIf
EndEvent

Event OnPageReset(String page)
	if(inflater.GetState() == "maintenance")
		currentActorinfo = None ; reset selected actor
		setCursorFillMode(LEFT_TO_RIGHT)
		AddHeaderOption("FHU in maintenance, please wait...")
		AddEmptyOption()
		return
	EndIf
	SetCursorFillMode(TOP_TO_BOTTOM)
	If page == "" || page == pages[0] ; Status
		GoToState("settings")
		currentActorinfo = None ; reset selected actor
		resetting = false
		resettingquest = false
		LoadConfigCONFIRM = false

		AddHeaderOption("Fill Her Up " + FHUNative.GetVersionString())
		If !FHUNative.IsLoaded()
			settingsInfoOID = AddTextOption("FillHerUp.dll", "NOT LOADED")
		ElseIf FHUNative.HasMenu()
			settingsInfoOID = AddTextOption("Settings", "in the SKSE menu")
		Else
			settingsInfoOID = AddTextOption("Settings", "in FillHerUp.toml")
		EndIf

		AddEmptyOption()
		AddHeaderOption("$FHU_Compatibility")
		AddRequirement("SLIF NG", "SLIFNG")
		AddRequirement("AudioUtil", "AudioUtil")
		If BeeingFemale_Installed
			AddTextOption("$FHU_BeeingFemale", "$Installed")
		Else
			AddTextOption("$FHU_BeeingFemale", "$NotInstalled", OPTION_FLAG_DISABLED)
		EndIf
		If Fertility_Installed
			AddTextOption("$FHU_Fertility", "$Installed")
		Else
			AddTextOption("$FHU_Fertility", "$NotInstalled", OPTION_FLAG_DISABLED)
		EndIf

		If inflater.sexlab
			AddTextOption("SexLab", "$Installed")
		Else
			AddTextOption("SexLab", "$NotInstalled", OPTION_FLAG_DISABLED)
		EndIf
		If OStimFaction
			AddTextOption("OStim", "$Installed")
		Else
			AddTextOption("OStim", "$NotInstalled", OPTION_FLAG_DISABLED)
		EndIf
		If FHUNative.IsLoaded() && FHUNative.LeakCheck(inflater.player, 3) > 1
			AddTextOption("Accurate Penetration", "$Installed")
		Else ; or a version that cannot draw leaks
			AddTextOption("Accurate Penetration", "$NotInstalled", OPTION_FLAG_DISABLED)
		EndIf
		If FHUNative.IsLoaded() && FHUNative.PourCheck()
			AddTextOption("PourFX", "$Installed")
		Else
			AddTextOption("PourFX", "$NotInstalled", OPTION_FLAG_DISABLED)
		EndIf

		SetCursorPosition(1)
		AddHeaderOption("Maintenance")
		resetOID = AddTextOption("$FHU_RESET_ACTORS", "$FHU_RESET")
		resetquestOID = AddTextOption("$FHU_RESET_QUEST", "$FHU_RESETQUEST")
		LoadConfigOID = -1
		If FHUNative.IsLoaded() && JsonUtil.JsonExists(userSettingsFile)
			LoadConfigOID = AddTextOption("Import settings saved by an older version", "$FHU_LOAD")
		EndIf
	ElseIf page == pages[1]
		GoToState("actors")
		If !currentActorinfo
			currentActorinfo = inflater.player
		EndIf
		SetCursorPosition(0)
		
		UpdateActorInfo(currentActorinfo)

		SetCursorPosition(1)

		int iOID = 0
		int selected_actor_id = -1
		Actor_OIDs = new Int[128]
		Actor_OIDs_map = new Form[128]
		String mark = "   "

		If (currentActorinfo == inflater.player)
			mark = "-&gt; "
		EndIf

		; Always show the player
		Actor_OIDs[iOID] = AddTextOption(mark + inflater.player.GetLeveledActorBase().GetName(), "")
		Actor_OIDs_map[iOID] = inflater.player

		int actorCount = StorageUtil.FormListCount(inflater, inflater.INFLATED_ACTORS)
		int i = 0
		while (i < actorCount) && (i < 50)
			Form akRef = StorageUtil.FormListGet(inflater, inflater.INFLATED_ACTORS, i)
			if akRef != None && akRef != inflater.player
				mark = "   "
				iOID += 1
				Actor akActor = akRef as Actor
				If (currentActorinfo == akActor)
					mark = "-&gt; "
				EndIf
				If akActor
					Actor_OIDs[iOID] = AddTextOption(mark + akActor.GetLeveledActorBase().GetName(), "")
				Else
					Actor_OIDs[iOID] = AddTextOption(mark + "Form: " + akRef.GetFormID(), "")
				EndIf
				Actor_OIDs_map[iOID] = akRef
			endif
			i += 1
		endWhile
	EndIf
EndEvent

Int[] Actor_OIDs
Form[] Actor_OIDs_map
Form currentActorinfo = None
Function UpdateActorInfo(Form akForm)
	If akForm == None
		return
	EndIf

	Actor akActor = akForm as Actor
	If !akActor
		AddHeaderOption("Form: " + akForm.GetFormID())
		return
	EndIf

	String genderString = "Male"
	bool isMale = true
	If inflater.SexOf(akActor) == 1
		genderString = "Female"
		isMale = false
	EndIf
	AddHeaderOption(akActor.GetLeveledActorBase().GetName() + " - " + genderString)
	If isMale
		AddTextOption("$FHU_VAG_AMOUNT", "-", OPTION_FLAG_DISABLED)
	Else
		AddTextOption("$FHU_VAG_AMOUNT", MlText(inflater.GetVaginalCum(akActor)))
	EndIf
	AddTextOption("$FHU_AN_AMOUNT", MlText(inflater.GetAnalCum(akActor)))
	AddTextOption("$FHU_OR_AMOUNT", MlText(inflater.GetOralCum(akActor)))
	AddTextOption("$FHU_TOTAL_INF", MlText(inflater.GetInflation(akActor)))

	AddHeaderOption("$FHU_SPERM_LIST")
	If akActor == inflater.player ;Player
		int iinjector = sr_InjectorFormlist.getsize()
		while iinjector > 0
			iinjector -= 1
			Form injector = sr_InjectorFormlist.getat(iinjector)
			Actor injectorActor = injector as Actor
			string iName = "Unknown"
			string iDescription = "Unknown"
			If injectorActor
				iName = injectorActor.GetLeveledActorBase().GetName()
				iDescription = DefineSex(injectorActor)
			ElseIf injector
				iName = "" + injector + ""
				iDescription = "Unknown"
			EndIf
			AddTextOption(iName, iDescription)
		EndWhile
	Else ;NPC
		Actor a
		int iinjector = StorageUtil.FormListCount(akActor, "sr.inflater.injector")
		while iinjector > 0
			iinjector -= 1
			Form injector = StorageUtil.FormListGet(akActor, "sr.inflater.injector", iinjector)
			Actor injectorActor = injector as Actor
			string iName = "Unknown"
			string iDescription = "Unknown"
			If injectorActor
				iName = injectorActor.GetLeveledActorBase().GetName()
				iDescription = DefineSex(injectorActor)
			ElseIf injector
				iName = "" + injector + ""
				iDescription = "Unknown"
			EndIf
			AddTextOption(iName, iDescription)
		endwhile
	EndIf

	AddHeaderOption("Debug Actions")
	debugAmount = 30 ; millilitres
	debugVaginalPool = false
	debugAnalPool = false
	debugOralPool = false
	debugAmountOID = AddSliderOption("Fill amount", debugAmount, "{0} ml")
	debugVaginalPoolOID = AddToggleOption("Vaginal pool", debugVaginalPool)
	debugAnalPoolOID = AddToggleOption("Anal pool", debugAnalPool)
	debugOralPoolOID = AddToggleOption("Oral pool", debugOralPool)
	debugFillOID = AddTextOption("Inflate", "start")
	debugDeflateOID = AddTextOption("Deflate", "start")
	debugResetOID = AddTextOption("Reset", "reset")
EndFunction

String Function DefineSex(actor akactor)
int isex = akactor.GetLeveledActorBase().Getsex()
	if isex == 0
		Return "Male"
	elseif isex == 1
		Return "Female"
	endif
	Return "Unknown"
EndFunction

State settings
	Event OnOptionSelect(int opt)
		If opt == resetOID
			if !resetting
				SetTextOptionValue(resetOID, "$FHU_SURE")
			Else
				SetTextOptionValue(resetOID, "...")
				inflater.ResetActors()
				SetTextOptionValue(resetOID, "$FHU_DONE")
			EndIf
			resetting = !resetting
		ElseIf opt == resetquestOID
			if !resettingquest
				SetTextOptionValue(resetquestOID, "$FHU_SURE")
			Else
				SetTextOptionValue(resetquestOID, "...")
				resetConfig(restartQuest = true, resetCumAmounts = false)
				SetTextOptionValue(resetquestOID, "$FHU_DONE")
			EndIf
			resettingquest = !resettingquest
		ElseIf opt == LoadConfigOID
			if !LoadConfigCONFIRM
				SetTextOptionValue(LoadConfigOID, "$FHU_SURE")
			Else
				SetTextOptionValue(LoadConfigOID, "...")
				If ImportUserConfig()
					SetTextOptionValue(LoadConfigOID, "$FHU_DONE")
				Else
					SetTextOptionValue(LoadConfigOID, "$FHU_ERR")
				EndIf
			EndIf
			LoadConfigCONFIRM = !LoadConfigCONFIRM
		EndIf
	EndEvent

	Event OnOptionHighlight(int opt)
		If opt == resetOID
			SetInfoText("$FHU_RESET_HELP")
		ElseIf opt == resetquestOID
			SetInfoText("Restarts the Fill Her Up quests. Your settings are kept: they live in FillHerUp.toml.")
		ElseIf opt == LoadConfigOID
			SetInfoText("Reads FillHerUp/UserSettings.json, the file the Save Settings button of older versions wrote, and writes its settings and race amounts to FillHerUp.toml. This replaces the settings you have now.")
		ElseIf opt == settingsInfoOID
			If !FHUNative.IsLoaded()
				SetInfoText("FillHerUp.dll is missing or is not the build these scripts belong to. Fill Her Up runs on the settings this save last had and none can be changed. Reinstall the mod and check the SKSE log.")
			ElseIf FHUNative.HasMenu()
				SetInfoText("The settings and the race amounts are in the SKSE Menu Framework menu, under Fill Her Up. They are stored in SKSE\\Plugins\\FillHerUp\\FillHerUp.toml and shared by all your saves.")
			Else
				SetInfoText("Install SKSE Menu Framework to change the settings in game. Without it, edit SKSE\\Plugins\\FillHerUp\\FillHerUp.toml in a text editor; the file explains every setting and is read again on each game load.")
			EndIf
		EndIf
	EndEvent
EndState

; The pages of older versions switched to these states, and a save keeps the state the
; MCM was last in: they stay declared, empty.
State humancumamount
EndState

State creaturecumamount
EndState

State Locked_humancumamount
EndState

State Locked_creaturecumamount
EndState

State events
EndState

State cum_effects
EndState

State integrations
EndState

Event OnOptionSelect(int opt)
EndEvent

Event OnOptionDefault(int opt)
EndEvent

Event OnOptionHighlight(int opt)
EndEvent

Event OnConfigOpen()
	IsConfigOpened = true
	currentActorinfo = None
EndEvent

Event OnConfigClose()
	currentActorinfo = None
	IsConfigOpened = false
EndEvent

State actors
	Event OnOptionSliderOpen(int opt)
		If opt == debugAmountOID
			SetSliderDialogStartValue(debugAmount)
			SetSliderDialogDefaultValue(30)
			SetSliderDialogRange(5.0, 600.0)
			SetSliderDialogInterval(5.0)
		EndIf
	EndEvent

	Event OnOptionSliderAccept(int opt, float val)
		If opt == debugAmountOID
			debugAmount = val
			SetSliderOptionValue(opt, debugAmount, "{0} ml")
		EndIf
	EndEvent

	Event OnOptionSelect(int opt)
		int i = 0
		If opt == debugResetOID
			Actor akActor = currentActorinfo as Actor
			If akActor
				SetTextOptionValue(debugResetOID, "...")
				DebugReset(akActor)
				SetTextOptionValue(debugResetOID, "$FHU_DONE")
			EndIf
		ElseIf opt == debugVaginalPoolOID
			debugVaginalPool = !debugVaginalPool
			SetToggleOptionValue(debugVaginalPoolOID, debugVaginalPool)
		ElseIf opt == debugAnalPoolOID
			debugAnalPool = !debugAnalPool
			SetToggleOptionValue(debugAnalPoolOID, debugAnalPool)
		ElseIf opt == debugOralPoolOID
			debugOralPool = !debugOralPool
			SetToggleOptionValue(debugOralPoolOID, debugOralPool)
		ElseIf opt == debugFillOID
			Actor akActor = currentActorinfo as Actor
			If akActor
				CloseMCM()
				Utility.Wait(1)
				DebugInflate(akActor)
			EndIf
		ElseIf opt == debugDeflateOID
			Actor akActor = currentActorinfo as Actor
			If akActor
				CloseMCM()
				Utility.Wait(1)
				DebugDeflate(akActor)
			EndIf
		Else
			While i < Actor_OIDs.length
				If Actor_OIDs[i] == opt
					If Actor_OIDs_map[i]
						If currentActorinfo != Actor_OIDs_map[i]
							currentActorinfo = Actor_OIDs_map[i]
							i = 1001 ; break and reset page
						Else
							i = 1000 ; break no change
						EndIf
					Else
						currentActorinfo = None
						i = 1000 ; break no actor
					EndIf
				Else
					i += 1
				EndIf
			EndWhile
		Endif
		If i == 1001
			ForcePageReset()
		EndIF
	EndEvent

	Event OnOptionDefault(int opt)
		If opt == debugAmountOID
			debugAmount = 30
			SetSliderOptionValue(opt, debugAmount, "{0} ml")
		ElseIf opt == debugVaginalPoolOID
			debugVaginalPool = false
			SetToggleOptionValue(debugVaginalPoolOID, debugVaginalPool)
		ElseIf opt == debugAnalPoolOID
			debugAnalPool = false
			SetToggleOptionValue(debugAnalPoolOID, debugAnalPool)
		ElseIf opt == debugOralPoolOID
			debugOralPool = false
			SetToggleOptionValue(debugOralPoolOID, debugOralPool)
		EndIf
	EndEvent

EndState

Function InitCumMagicEffects()
	
	; Dark elf
	StorageUtil.FormListAdd(defaultRaceList[4], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150E9, "sr_FillHerUp.esp"), false) ; Please No, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[4], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150F6, "sr_FillHerUp.esp"), false) ; Good ol sex, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[4], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150EC, "sr_FillHerUp.esp"), false)
	StorageUtil.FormListAdd(defaultRaceList[4], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150F1, "sr_FillHerUp.esp"), false)
	
	StorageUtil.FormListAdd(defaultRaceList[5], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150E9, "sr_FillHerUp.esp"), false) ; Please No, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[5], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150F6, "sr_FillHerUp.esp"), false) ; Good ol sex, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[5], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150EC, "sr_FillHerUp.esp"), false)
	StorageUtil.FormListAdd(defaultRaceList[5], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150F1, "sr_FillHerUp.esp"), false)
	
	; Breton
	StorageUtil.FormListAdd(defaultRaceList[2], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150E9, "sr_FillHerUp.esp"), false) ; Please No, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[2], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150F6, "sr_FillHerUp.esp"), false) ; Good ol sex, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[2], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150FA, "sr_FillHerUp.esp"), false)
	StorageUtil.FormListAdd(defaultRaceList[2], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150FD, "sr_FillHerUp.esp"), false)
	StorageUtil.FormListAdd(defaultRaceList[2], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x00015100, "sr_FillHerUp.esp"), false)
	
	StorageUtil.FormListAdd(defaultRaceList[3], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150E9, "sr_FillHerUp.esp"), false) ; Please No, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[3], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150F6, "sr_FillHerUp.esp"), false) ; Good ol sex, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[3], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150FA, "sr_FillHerUp.esp"), false)
	StorageUtil.FormListAdd(defaultRaceList[3], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150FD, "sr_FillHerUp.esp"), false)
	StorageUtil.FormListAdd(defaultRaceList[3], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x00015100, "sr_FillHerUp.esp"), false)
	
	; Nord
	StorageUtil.FormListAdd(defaultRaceList[13], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150E9, "sr_FillHerUp.esp"), false) ; Please No, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[13], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150F6, "sr_FillHerUp.esp"), false) ; Good ol sex, common for humanoids
	
	StorageUtil.FormListAdd(defaultRaceList[14], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150E9, "sr_FillHerUp.esp"), false) ; Please No, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[14], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150F6, "sr_FillHerUp.esp"), false) ; Good ol sex, common for humanoids
	
	; Orc
	StorageUtil.FormListAdd(defaultRaceList[15], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150E9, "sr_FillHerUp.esp"), false) ; Please No, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[15], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150F6, "sr_FillHerUp.esp"), false) ; Good ol sex, common for humanoids
	
	StorageUtil.FormListAdd(defaultRaceList[16], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150E9, "sr_FillHerUp.esp"), false) ; Please No, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[16], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150F6, "sr_FillHerUp.esp"), false) ; Good ol sex, common for humanoids
	
	; High Elf
	StorageUtil.FormListAdd(defaultRaceList[7], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150E9, "sr_FillHerUp.esp"), false) ; Please No, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[7], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150F6, "sr_FillHerUp.esp"), false) ; Good ol sex, common for humanoids
	
	StorageUtil.FormListAdd(defaultRaceList[8], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150E9, "sr_FillHerUp.esp"), false) ; Please No, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[8], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150F6, "sr_FillHerUp.esp"), false) ; Good ol sex, common for humanoids
	
	; Redguard
	StorageUtil.FormListAdd(defaultRaceList[17], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150E9, "sr_FillHerUp.esp"), false) ; Please No, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[17], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150F6, "sr_FillHerUp.esp"), false) ; Good ol sex, common for humanoids
	
	StorageUtil.FormListAdd(defaultRaceList[18], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150E9, "sr_FillHerUp.esp"), false) ; Please No, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[18], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150F6, "sr_FillHerUp.esp"), false) ; Good ol sex, common for humanoids
	
	; Imperial
	StorageUtil.FormListAdd(defaultRaceList[9], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150E9, "sr_FillHerUp.esp"), false) ; Please No, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[9], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150F6, "sr_FillHerUp.esp"), false) ; Good ol sex, common for humanoids
	
	StorageUtil.FormListAdd(defaultRaceList[10], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150E9, "sr_FillHerUp.esp"), false) ; Please No, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[10], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150F6, "sr_FillHerUp.esp"), false) ; Good ol sex, common for humanoids
	
	; Khajiit
	StorageUtil.FormListAdd(defaultRaceList[11], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150E9, "sr_FillHerUp.esp"), false) ; Please No, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[11], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150F6, "sr_FillHerUp.esp"), false) ; Good ol sex, common for humanoids
	
	StorageUtil.FormListAdd(defaultRaceList[12], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150E9, "sr_FillHerUp.esp"), false) ; Please No, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[12], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150F6, "sr_FillHerUp.esp"), false) ; Good ol sex, common for humanoids
	
	; Argonian
	StorageUtil.FormListAdd(defaultRaceList[0], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150E9, "sr_FillHerUp.esp"), false) ; Please No, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[0], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150F6, "sr_FillHerUp.esp"), false) ; Good ol sex, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[0], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x00015104, "sr_FillHerUp.esp"), false)
	
	StorageUtil.FormListAdd(defaultRaceList[1], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150E9, "sr_FillHerUp.esp"), false) ; Please No, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[1], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150F6, "sr_FillHerUp.esp"), false) ; Good ol sex, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[1], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x00015104, "sr_FillHerUp.esp"), false)
	
	; Wood elf
	StorageUtil.FormListAdd(defaultRaceList[19], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150E9, "sr_FillHerUp.esp"), false) ; Please No, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[19], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150F6, "sr_FillHerUp.esp"), false) ; Good ol sex, common for humanoids
	
	StorageUtil.FormListAdd(defaultRaceList[20], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150E9, "sr_FillHerUp.esp"), false) ; Please No, common for humanoids
	StorageUtil.FormListAdd(defaultRaceList[20], inflater.RACE_CUM_EFFECTS, Game.GetFormFromFile(0x000150F6, "sr_FillHerUp.esp"), false) ; Good ol sex, common for humanoids

	; Dragon
	StorageUtil.FormListAdd(defaultCreatureRaceList[12], inflater.CREATURERACE_CUM_EFFECTS, Game.GetFormFromFile(0x00013B53, "sr_FillHerUp.esp"), false)
	StorageUtil.FormListAdd(defaultCreatureRaceList[12], inflater.CREATURERACE_CUM_EFFECTS, Game.GetFormFromFile(0x00013B54, "sr_FillHerUp.esp"), false)
	
	; Spider
	StorageUtil.FormListAdd(defaultCreatureRaceList[40], inflater.CREATURERACE_CUM_EFFECTS, Game.GetFormFromFile(0x00013B5A, "sr_FillHerUp.esp"), false)
	StorageUtil.FormListAdd(defaultCreatureRaceList[41], inflater.CREATURERACE_CUM_EFFECTS, Game.GetFormFromFile(0x00013B5A, "sr_FillHerUp.esp"), false)
	StorageUtil.FormListAdd(defaultCreatureRaceList[42], inflater.CREATURERACE_CUM_EFFECTS, Game.GetFormFromFile(0x00013B5A, "sr_FillHerUp.esp"), false)
	
	; Troll
	StorageUtil.FormListAdd(defaultCreatureRaceList[44], inflater.CREATURERACE_CUM_EFFECTS, Game.GetFormFromFile(0x00013B58, "sr_FillHerUp.esp"), false)
	
	; Draugr
	StorageUtil.FormListAdd(defaultCreatureRaceList[13], inflater.CREATURERACE_CUM_EFFECTS, Game.GetFormFromFile(0x00013B57, "sr_FillHerUp.esp"), false)

	; Chaurus
	StorageUtil.FormListAdd(defaultCreatureRaceList[4], inflater.CREATURERACE_CUM_EFFECTS, Game.GetFormFromFile(0x00015108, "sr_FillHerUp.esp"), false)
	StorageUtil.FormListAdd(defaultCreatureRaceList[5], inflater.CREATURERACE_CUM_EFFECTS, Game.GetFormFromFile(0x00015108, "sr_FillHerUp.esp"), false)
	StorageUtil.FormListAdd(defaultCreatureRaceList[6], inflater.CREATURERACE_CUM_EFFECTS, Game.GetFormFromFile(0x00015108, "sr_FillHerUp.esp"), false)
	
	; Bear
	StorageUtil.FormListAdd(defaultCreatureRaceList[1], inflater.CREATURERACE_CUM_EFFECTS, Game.GetFormFromFile(0x0001510B, "sr_FillHerUp.esp"), false)	
EndFunction

Function DebugDeflate(Actor akActor)
	float amount = debugAmount / inflater.BellyMl() ; the slider is millilitres
	int pool = 0
	If debugVaginalPool
		pool = inflater.VAGINAL
	EndIf
	If debugAnalPool
		pool = inflater.ANAL
	EndIf
	If debugOralPool
		pool = inflater.ORAL
	EndIf

	If pool == 0 || amount <= 0 || !akActor
		return
	EndIf

	inflater.log("DebugDeflate actor: " + akActor + "; amount: " + debugAmount + " ml; pool: " + pool)

	String callback = ""

	int tid = inflater.QueueActor(akActor, false, pool, amount, 5.0, callback)
	If tid >= 0
		inflater.InflateQueued()
	EndIf
EndFunction

Function DebugInflate(Actor akActor)
	float amount = debugAmount / inflater.BellyMl() ; the slider is millilitres
	int pool = 0
	If debugVaginalPool
		pool = Math.LogicalOr(pool, inflater.VAGINAL)
	EndIf
	If debugAnalPool
		pool = Math.LogicalOr(pool, inflater.ANAL)
	EndIf
	If debugOralPool
		pool = Math.LogicalOr(pool, inflater.ORAL)
	EndIf

	If pool == 0 || amount <= 0 || !akActor
		return
	EndIf

	inflater.log("DebugInflate actor: " + akActor + "; amount: " + debugAmount + " ml; pool: " + pool)

	String callback = ""

	int tid = inflater.QueueActor(akActor, true, pool, amount, 5.0, callback)
	If tid >= 0
		inflater.InflateQueued()
	EndIf
EndFunction

Function DebugReset(Actor akActor)
	If akActor
		inflater.log("DebugReset actor: " + akActor)
		inflater.ResetActor(akActor)
	EndIf
EndFunction

; One way: the UserSettings.json that the Save Settings button of older versions
; wrote, read into this save's copies and from there into FillHerUp.toml.
bool Function ImportUserConfig()
	if !FHUNative.IsLoaded() || !FHUNative.IsReady()
		return false
	EndIf
	if !JsonUtil.JsonExists(userSettingsFile)
		ShowMessage("$FHU_USER_CONFIG_FILE_NOT_EXIST", false)
		return false
	ElseIf !(JsonUtil.Load(userSettingsFile) && JsonUtil.IsGood(userSettingsFile))
		ShowMessage("$FHU_USER_CONFIG_FILE_WRONG", false)
		return false
	endIf

	int i = 0
	int n = 0
	Race raze
	; the file holds steps of 30 ml: so do the values it has no line for, until
	; SyncFromNative below reads them all again
	float old = inflater.BellyMl() / 30.0
	maxInflation = maxInflation * old
	OralmaxInflation = OralmaxInflation * old
	SpermRemovalAmountVag = SpermRemovalAmountVag * old
	SpermRemovalAmountAnal = SpermRemovalAmountAnal * old
	SpermRemovalAmountOral = SpermRemovalAmountOral * old
	; Settings
	enabled = JsonUtil.GetIntValue(userSettingsFile, "enabled", enabled as int) as bool
	femaleEnabled = JsonUtil.GetIntValue(userSettingsFile, "femaleEnabled", femaleEnabled as int) as bool
	maleEnabled = JsonUtil.GetIntValue(userSettingsFile, "maleEnabled", maleEnabled as int) as bool
	bellyScale = JsonUtil.GetIntValue(userSettingsFile, "bellyScale", bellyScale as int) as bool
	minInflationTime = JsonUtil.GetIntValue(userSettingsFile, "minInflationTime", minInflationTime)
	maxInflation = JsonUtil.GetFloatValue(userSettingsFile, "maxInflation", maxInflation)
	OralmaxInflation = JsonUtil.GetFloatValue(userSettingsFile, "OralmaxInflation", OralmaxInflation)
	strip = JsonUtil.GetIntValue(userSettingsFile, "strip", strip as int) as bool
	sr_Cumvariation.SetValue((JsonUtil.GetIntValue(userSettingsFile, "sr_Cumvariation", sr_Cumvariation.getvalue() as int) as bool) as int)
	sr_Cumvariationingredients.SetValue((JsonUtil.GetIntValue(userSettingsFile, "sr_Cumvariationingredients", sr_Cumvariationingredients.getvalue() as int) as bool) as int)
	Deflatechance = JsonUtil.GetFloatValue(userSettingsFile, "Deflatechance", Deflatechance)
	animDeflate = JsonUtil.GetIntValue(userSettingsFile, "animDeflate", animDeflate as int) as bool
	animMult = JsonUtil.GetFloatValue(userSettingsFile, "animMult", animMult)
	inflater.cumMult = JsonUtil.GetFloatValue(userSettingsFile, "inflater_cumMult", inflater.cumMult)
	encumber = JsonUtil.GetIntValue(userSettingsFile, "encumber", encumber as int) as bool
	SFU_PlacePuddles = JsonUtil.GetIntValue(userSettingsFile, "SFU_PlacePuddles", SFU_PlacePuddles as int) as bool
	cumEffects = JsonUtil.GetIntValue(userSettingsFile, "cumEffects", cumEffects as int) as bool
	defKey = JsonUtil.GetIntValue(userSettingsFile, "defKey", defKey)
	MoanSound = JsonUtil.GetIntValue(userSettingsFile, "MoanSound", MoanSound as int) as bool
	statusMsg = JsonUtil.GetIntValue(userSettingsFile, "statusMsg", statusMsg as int) as bool
	SexlabMoanSound = JsonUtil.GetIntValue(userSettingsFile, "SexlabMoanSound", SexlabMoanSound as int) as bool
	dialogue.msgChance = JsonUtil.GetFloatValue(userSettingsFile, "dialogue_msgChance", dialogue.msgChance)
	npcComments = JsonUtil.GetIntValue(userSettingsFile, "npcComments", npcComments as int) as bool
	followerComments = JsonUtil.GetIntValue(userSettingsFile, "followerComments", followerComments as int) as bool

	consolePrint = JsonUtil.GetIntValue(userSettingsFile, "consolePrint", consolePrint as int) as bool
	logging = JsonUtil.GetIntValue(userSettingsFile, "logging", logging as int) as bool

	;Events
	events = JsonUtil.GetIntValue(userSettingsFile, "events", events as int) as bool
	eventManager.interval = JsonUtil.GetFloatValue(userSettingsFile, "eventManager_interval", eventManager.interval)
	eventsImpregnation = JsonUtil.GetIntValue(userSettingsFile, "eventsImpregnation", eventsImpregnation as int) as bool
	eventAnimation = JsonUtil.GetIntValue(userSettingsFile, "eventAnimation", eventAnimation as int) as bool
	SendeventChance = JsonUtil.GetIntValue(userSettingsFile, "SendeventChance", SendeventChance)
	sr_OnEventNoDeflation.SetValue((JsonUtil.GetIntValue(userSettingsFile, "sr_OnEventNoDeflation", sr_OnEventNoDeflation.getvalue() as int) as bool) as int)
	sr_OnEventAbsorbSperm.SetValue((JsonUtil.GetIntValue(userSettingsFile, "sr_OnEventAbsorbSperm", sr_OnEventAbsorbSperm.getvalue() as int) as bool) as int)
	SpermRemovalAmountVag = JsonUtil.GetFloatValue(userSettingsFile, "SpermRemovalAmountVag", SpermRemovalAmountVag)
	SpermRemovalAmountAnal = JsonUtil.GetFloatValue(userSettingsFile, "SpermRemovalAmountAnal", SpermRemovalAmountAnal)
	sr_OnEventAbsorbSpermOral.SetValue((JsonUtil.GetIntValue(userSettingsFile, "sr_OnEventAbsorbSpermOral", sr_OnEventAbsorbSpermOral.getvalue() as int) as bool) as int)
	SpermRemovalAmountOral = JsonUtil.GetFloatValue(userSettingsFile, "SpermRemovalAmountOral", SpermRemovalAmountOral)
	digestionRatio = JsonUtil.GetFloatValue(userSettingsFile, "digestionRatio", digestionRatio)
	allowFFCum = JsonUtil.GetIntValue(userSettingsFile, "allowFFCum", allowFFCum as int) as bool
	sr_TongueEffect.SetValue((JsonUtil.GetIntValue(userSettingsFile, "sr_TongueEffect", sr_TongueEffect.getvalue() as int) as bool) as int)

	sr_OnEventSpermPlayer.SetValue((JsonUtil.GetIntValue(userSettingsFile, "sr_OnEventSpermPlayer", sr_OnEventSpermPlayer.getvalue() as int) as bool) as int)
	sr_OnEventSpermNPC.SetValue((JsonUtil.GetIntValue(userSettingsFile, "sr_OnEventSpermNPC", sr_OnEventSpermNPC.getvalue() as int) as bool) as int)

	i = 0
	while i < 128 && eventManager.events[i] != none
		eventManager.events[i].chance = JsonUtil.GetIntValue(userSettingsFile, "eventManager_event_" + eventManager.events[i].eventName, eventManager.events[i].chance)
		i += 1
	endWhile

	; actors

	; Human Cum Amounts
	n = JsonUtil.FormListCount(userSettingsFile, "RACE_LIST")
	i = 0
	float amount
	while i < n
		raze = JsonUtil.FormListGet(userSettingsFile, "RACE_LIST", i) as Race
		If raze
			StorageUtil.FormListAdd(self, RACE_LIST, raze, false)
			amount = JsonUtil.GetFloatValue(userSettingsFile, "RACE_CUM_AMOUNT_" + raze.GetFormID(), -1)
			if amount >= 0
				StorageUtil.SetFloatValue(raze, inflater.RACE_CUM_AMOUNT, amount)
			EndIf
		EndIf
		i += 1
	endWhile

	; Creature Cum Amounts
	n = defaultCreatureRaceList.Length
	i = 0
	while i < n
		raze = defaultCreatureRaceList[i]
		If raze
			amount = JsonUtil.GetFloatValue(userSettingsFile, "CREATURE_RACE_CUM_AMOUNT_" + raze.GetFormID(), -1)
			if amount >= 0
				StorageUtil.SetFloatValue(raze, inflater.CREATURERACE_CUM_AMOUNT, amount)
			EndIf
		EndIf
		i += 1
	endWhile
	JsonUtil.Unload(userSettingsFile, false)

	PushToNative()
	PushRaceAmounts()
	SyncFromNative()
	inflater.ApplyAllBellies()
	return true
EndFunction
