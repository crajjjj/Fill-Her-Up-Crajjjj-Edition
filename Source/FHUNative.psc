Scriptname FHUNative Hidden
{FillHerUp.dll: the settings in SKSE\Plugins\FillHerUp\FillHerUp.toml, the race tables,
 and the engine's books: what every actor holds and the queue of fill and expel jobs,
 saved in the SKSE co-save.
 Setting keys are "section.name" as in the file (general.enabled, inflation.capacity_ml,
 ...); a key missing from the user's file reads as its shipped default from
 FillHerUp.defaults.toml, and only then as the fallback passed in.
 Amounts: the DLL keeps millilitres, in the pools, the jobs and the file. The natives
 take and answer STEPS of belly, as these scripts and other mods count (see GetUnit).
 GetFloat and SetFloat are the exception: they hand on what the file holds.}

; ---- the mod version: the one place the scripts name it ----------------------------
; major*10000 + minor*100 + patch. FillHerUp.dll must answer the same number.
int Function GetVersion() Global
	return 30200
EndFunction

String Function GetVersionString() Global
	return "3.2.0"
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

; ---- millilitres -------------------------------------------------------------------
; One step of belly is the cum that grows the belly by a tenth of its slider on a 3BA
; body: what 1.0 always meant to these scripts and to the mods that call them. How many
; millilitres that is is the setting inflation.belly_ml (30 unless changed).

; What the DLL counts a step at right now, in millilitres
float Function GetUnit() Global Native

; Take the inflation.belly_ml of the file over and answer what a step is now. While a
; fill or an expulsion runs its scripts hold amounts in steps, so the DLL keeps the old
; number until they are done, and then sends FHU_SettingsChanged for the scripts to come
; back. Only sr_inflateConfig.ReadAmounts calls it.
float Function AdoptUnit() Global Native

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

; ---- leaks drawn by Accurate Penetration (optional) --------------------------------
; Its cum system lets cum run out of a hole and down the skin. aiHole: 1 vaginal, 2 anal,
; 3 oral.

; Can it draw a leak on the actor as she is now?
; 0 = not installed  1 = installed, but a version that cannot draw leaks
; 2 = no opening on her: clothes cover it, her body has none, or she is not loaded
; 3 = yes, if its cum system is switched on, which only LeakHeld can tell
int Function LeakCheck(Actor akActor, int aiHole) Global Native

; Puts cum into the hole, and it runs out from there. One ejaculation is 2 to 2.5. The work
; is done a frame later and nothing says whether it was: ask LeakHeld after a moment.
Function LeakPour(Actor akActor, int aiHole, float afVolume) Global Native

; What is still inside. 0 = nothing, or no leak is drawn there
float Function LeakHeld(Actor akActor, int aiHole) Global Native

; ---- leaks poured by PourFX (optional) ---------------------------------------------
; A stream that falls out of a hole, breaks into drops and leaves a puddle. aiHole: 1
; vaginal, 2 anal, 3 oral.

; PourFX is installed
bool Function PourCheck() Global Native

; Starts an even stream from a hole, or changes the one that runs from it. afFlow: millilitres a
; second (a trickle 5, a jug 100 to 200). It runs until PourStop. False = nothing runs:
; PourFX is missing or switched off, does not know the liquid, or the actor is not here.
bool Function PourFlow(Actor akActor, int aiHole, String asLiquid, float afFlow) Global Native

; The same in spurts, with drips between them. afFirst: how strong the first one of a new pour
; is; afMean: what runs out on average from now on, both millilitres a second. Without the
; liquids cum, cum_yellow and cum_green PourFX is asked for its diluted_milk ones.
bool Function PourSpurts(Actor akActor, int aiHole, String asLiquid, float afFirst, float afMean) Global Native

bool Function PourRuns(Actor akActor, int aiHole) Global Native

; Ends her pours; what is in the air falls, the puddle dries in its own time
Function PourStop(Actor akActor) Global Native

; ---- undressing --------------------------------------------------------------------
; The worn armors that lie on a hole (1 vaginal, 2 anal, 0 either), read from their loaded
; meshes. Never the body, a schlong, a tongue, a Devious Devices device, an item with a
; NoStrip keyword, one without a name or a non-playable extra (pubic hair). Nothing found
; arrives as None: ask "If !items".
Form[] Function FindCovering(Actor akActor, int aiHole) Global Native

; An item nothing may take off or replace: a NoStrip keyword, a Devious Devices device,
; pubic hair
bool Function StaysOn(Armor akArmor) Global Native

; One line per worn armor for the console: what it covers, or why it stays on
String[] Function DescribeWorn(Actor akActor) Global Native

; ---- weapons -----------------------------------------------------------------------
; Where her weapon is, as the game holds it: 1 sheathed, 2 asked to draw, 3 drawing, 4 drawn,
; 5 asked to sheathe, 6 sheathing. 0 = no answer. Actor.IsWeaponDrawn() is true for 4 to 6
; only, so it calls a weapon she is drawing right now "not drawn".
int Function WeaponState(Actor akActor) Global Native

; After the expel idle let an NPC go: FillHerUp.dll looks at her weapon twice a second, and
; if it stays "drawing" or "sheathing" for 3 s of play (an idle played over a draw leaves her
; "drawing" for good), has her sheathe again: with the animation, or at once when the
; animation has nothing to sheathe. Returns at once
Function WeaponWatch(Actor akActor) Global Native

; ---- races -------------------------------------------------------------------------
; How much one orgasm of a partner of this race adds, before the cum multiplier, in
; steps. A humanoid race is looked up by editor ID under [races_ml]; a race without a
; line answers inflation.unlisted_race_ml.
float Function GetRaceAmount(Race akRace) Global Native
bool Function SetRaceAmount(Race akRace, float afAmount) Global Native

; The same for a creature, by SexLab race key ("Wolves") under [creatures_ml]. A key
; seen for the first time is added to the user's file at inflation.unlisted_creature_ml.
float Function GetCreatureAmount(String asRaceKey) Global Native

; One of the 48 creatures of the old race list, by its index there
float Function GetLegacyCreatureAmount(int aiIndex) Global Native
bool Function SetLegacyCreatureAmount(int aiIndex, float afAmount) Global Native

; ---- events ------------------------------------------------------------------------
; The chance of one registered event, under [event_chances]. An event seen for the
; first time is added at aiDefault.
int Function GetEventChance(String asEventName, int aiDefault) Global Native
bool Function SetEventChance(String asEventName, int aiChance) Global Native

; ====================================================================================
; The engine. The DLL keeps the books; sr_inflateQuest and sr_inflateThread do
; everything the player sees and call in here for every number. Other mods keep
; using sr_inflateQuest (QueueActor, InflateTo, GetVaginalCum, ...): these natives are
; FHU's own and may change with any version.
;
; Without the DLL every native here answers 0, false, None or an empty array.
; ====================================================================================

; ---- pools -------------------------------------------------------------------------
; What an actor holds, in steps, always 8 values:
; [0] vaginal  [1] anal  [2] oral
; [3] the vaginal + anal belly as last drawn (behind [0] + [1] while a fill ramps)
; [4] [5] [6] game days of the last vaginal / anal / oral fill, 0 = no timer running
; [7] oral cum the mouth could not hold, waiting for the scene to end
float[] Function GetPools(Actor akActor) Global Native
float Function GetPool(Actor akActor, int aiIndex) Global Native

; Changes with every write to the actor's pools; 0 = she holds nothing
int Function GetPoolSeq(Actor akActor) Global Native

; The DLL has this actor's pools, or had them: its numbers are right, also when they are 0.
; False: StorageUtil may hold what an older version left her (sr_inflateQuest.TakeOver).
bool Function KnowsActor(Actor akActor) Global Native

; Take over what StorageUtil holds for an actor the DLL does not know: the values of
; GetPools, in the same order. False = it knows her already, or all of them are 0.
bool Function ImportPools(Actor akActor, float afVag, float afAnal, float afOral, float afShown, float afLastVag, float afLastAnal, float afLastOral, float afOverflow) Global Native

; She holds nothing from here on, whatever StorageUtil still says (Reset Actors)
Function ForgetActor(Actor akActor) Global Native
; The same for everybody who is in memory. Who is not keeps her belly and her cum.
Function ForgetAllActors() Global Native

; Drops actors whose reference is gone and who were not filled for 30 game days. Their
; StorageUtil copy stays, and is taken over again if they return. Returns how many.
int Function PruneActors(float afNow) Global Native

; Everybody with cum in her who is loaded, enabled, alive and not in a job, one after the
; other: None gets the first, the last one gets None (sr_inflateQuest.RelistActors)
Actor Function NextFilled(Actor akAfter) Global Native
; Somebody who is not dead has cum in her, also when the game has unloaded her
bool Function AnyoneFilled() Global Native

; One fill, in one step. aiMask: 1 vaginal + 2 anal + 4 oral, already settled for the
; actor's sex. aiBelted: the same bits for holes a device blocks.
; [0] 1 = something landed (0: blocked or empty, nothing to animate)
; [1] [2] [3] vaginal / anal / oral before   [4] [5] [6] after
; [7] the belly as drawn before   [8] the vaginal + anal belly to ramp to
; [9] 1 = the whole belly is past the pool size (burst)
float[] Function Fill(Actor akActor, int aiMask, float afAmount, int aiBelted, float afNow, float afPoolMax, float afOralMax) Global Native

; Fill, with ends that let out what the other one cannot hold. aiExits: 2 = the oral overflow
; leaves by the anus instead of waiting for the scene end, + 4 = the anal cum past the burst
; zone leaves by the mouth instead of going into the oral pool.
; [0] to [9] as in Fill  [10] out of the anus  [11] out of the mouth
float[] Function FillSpill(Actor akActor, int aiMask, float afAmount, int aiBelted, float afNow, float afPoolMax, float afOralMax, int aiExits) Global Native

; After the ramp: the drawn belly catches up with the pools.
; [0] 1 = they moved while it ran, draw the belly again
; [1] vaginal  [2] anal  [3] oral  [4] the drawn belly
float[] Function CommitFill(Actor akActor, float afDrawn, float afPoolMax) Global Native

; Take afAmount out of hole 1 (vaginal), 2 (anal) or 3 (oral).
; [0] 1 = that pool is empty now   [1] vaginal  [2] anal  [3] oral
float[] Function Drain(Actor akActor, int aiHole, float afAmount) Global Native

; For the meters of other mods. The pools lose what an expulsion takes in one step at its
; end (Drain), so a widget reading them would stand still until then. The expulsion says how
; much of hole 1 / 2 / 3 has left so far; afAmount <= 0 ends it, and so does the Drain.
; Nothing FHU counts with sees it, and it is not saved (sr_inflateQuest.Leaving).
Function SetLeaving(Actor akActor, int aiHole, float afAmount) Global Native
; GetPool as a meter shows it: [0] [1] [2] less what is leaving, [3] the belly with them
float Function GetMeter(Actor akActor, int aiIndex) Global Native

; The Debug page: hole 1 / 2 / 3 holds afAmount from now on, as far as it fits. Refused while a
; job is on the actor. Ask sr_inflateQuest.SetHole, which does the rest of it too.
; [0] 1 = done  [1] vaginal  [2] anal  [3] oral  [4] 1 = past the pool size (burst)
float[] Function SetPool(Actor akActor, int aiHole, float afAmount, float afNow, float afPoolMax, float afOralMax) Global Native

; Scene end: the oral overflow moves down into the anal pool as far as it has room.
; [0] what was waiting  [1] what moved  [2] anal  [3] vaginal
float[] Function ResolveOverflow(Actor akActor, float afNow, float afPoolMax) Global Native

; aiSteps digestion steps: each takes afRate of the oral pool, afRatio (0..1) of it on into
; the anal pool.
; [0] 1 = there was something to digest  [1] into the anal pool  [2] out of the oral pool
; [3] anal  [4] oral
float[] Function Digest(Actor akActor, float afRate, float afRatio, float afNow, float afPoolMax, int aiSteps) Global Native

; How much hole 1 / 2 / 3 takes to reach afTarget (<= 0: as full as it goes without
; bursting). <= 0 = it is there already.
float Function FillGap(Actor akActor, int aiHole, float afTarget, float afPoolMax, float afOralMax) Global Native

; What happens to one actor this hour, and in the hours since her last check that no check
; ran in (a wait, a sleep, a journey, or she was not here). Counts her as checked.
; aiPlugged: 0 none, 1 vaginal, 2 anal, 3 both. aiMode: 1 = nothing is expelled on its own,
; + 2 = cum is absorbed instead, + 4 = swallowed cum is digested, + 8 = the hours without a
; check count too. afLeave*: what one hour takes out of each hole.
; [0] the bits below  [1] hours counted  [2] vaginal, [3] anal, [4] oral amount that leaves
; [5] digestion steps  [6] game day of the first of them
float[] Function PlanHours(Actor akActor, int aiPlugged, float afNow, float afMinHours, int aiMode, float afPoolMax, float afOralMax, float afLeaveVag, float afLeaveAnal, float afLeaveOral, float afDigestRatio) Global Native

; Her check could not run: the hour is lost, a wait before it is not. None = everyone, and
; all their time up to now: leaking is paused.
Function SkipHours(Actor akActor, float afNow) Global Native

int Function TICK_FERTILITY() Global
	return 1
EndFunction
int Function TICK_EXPEL_VAG() Global
	return 2
EndFunction
int Function TICK_ABSORB_VAG() Global
	return 4
EndFunction
int Function TICK_PLUGGED_VAG() Global
	return 8
EndFunction
int Function TICK_EXPEL_ANAL() Global
	return 16
EndFunction
int Function TICK_ABSORB_ANAL() Global
	return 32
EndFunction
int Function TICK_PLUGGED_ANAL() Global
	return 64
EndFunction
int Function TICK_DIGEST_ORAL() Global
	return 128
EndFunction
int Function TICK_EXPEL_ORAL() Global
	return 256
EndFunction

; ---- jobs --------------------------------------------------------------------------
; A job is one animated fill, expulsion or absorption of one actor. The DLL decides
; whose turn it is: one job at a time per actor, in the order they were queued, and
; as many at once as there are executors (the sr_inflateThread aliases).

; How many executors sr_inflateQuest has. Every load.
Function SetExecutors(int aiCount) Global Native

; aiKind: 0 fill, 1 expel, 2 absorb. Returns the job's id (> 0), or the id of the
; waiting fill it was added to; 0 = refused. abStarted = false: the job waits for
; StartQueued, a minute at most, then it is dropped. abCanWait = false: dropped if the
; actor is busy when its turn comes.
int Function Enqueue(Actor akActor, int aiKind, int aiMask, float afAmount, float afTime, String asCallback, int aiAnimate, bool abCanWait, int aiHole, float afTarget, bool abStarted) Global Native

; The start call for the queued jobs of one group: 0 = fills and expulsions,
; 1 = absorptions. Returns how many it started.
int Function StartQueued(int aiGroup) Global Native

; Hand waiting jobs to free executors. Harmless to repeat.
Function DispatchJobs() Global Native

; The next executor to wake, as its index + 1; 0 = none
int Function NextWake() Global Native

; The next job that was dropped without running and still owes its callback, 0 = none.
; Its Get... natives answer until ForgetJob.
int Function NextDropped() Global Native
Function ForgetJob(int aiJob) Global Native

; An executor comes for its job: returns the id, 0 = nothing for it
int Function TakeJob(int aiSlot) Global Native

; The job is over, however it ended: frees its actor and its executor
Function FinishJob(int aiSlot, int aiJob) Global Native

; Reset Actors: jobs not taken yet are dropped, taken ones are marked (IsJobCancelled).
; None = everybody's.
int Function CancelJobs(Actor akActor) Global Native

; An executor reports the job it is on (0 = none), so a job whose script is gone
; does not hold its actor forever
Function ReconcileSlot(int aiSlot, int aiJob) Global Native

; There is no executor at this index
Function DisableSlot(int aiSlot) Global Native

Actor Function GetJobActor(int aiJob) Global Native
String Function GetJobCallback(int aiJob) Global Native
; [0] kind  [1] mask  [2] amount  [3] seconds  [4] animate  [5] 1 = can wait
; [6] hole (> 0: fill it up to [7])  [7] target. Always 8 values.
float[] Function GetJobData(int aiJob) Global Native
bool Function IsJobCancelled(int aiJob) Global Native

; A job is running on the actor, or about to
bool Function IsActorBusy(Actor akActor) Global Native
int Function GetJobCount() Global Native

; For the console harness (FHUTest)
String Function DescribeJobs() Global Native
String Function DescribePools(Actor akActor) Global Native
