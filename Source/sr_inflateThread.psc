Scriptname sr_inflateThread extends ReferenceAlias
{One executor of the job queue. FillHerUp.dll decides whose turn it is (one job at a time
 per actor, in the order they were queued) and wakes a free executor for each job; the
 executor does what the player sees: the belly ramp, the leak animation, the callback.
 The numbers are the DLL's: every pool change is one native call, copied afterwards to
 the StorageUtil keys other mods read (sr_inflateQuest.Mirror).

 Until 1.1.0 this script also was the queue. The functions and variables of that time
 are still here, because a stack saved by an older version resolves them by name when it
 resumes: they only hand what they find over to the DLL.}

import StorageUtil
Faction Property sla_Arousal Auto
sr_inflateQuest Property inflater auto
sr_inflateConfig Property config auto
bool inf = true
bool isAnal = false
bool isVaginal = false
bool isOral = false
float cumAmount = 0.0
float tme = 0.0
Bool bAnimController
int animate = 0 ; unused during inflation

String cb = ""

bool running = false ; a stack is on this executor's job

; Liveness for CheckAlive(): the stepping loops and WaitAlive bump heartbeat while a
; fill or deflation runs. An executor whose Papyrus stack died (a stack dump under VM
; load, a save cleaner, a script swap mid-fill) keeps running = true, and the DLL keeps
; its actor and the executor itself reserved for the job: nothing else would ever run
; on either.
int heartbeat = 0
int healBeat = -1 ; heartbeat when the pending check started, -1 = none pending
int healTicks = 0
; what a dead stack leaves behind for ReleaseDead to undo
int leakType = 0 ; the cum type StartLeakage ran for, 0 = no leak running
int leakAnim = 0 ; the ANIMATING value StartLeakage wrote
bool cbSent = false

; The executor's one timer cadence while a job runs: the moan tick and the liveness
; check both run on it, so the check counts ticks instead of reading a clock
float Property TIMER_TICK = 10.0 autoreadonly hidden
; A running job that shows no heartbeat for this many ticks has lost its stack
int Property HEAL_TICKS = 6 autoreadonly hidden

bool updateFHU = false
int updateCumType = 0

bool reserved = false ; the executor has a job, from taking it to the end of ResetThread()
int slot = 0 ; this executor's index in the quest's threads, which is how the DLL names it
bool working = false ; it holds the actor's animating faction and the job is running
bool cancelled = false ; CancelWait: drop the job at its next try
bool absorbing = false
; false: the job is dropped when something else is animating its actor
bool canWait = false
int waits = 0 ; tries so far for an actor the manual push holds, one per WAIT_TICK
int fillHole = 0 ; an InflateTo job: fill this hole up to fillTarget; 0 = a plain amount
float fillTarget = -1.0
int jobMask = 0
int jobId = 0 ; the DLL's id of the job this executor is on; 0 = none, or a job from before 1.1.0

float Property WAIT_TICK = 1.0 autoreadonly hidden
; After this many tries the holder may be a dead stack: have the quest check the executors,
; which frees one HEAL_TICKS later. MAX_WAITS is the way out when something else holds her.
int Property HEAL_WAITS = 60 autoreadonly hidden
int Property MAX_WAITS = 180 autoreadonly hidden

; ---------------------------------------------------------------------------------
; The executor
; ---------------------------------------------------------------------------------

; The quest tells every executor its index on every load
Function SetSlot(int index)
	slot = index
EndFunction

; The DLL has a job for this executor (sr_inflateQuest.Dispatch). The job is taken here,
; on the caller's stack, which puts its actor into the alias; the work starts a moment
; later on the executor's own stack. So the timer that starts it is never set on an
; empty alias.
Function Wake(int index)
	if running || reserved || jobId > 0
		return ; busy with something the DLL does not know of: it offers the job again
	endif
	slot = index
	TakeNext()
EndFunction

; What the quest reports to the DLL, so a job whose stack is gone does not keep its actor
int Function CurrentJob()
	return jobId
EndFunction

Event OnUpdate()
	If !running
		if jobId > 0
			TryStart() ; a job just taken, or one whose actor the manual push held: try again
		elseif reserved
			AdoptLegacy() ; a job set up by a version before 1.1.0
		else
			TakeNext()
		endif
		return
	EndIf

	if updateFHU && !inflater.UpdateFHUmoan(GetReference(), updateCumType)
		updateCumType = 0
		updateFHU = false
	EndIf

	if healBeat >= 0
		if heartbeat != healBeat
			healBeat = -1 ; alive
		else
			healTicks += 1
			if healTicks >= HEAL_TICKS
				ReleaseDead()
				return
			endif
		endif
	endif

	if updateFHU || healBeat >= 0
		RegisterForSingleUpdate(TIMER_TICK)
	endif
EndEvent

; Idle and woken: takes the job the DLL assigned to this executor. OnUpdate starts it.
Function TakeNext()
	int id = FHUNative.TakeJob(slot)
	if id <= 0
		return ; a second wake for the same job, or the job was cancelled before this one came
	endif
	; No call between TakeJob's answer and these, so whatever wakes the executor from here
	; on finds it busy. The DLL gives a job to one taker only.
	running = true
	reserved = true
	jobId = id
	working = false
	cancelled = false
	waits = 0
	heartbeat += 1
	healBeat = -1
	healTicks = 0
	cbSent = false
	leakType = 0
	leakAnim = 0
	updateFHU = false
	updateCumType = 0

	Actor t = FHUNative.GetJobActor(id)
	float[] d = FHUNative.GetJobData(id)
	cb = FHUNative.GetJobCallback(id)
	if !t || !d || d.length < 8
		inflater.warn("Job " + id + ": its actor is gone, dropped.")
		ResetThread()
		return
	endif
	ForceRefTo(t)

	int kind = d[0] as int ; 0 fill, 1 expel, 2 absorb
	inf = kind == 0
	absorbing = kind == 2
	jobMask = d[1] as int
	cumAmount = d[2]
	tme = d[3]
	animate = d[4] as int
	canWait = d[5] > 0.0
	fillHole = d[6] as int
	fillTarget = d[7]

	; a vaginal share goes to the anal pool on anyone who is not female
	isVaginal = false
	isAnal = Math.LogicalAnd(inflater.ANAL, jobMask) != 0
	isOral = Math.LogicalAnd(inflater.ORAL, jobMask) != 0
	If Math.LogicalAnd(inflater.VAGINAL, jobMask) != 0
		If inflater.sexlab.GetGender(t) == 1
			isVaginal = true
		Else
			isAnal = true
		EndIf
	EndIf

	; taken and not started: the state OnUpdate starts a job from (and CheckAlive sets
	; the timer again for, should it get lost)
	running = false
	RegisterForSingleUpdate(0.05)
EndFunction

; Runs the job this executor took. The DLL made sure no other job is on the actor, but the
; manual push and its fail motion have no job: they hold the animating faction, and while
; they do the job waits here (OnUpdate tries again) or, if it can't wait, is dropped.
Function TryStart()
	running = true
	heartbeat += 1
	healBeat = -1
	Actor t = GetActorReference()
	if !t
		inflater.warn("Job " + jobId + ": can't process, Actor Reference is None.")
		ResetThread()
		return
	endIf
	bool dllCancel = FHUNative.IsJobCancelled(jobId)
	bool held = t.IsInFaction(inflater.inflaterAnimatingFaction)
	; No call from this test to working = true, so CancelWait comes before it or not at all
	if cancelled || dllCancel
		log("Waiting job cancelled.")
		DropJob(t)
		return
	endif
	if held
		if !canWait || waits >= MAX_WAITS
			log("Can't process, she is already animating.", 1)
			DropJob(t)
			return
		endif
		if waits == 0
			log("Already animating, this job waits for its turn.")
		elseif waits == HEAL_WAITS
			inflater.CheckThreads()
		endif
		waits += 1
		running = false
		RegisterForSingleUpdate(WAIT_TICK)
		return
	endif
	working = true
	t.AddToFaction(inflater.inflaterAnimatingFaction)
	t.SetFactionRank(inflater.inflaterAnimatingFaction, 1)
	inflater.TakeOver(t, true) ; what an older version left in her, before anything changes it

	if waits > 0
		log("Her turn after " + waits + " tries.")
	endif
	If inf
		if fillHole > 0
			; other fills may have landed since InflateTo measured the gap
			cumAmount = inflater.FillGap(t, fillHole, fillTarget)
		endif
		if fillHole > 0 && cumAmount <= 0.0
			log("Already filled up to the target.")
			SendJobCallback(t, inflater.GetVaginalCum(t), inflater.GetAnalCum(t), inflater.GetOralCum(t))
		else
			Inflate()
			if !cbSent && cb != "fhu.playerInflated"
				; nothing landed (a belt, an empty fill), and a script may be chained on
				; the callback. Not FHU's own: that one applies the partner's cum effect.
				SendJobCallback(t, inflater.GetVaginalCum(t), inflater.GetAnalCum(t), inflater.GetOralCum(t))
			endif
		endif
		if !t.IsInFaction(inflater.slAnimatingFaction)
			; no scene, or it ended while the fill waited or ramped: the scene end is
			; what resolves the oral overflow, and it is not coming
			inflater.HandleOralOverflow(t)
		endif
	ElseIf absorbing
		Absorb()
	Else
		Deflate()
	EndIf
	t.RemoveFromFaction(inflater.inflaterAnimatingFaction)
	ResetThread()
EndFunction

; Reset Actors: a job still waiting would land on the actor who was just emptied. Its next
; try drops it. a = None cancels whoever the job is for. (Jobs no executor has taken yet
; are cancelled in the DLL, see sr_inflateQuest.CancelWaitingJobs.)
Function CancelWait(Actor a)
	if a && GetActorReference() != a
		return
	endif
	if reserved && !working ; no call before the write, see TryStart
		cancelled = true
	endif
EndFunction

; Ends a job that never ran. Its callback is sent all the same, or a script chained on it
; (a cum pump holding the player's controls) waits forever. Not FHU's own player
; callback: that one applies the partner's cum effect, and no cum landed.
Function DropJob(Actor t)
	if cb != "fhu.playerInflated"
		SendJobCallback(t, inflater.GetVaginalCum(t), inflater.GetAnalCum(t), inflater.GetOralCum(t))
	endif
	ResetThread()
EndFunction

; The end of every job, also of one from before 1.1.0. Frees the executor here first and
; tells the DLL last, which then frees the actor and hands out whatever waited for either.
Function ResetThread()
	UnregisterForUpdate()
	UnregisterForModEvent(inflater.START_INFLATION)
	UnregisterForModEvent(inflater.START_ABSORPTION)
	Actor legacy = None
	if jobId <= 0 && running
		; a job an older version started: its stack wrote the pools to StorageUtil
		legacy = GetActorReference()
	endif
	clear()
	if reserved && jobId <= 0
		inflater.ReleaseActor(slot) ; the quest's own list, from before 1.1.0
	endif
	int id = jobId
	int index = slot
	; All in one go, with no call in between: until here the executor still counts as
	; busy, so neither a wake nor a start from before 1.1.0 gets into a half-cleared one
	ClearJob()
	if legacy
		inflater.ImportActor(legacy)
	endif
	if id <= 0
		; slot is only certain for a job the DLL gave out
		index = inflater.threads.Find(self)
		if index >= 0
			slot = index
		endif
	endif
	if index >= 0
		FHUNative.FinishJob(index, id)
	endif
	inflater.Dispatch()
	if id <= 0 && index >= 0
		; the DLL did not know this executor was busy and may have given it a job meanwhile
		RegisterForSingleUpdate(0.1)
	endif
EndFunction

; Only assignments: calling it gives nothing else a chance to run in between
Function ClearJob()
	updateFHU = false
	updateCumType = 0
	healBeat = -1
	healTicks = 0
	leakType = 0
	leakAnim = 0
	cbSent = false
	canWait = false
	cancelled = false
	waits = 0
	fillHole = 0
	fillTarget = -1.0
	jobId = 0
	working = false
	running = false
	reserved = false
EndFunction

; The job's callback, once: an inflation sends the actor and the three pools, a
; deflation or absorption vaginal and anal only (the two shapes callers handle)
Function SendJobCallback(Actor akActor, float v, float a, float o)
	cbSent = true
	If cb == ""
		return
	EndIf
	Int eid = ModEvent.Create(cb)
	ModEvent.PushForm(eid, akActor)
	ModEvent.PushFloat(eid, v)
	ModEvent.PushFloat(eid, a)
	If inf
		ModEvent.PushFloat(eid, o)
	EndIf
	ModEvent.Send(eid)
EndFunction

; ---------------------------------------------------------------------------------
; The work
; ---------------------------------------------------------------------------------

Function doInflation(Actor p, bool isVaginalOrAnal, float currentInf, float startVag, float startAn, float startOral)
	if !running || GetActorReference() != p
		; a stack restored from an older save runs the code saved with it, which
		; has no heartbeat, but the functions it calls are this file's: once
		; CheckAlive released it, its belly writes end here
		return
	endif
	If currentInf <= 0
		currentInf = 0
	EndIf
	if inflater.UseSlifNG()
		; one key, ramped by the engine; the pools not being animated stand at their start values
		if isVaginalOrAnal
			inflater.SlifBelly(p, currentInf + startOral, config.BodyMorphApplyPeriod)
		else
			inflater.SlifBelly(p, currentInf + startVag + startAn, config.BodyMorphApplyPeriod)
		endif
		return
	endif
	if config.BodyMorph
		if isVaginalOrAnal
				; to cover same morph for oral and vag/anal
			If (inflater.InflateMorph == inflater.InflateMorph4)
				inflater.SetBellyMorphValue(p, currentInf + inflater.GetOralCum(p), inflater.InflateMorph)
			else
				;inflater.SetBellyMorphValue(p, currentInf, "PregnancyBelly")
				inflater.SetBellyMorphValue(p, currentInf, inflater.InflateMorph)
			endif
			;log("deflate SetBellyMorphValue currentInf:" + currentInf + inflater.GetOralCum(p) + ".Cum:" + cum )
			if inflater.InflateMorph2 != ""
				;log("deflate SetBellyMorphValue2 currentInf:" + currentInf + inflater.GetOralCum(p) + ".Cum:" + cum )
				inflater.SetBellyMorphValue(p, currentInf, inflater.InflateMorph2)
			endIf
			if inflater.InflateMorph3 != ""
				;log("deflate SetBellyMorphValue3 currentInf:" + currentInf + inflater.GetOralCum(p) + ".Cum:" + cum )
				inflater.SetBellyMorphValue(p, currentInf, inflater.InflateMorph3)
			endif
		else ; Oral
			; to cover same morph for oral and vag/anal
			If (inflater.InflateMorph == inflater.InflateMorph4)
				inflater.SetBellyMorphValue(p, currentInf + inflater.GetInflation(p), inflater.InflateMorph)
			elseif inflater.InflateMorph4 != ""
				inflater.SetBellyMorphValue(p, currentInf, inflater.InflateMorph4)
				;log("deflate SetBellyMorphValue4 currentInf:" + currentInf + inflater.GetOralCum(p) + ".Cum:" + cum )
			endif
		endif
		inflater.FinishBellyMorphs(p)
	endif

	if !config.BodyMorph ;SLIF: oralcum now inflates belly node also. Should be capped by cum condition in deflate function
		; ( add by 15, sent to SLIF sum of all pools
		if isVaginalOrAnal
			;log(" deflate SetNodeScale currentInf:" + currentInf + inflater.GetOralCum(p) + ".Cum:" + cum )
			inflater.SetNodeScale(p, "NPC Belly", currentInf + startOral)
		else ; Oral
			;log("deflate SetNodeScale currentInf:" + currentInf + inflater.GetInflation(p) + ".Cum:" + cum )
			inflater.SetNodeScale(p, "NPC Belly", currentInf + startVag + startAn)
		endif
		; by 15 )
	endif
EndFunction

Function Inflate()
	If cumAmount == 0
		return
	EndIf

	Actor akActor = GetActorReference()

	log("Inflating, anal: " + isAnal + ", vaginal: " + isVaginal + ", oral: " + isOral + ", cum amount: " + cumAmount)
	if inflater.GetState() == ""
		inflater.GoToState("MonitoringInflation")
	EndIf

	; a hole a device blocks takes nothing; its share is lost, the oral share still lands
	int mask = 0
	int belted = 0
	If isVaginal
		mask += inflater.VAGINAL
		If inflater.isBelted(akActor, 1)
			belted += inflater.VAGINAL
		EndIf
	EndIf
	If isAnal
		mask += inflater.ANAL
		If inflater.isBelted(akActor, 2)
			belted += inflater.ANAL
		EndIf
	EndIf
	If isOral
		mask += inflater.ORAL
	EndIf

	; The whole fill in one step in the DLL: the split between the holes, the cap at the
	; burst zone (anal cum past it backs up into the mouth) and the oral overflow, which
	; waits for the scene end. Nothing else can write the pools in between, which is what
	; used to lose fills.
	float poolMax = inflater.GetPoolSize(akActor)
	float[] r = FHUNative.Fill(akActor, mask, cumAmount, belted, inflater.GameDaysPassed.GetValue(), poolMax, inflater.GetOralPoolSize(akActor))
	If !r || r.length < 10 || r[0] <= 0.0
		log("Blocked by a belt, or nothing to add: done.")
		return
	EndIf
	inflater.Mirror(akActor)
	ScheduleTullAnimatedCreampieUnequip()

	float startVag = r[1]
	float startAn = r[2]
	float startOral = r[3]
	float vagCum = r[4]
	float analCum = r[5]
	float oralCum = r[6]
	float currentInflation = r[7]
	float currentOralInflation = startOral
	float inflationTarget = r[8]
	; the whole belly (vaginal + anal + oral) past the normal pool size
	bool bursting = r[9] > 0.0

	float inflationOralAmount = oralCum - startOral
	float inflationAmount = inflationTarget - currentInflation

	log("Status: current inflation: " + currentInflation + ", target: " + inflationTarget + ", vaginal cum: " + vagCum + ", anal cum: " + analCum + ", oral cum: " + oralCum )
	if tme > 6.0
		tme = 6.0
	endif
	int steps =  Math.Ceiling(tme / 0.2)
	if steps < 1
		steps = 1 ; a time of 0 divided by zero and the loops below never advanced
	endif
	float step = inflationAmount / steps
	float oralstep = inflationOralAmount / steps
	float inflationTick = inflater.config.BodyMorphApplyPeriod
	float tick = inflationTick
	bool BodyMorphApplied = true

	if(inflater.config.bellyScale)
		if inflater.UseSlifNG()
			; SLIF NG ramps natively: send the final belly once, sized to land in tme
			inflater.SlifBelly(akActor, inflationTarget + oralCum, tme)
			WaitAlive(tme)
		else
		; counted: a step too small to move the float (a refill at the cap leaves a
		; one-ulp gap) used to spin here forever, rewriting one belly value every
		; tick against whatever else touched the actor - the "oscillating belly"
		int n = 0
		while n < steps && currentInflation < inflationTarget
			n += 1
			heartbeat += 1
			currentInflation += step
			BodyMorphApplied = false
			tick -= 0.2
			if(tick <= 0)
				doInflation(akActor, true, currentInflation, startVag, startAn, startOral)
				tick = inflationTick
				BodyMorphApplied = true
			endif
			Utility.wait(0.2)
		EndWhile
		if !BodyMorphApplied
			doInflation(akActor, true, inflationTarget, startVag, startAn, startOral)
		Endif

		tick = inflationTick
		BodyMorphApplied = true
		n = 0
		while n < steps && currentOralInflation < oralCum
			n += 1
			heartbeat += 1
			currentOralInflation += oralstep
			tick -= 0.2
			BodyMorphApplied = false
			if(tick <= 0)
				doInflation(akActor, false, currentOralInflation, startVag, startAn, startOral)
				tick = inflationTick
				BodyMorphApplied = true
			endif
			Utility.wait(0.2)
		EndWhile

		if !BodyMorphApplied
			doInflation(akActor, false, oralCum, startVag, startAn, startOral)
		endif
		endif
	EndIf

	If bursting
		if akActor == inflater.Player
			If Utility.RandomInt(0, 99) < 50
				inflater.notify("$FHU_BURST_START01")
			Else
				inflater.notify("$FHU_BURST_START02")
			EndIf
		EndIf
		If !akActor.HasMagicEffectWithKeyword(inflater.sr_WhyWontYouDispel)
			akActor.AddSpell(inflater.sr_inflateBurstSpell, false)
		EndIf
	EndIf

	log("Inflated to: " + currentInflation + "(" + inflationTarget + ")" )

	; The drawn belly catches up with the pools. They can have moved while the ramp ran
	; (a scene that ended moved the oral overflow into the anal pool, digestion, Reset
	; Actors), and the ramp drew the belly without that.
	float[] c = FHUNative.CommitFill(akActor, inflationTarget, poolMax)
	inflater.Mirror(akActor)
	If c && c.length >= 5
		vagCum = c[1]
		analCum = c[2]
		oralCum = c[3]
		If c[0] > 0.0
			inflater.ApplyBellyMorphs(akActor)
		EndIf
	EndIf

	; emptied while the ramp ran (Reset Actors, a push): she is not listed again
	If vagCum + analCum + oralCum > 0.0
		FormListAdd(inflater, inflater.INFLATED_ACTORS, akActor, false)
	EndIf
	inflater.UpdateFaction(akActor)
	inflater.UpdateOralFaction(akActor)
	inflater.EncumberActor(akActor)

	SendJobCallback(akActor, startVag, startAn, startOral)

	If akActor == inflater.player;No Oral state is needed.
		If isVaginal
			inflater.SendPlayerCumUpdate(vagCum, false)
		EndIf
		If isAnal
			inflater.SendPlayerCumUpdate(analCum, true)
		EndIf
	EndIf
EndFunction

Function RegisterFHUUpdate(int CumType)
	updateCumType = CumType
	updateFHU = true
	RegisterForSingleUpdate(TIMER_TICK)
EndFunction

Function ScheduleTullAnimatedCreampieUnequip()
	; Delegate to the quest-side scheduler. Scheduling on this thread never
	; worked: ResetThread() runs right after the task and kills the pending
	; update (UnregisterForUpdate) and the actor reference (clear), so the
	; unequip could never fire and the overlay stayed on forever.
	inflater.ScheduleTullAnimatedCreampieUnequip(GetActorReference())
EndFunction

; Takes cumAmount out of one hole after the ramp and does what an emptied hole ends.
; Returns the pools as they are now: [0] vaginal [1] anal [2] oral
float[] Function DrainHole(Actor akActor, int hole)
	float[] now = new float[3]
	float[] d = FHUNative.Drain(akActor, hole, cumAmount)
	inflater.Mirror(akActor)
	If !d || d.length < 4
		now[0] = inflater.GetVaginalCum(akActor)
		now[1] = inflater.GetAnalCum(akActor)
		now[2] = inflater.GetOralCum(akActor)
		return now
	EndIf
	now[0] = d[1]
	now[1] = d[2]
	now[2] = d[3]
	If d[0] > 0.0 ; that pool is empty now
		If hole == 2
			inflater.EndImpregnation(akActor, 2)
			FormListClear(akActor, "sr.inflater.analinjector")
		ElseIf hole == 1
			inflater.EndImpregnation(akActor, 1)
			if akActor == inflater.player
				inflater.sr_InjectorFormlist.revert()
			else
				FormListClear(akActor, "sr.inflater.injector")
			EndIf
		EndIf
	EndIf
	return now
EndFunction

Function Deflate()
	Actor akActor = GetActorReference()
	;log("Deflating")
	int Cumtype
	If !isOral
		isAnal = !isVaginal ; A bit of hack to have the same parameter on both inflate and deflate despite different usage
	EndIf

	float currentInflation

	float vagCum = 0.0
	float analCum = 0.0
	float oralCum = 0.0
	float shown = 0.0
	float[] held = FHUNative.GetPools(akActor)
	If held && held.length >= 8
		vagCum = held[0]
		analCum = held[1]
		oralCum = held[2]
		shown = held[3]
	EndIf
	float deflationTick = inflater.config.BodyMorphApplyPeriod
	float tick = deflationTick
	bool BodyMorphApplied = true
	; Starting values for the callback, current values can be fetched directly
	float startVag = vagCum
	float startAn = analCum
	float startOral = oralCum
	float totalInf
	float maxInflation

	if isVaginal
		currentInflation = shown
		totalInf = vagCum + analCum
		Cumtype = 1
		maxInflation = inflater.config.maxInflation
		log("deflateTarget Vaginal = "+vagCum+" + "+analCum+" - "+cumAmount)
	elseif isAnal
		currentInflation = shown
		totalInf = vagCum + analCum
		Cumtype = 2
		maxInflation = inflater.config.maxInflation
		log("deflateTarget Anal = "+vagCum+" + "+analCum+" - "+cumAmount)
	elseif isOral
		currentInflation = oralCum
		totalInf = oralCum
		Cumtype = 3
		maxInflation = inflater.config.OralmaxInflation
		log("deflateTarget Oral = "+oralCum+" - "+cumAmount)
	endif

	if Cumtype > 0
		inflater.UnequipTullAnimatedCreampieCumItem(akActor, Cumtype)
	endif

	if isVaginal || isAnal
		maxInflation *= inflater.BURST_MULT ; match the inflate cap (burst overflow zone) for any fill
	EndIf

	float deflateTarget = totalInf - cumAmount

	if deflateTarget < 0.0
		deflateTarget = 0.0
	endif

	If totalInf > maxInflation && deflateTarget < maxInflation
		log("Combined total higher than max and target lower than max! total: "+totalInf+", target: "+deflateTarget+", max: "+maxInflation, 1)
;		deflateTarget = totalInf - cumAmount;Duplicate
	EndIf

	float deflationAmount = currentInflation - deflateTarget
;	float deflationOralAmount = currentInflation - deflateTarget
	int steps = Math.Ceiling(tme / 0.2)
	if steps < 1
		steps = 1
	endif
	float step

;	if isAnal || isVaginal
		step = deflationAmount / steps
;	elseif isOral
;		step = deflationOralAmount / steps
;	endif


	log("DefAmount: " + deflationAmount + ", total time: " + tme + ", steps: " + steps + ", step: " + step)

	leakType = Cumtype ; before the call: a stack that dies inside it still gets undone
	inflater.StartLeakage(akActor, Cumtype, animate)
	leakAnim = GetIntValue(akActor, inflater.ANIMATING)
	RegisterFHUUpdate(Cumtype)

	If akActor.Is3DLoaded()
		inflater.Moan(akActor)
	EndIf
	if isOral || deflateTarget < maxInflation
		; Only actually deflate if total cum is less than max belly size
		If inflater.config.bellyScale
			If akActor.Is3DLoaded()
				if inflater.UseSlifNG()
					; SLIF NG ramps natively: send the final belly once, sized to land in tme
					if isAnal || isVaginal
						inflater.SlifBelly(akActor, deflateTarget + startOral, tme)
					else
						inflater.SlifBelly(akActor, deflateTarget + startVag + startAn, tme)
					endif
					WaitAlive(tme)
				else
				int n = 0
				while n < steps && currentInflation > deflateTarget
					n += 1
					heartbeat += 1
					currentInflation -= step
					tick -= 0.2
					BodyMorphApplied = false
					if(tick <= 0)
						doInflation(akActor, (isAnal || isVaginal), currentInflation, startVag, startAn, startOral)
						tick = deflationTick
						BodyMorphApplied = true
					endif
					Utility.Wait(0.2)
				endWhile
				endif
			EndIf

			if !BodyMorphApplied
				doInflation(akActor, (isAnal || isVaginal), deflateTarget, startVag, startAn, startOral)
			Endif
		Else
			WaitAlive(tme)
		EndIf

		if isAnal || isVaginal
			akActor.RemoveSpell(inflater.sr_inflateBurstSpell)
		endif

		log("Deflated to: " + deflateTarget +" (" +currentInflation + ")")
		; the amount leaves the pool now, in one step in the DLL (under 0.1 left the pool
		; is empty and its timer stops; the drawn belly follows the two belly pools)
		int hole = 3
		if isAnal
			hole = 2
		Elseif isVaginal
			hole = 1
		EndIf
		float[] left = DrainHole(akActor, hole)
		vagCum = left[0]
		analCum = left[1]
		oralCum = left[2]
	Else
		log("Deflate blocked by bursting")
		WaitAlive(tme)
	endIf

	inflater.StopLeakage(akActor, Cumtype)
	leakType = 0

	If animate == 2 || animate == -2
		; burst release just ended - show the Tull creampie overlay on the
		; released hole for the MCM clean-delay (no-op without Tull enabled;
		; the remaining fill is at the normal cap so the threshold passes)
		inflater.UpdateTullAnimatedCreampieCumItem(akActor, Cumtype)
	EndIf

	log("Cum amounts after deflation, v: "+ vagCum +", a: "+ analCum +", t: "+ (analCum+vagCum) + ", o: " + oralCum)

	if Cumtype < 3
		if ( analCum <= 0.0 && vagCum <= 0.0 )
			If(inflater.config.bellyScale)
				doInflation(akActor, true, 0.0, startVag, startAn, startOral)
			EndIf
		else
			inflater.UpdateFaction(akActor)
			inflater.EncumberActor(akActor)
		endif
	elseif Cumtype == 3
		if OralCum <= 0.0
			If(inflater.config.bellyScale)
				doInflation(akActor, false, 0.0, startVag, startAn, startOral)
			endif
		Else
			inflater.UpdateOralFaction(akActor)
		EndIf
	endif

	if analCum <= 0.0 && vagCum <= 0.0 && OralCum <= 0.0
		FormListRemove(inflater, inflater.INFLATED_ACTORS, akActor, true)
		inflater.RemoveAllLeakItems(akActor) ; last visit for this actor - sweep any orphaned overlay before they leave the list
		inflater.RemoveFaction(akActor)
		inflater.UnencumberActor(akActor)
		if akActor == inflater.player
			inflater.sr_plugged.setValueInt(0)
		endif
	endif

	SendJobCallback(akActor, startVag, startAn, startOral)

	If akActor == inflater.player;No Oral state is needed. Oral is Wip
		If isVaginal
			inflater.SendPlayerCumUpdate(vagCum, false)
		EndIf
		If isAnal
			inflater.SendPlayerCumUpdate(analCum, true)
		EndIf
	EndIf

	; Update arousal
	int eid = ModEvent.Create("slaUpdateExposure")
	ModEvent.PushForm(eid, akActor)
	ModEvent.PushFloat(eid, ((startVag - vagCum) + (startAn - analCum)) * 2.5)
	ModEvent.Send(eid)
EndFunction

Function Absorb()
	Actor akActor = GetActorReference()
	log("Absorbing")
	int Cumtype
	float currentInflation

	float vagCum = 0.0
	float analCum = 0.0
	float oralCum = 0.0
	float shown = 0.0
	float[] held = FHUNative.GetPools(akActor)
	If held && held.length >= 8
		vagCum = held[0]
		analCum = held[1]
		oralCum = held[2]
		shown = held[3]
	EndIf
	float deflationTick = inflater.config.BodyMorphApplyPeriod
	float tick = deflationTick
	bool BodyMorphApplied = true
	; Starting values for the callback, current values can be fetched directly
	float startVag = vagCum
	float startAn = analCum
	float startOral = oralCum
	float totalInf
	float maxInflation

	if isVaginal
		currentInflation = shown
		totalInf = vagCum + analCum
		Cumtype = 1
		maxInflation = inflater.config.maxInflation
	elseif isAnal
		currentInflation = shown
		totalInf = vagCum + analCum
		Cumtype = 2
		maxInflation = inflater.config.maxInflation
	elseif isOral
		currentInflation = oralCum
		totalInf = oralCum
		Cumtype = 3
		maxInflation = inflater.config.OralmaxInflation
	endif

	if Cumtype > 0
		inflater.UnequipTullAnimatedCreampieCumItem(akActor, Cumtype)
	endif

	if isVaginal || isAnal
		maxInflation *= inflater.BURST_MULT ; match the inflate cap (burst overflow zone) for any fill
	endif

	float deflateTarget = totalInf - cumAmount
	log("AbsorbTarget = "+vagCum+" + "+analCum+" - "+cumAmount)
	if deflateTarget < 0.0
		deflateTarget = 0.0
	endif
	If totalInf > maxInflation && deflateTarget < maxInflation
		log("Combined total higher than max and target lower than max! total: "+totalInf+", target: "+deflateTarget+", max: "+maxInflation, 1)
;		deflateTarget = totalInf - cumAmount;Duplicate
	EndIf

	float deflationAmount = currentInflation - deflateTarget
	int steps = Math.Ceiling(tme / 0.2);Time for animation
	if steps < 1
		steps = 1
	endif
	float step

	;if isAnal || isVaginal
		step = deflationAmount / steps
	;elseif isOral
	;	step == inflationOralAmount / steps
	;endif

	;akActor.setfactionrank(sla_Arousal, akActor.getfactionrank(sla_Arousal) + 10) ; It doesn't work
	log("cumAmount: " + cumAmount)
	log("AbsorbAmount: " + deflationAmount + ", total time: " + tme + ", steps: " + steps + ", step: " + step)

	;inflater.StartLeakage(akActor, isAnal, animate)
	If akActor.Is3DLoaded()
		inflater.Moan(akActor)
	EndIf
	; do we need block absorb on bursting effect?
	if isOral || deflateTarget < maxInflation
		; Only actually deflate if total cum is less than max belly size - loo
		If inflater.config.bellyScale
			If akActor.Is3DLoaded()
				if inflater.UseSlifNG()
					; SLIF NG ramps natively: send the final belly once, sized to land in tme
					if isAnal || isVaginal
						inflater.SlifBelly(akActor, deflateTarget + startOral, tme)
					else
						inflater.SlifBelly(akActor, deflateTarget + startVag + startAn, tme)
					endif
					WaitAlive(tme)
				else
				int n = 0
				while n < steps && currentInflation > deflateTarget
					n += 1
					heartbeat += 1
					currentInflation -= step
					tick -= 0.2
					BodyMorphApplied = false
					if(tick <= 0)
						doInflation(akActor, (isAnal || isVaginal), currentInflation, startVag, startAn, startOral)
						tick = deflationTick
						BodyMorphApplied = true
					endif
					Utility.Wait(0.2)
				endWhile
				endif
			EndIf

			If !BodyMorphApplied
				doInflation(akActor, (isAnal || isVaginal), deflateTarget, startVag, startAn, startOral)
			Endif
		Else
			WaitAlive(tme)
		EndIf

		if isAnal || isVaginal
			akActor.RemoveSpell(inflater.sr_inflateBurstSpell)
		endif

		log("Absorb to: " + deflateTarget +" (" +currentInflation + ")")
		int hole = 3
		if isAnal
			hole = 2
		Elseif isVaginal
			hole = 1
		EndIf
		float[] left = DrainHole(akActor, hole)
		vagCum = left[0]
		analCum = left[1]
		oralCum = left[2]
	Else
		log("Absorb blocked by bursting")
		WaitAlive(tme)
	endIf

	log("Cum amounts after absorb, v: "+ vagCum +", a: "+ analCum +", t: "+ (analCum+vagCum) + ", o: " + oralCum)
	if Cumtype < 3
		if ( analCum <= 0.0 && vagCum <= 0.0 )
			If(inflater.config.bellyScale)
				doInflation(akActor, true, 0.0, startVag, startAn, startOral)
			EndIf
		else
			inflater.UpdateFaction(akActor)
			inflater.EncumberActor(akActor)
		endif
	elseif Cumtype == 3
		if OralCum <= 0.0
			If(inflater.config.bellyScale)
				doInflation(akActor, false, 0.0, startVag, startAn, startOral)
			endif
		Else
			inflater.UpdateOralFaction(akActor)
		EndIf
	endif

	if analCum == 0.0 && vagCum == 0.0 && OralCum == 0.0
		FormListRemove(inflater, inflater.INFLATED_ACTORS, akActor, true)
		inflater.RemoveAllLeakItems(akActor) ; last visit for this actor - sweep any orphaned overlay before they leave the list
		inflater.RemoveFaction(akActor)
		inflater.UnencumberActor(akActor)
		if akActor == inflater.player
			inflater.sr_plugged.setValueInt(0)
		endif
	endif

	SendJobCallback(akActor, startVag, startAn, startOral)

	If akActor == inflater.player;No Oral state is needed. Oral is Wip
		If isVaginal
			inflater.SendPlayerCumUpdate(vagCum, false)
		EndIf
		If isAnal
			inflater.SendPlayerCumUpdate(analCum, true)
		EndIf
	EndIf

	; Update arousal
	int eid = ModEvent.Create("slaUpdateExposure")
	ModEvent.PushForm(eid, akActor)
	ModEvent.PushFloat(eid, ((startVag - vagCum) + (startAn - analCum)) * 2.5)
	ModEvent.Send(eid)
EndFunction

; ---------------------------------------------------------------------------------
; Stacks that die
; ---------------------------------------------------------------------------------

; A Utility.Wait in slices that bump the heartbeat, so CheckAlive can tell a stack
; sitting in a long wait (a 30 s scripted deflation) from one that is gone
Function WaitAlive(float secs)
	while secs > 0.0
		heartbeat += 1
		if secs > 1.0
			Utility.Wait(1.0)
		else
			Utility.Wait(secs)
		endif
		secs -= 1.0
	endWhile
	heartbeat += 1
EndFunction

; This executor is running a job on a (alive or not: CheckAlive tells which). A job from
; before 1.0.7 has no reserved and no working
bool Function Holds(Actor a)
	return (working || (running && !reserved)) && a && GetActorReference() == a
EndFunction

; Called by the quest on every game load, every MCM close, every game hour while anyone
; is inflated, and from Reset Actors.
; A running job proves it is alive by moving heartbeat; HEAL_TICKS ticks without
; a beat mean its stack is gone (see the heartbeat comment at the top). Ticks and
; Utility.Wait both stop in menus, so a live stack, which beats at least once a
; second, always beats long before the count runs out. A check already pending
; keeps its count, so calling this again never restarts it; only its timer is set
; again, because the tick that would have done that can lose its stack too.
Function CheckAlive()
	if !running
		; its timer again, in case the tick was lost, at the pace it had: with TIMER_TICK a
		; job about to start would start ten seconds late
		if jobId > 0
			if waits > 0
				RegisterForSingleUpdate(WAIT_TICK)
			else
				RegisterForSingleUpdate(0.05)
			endif
		elseif reserved
			RegisterForSingleUpdate(TIMER_TICK) ; OnUpdate hands an old job over
		endif
		return
	endif
	; no actor is no reason to skip it: she can be deleted under a dead stack
	if healBeat < 0
		healBeat = heartbeat
		healTicks = 0
	endif
	RegisterForSingleUpdate(TIMER_TICK) ; replaces a pending moan tick, which runs on TIMER_TICK too
EndFunction

; The stack is gone: undo what it held (the leak animation with its control lock,
; the animating faction), let a scene chained on the callback go on, free the executor
Function ReleaseDead()
	Actor a = GetActorReference()
	if a && reserved && !working && canWait
		; it died trying for its turn, and the actor is somebody else's: go on waiting
		healBeat = -1
		healTicks = 0
		waits += 1
		running = false
		RegisterForSingleUpdate(WAIT_TICK)
		return
	endif
	if a
		log("Executor lost its stack, releasing.", 1)
		if leakType > 0
			if GetIntValue(a, inflater.ANIMATING) == 0
				; Reset Actors clears it, and StopLeakage reads it to restore controls
				SetIntValue(a, inflater.ANIMATING, leakAnim)
			endif
			inflater.StopLeakage(a, leakType)
		endif
		if Holds(a)
			a.RemoveFromFaction(inflater.inflaterAnimatingFaction)
		endif
		if !cbSent
			SendJobCallback(a, inflater.GetVaginalCum(a), inflater.GetAnalCum(a), inflater.GetOralCum(a))
		endif
	endif
	ResetThread()
EndFunction

; ---------------------------------------------------------------------------------
; From before 1.1.0
; The quest used to pick a slot per job (Reserve, SetWait, SetUp) and start all of them
; with one broadcast. Nothing in 1.1.0 calls these any more. They are reached by a save
; made by an older version: a stack that resumes in the middle of queueing, a slot whose
; job was waiting for its start or for its actor, a mod event registered back then.
; Whatever they find goes to the DLL's queue (AdoptLegacy).
; ---------------------------------------------------------------------------------

bool Function Reserve(int index)
	if reserved || running || jobId > 0
		return false
	endif
	reserved = true
	slot = index
	cancelled = false
	; nothing of the last job may pass for this one if SetUp never comes
	isVaginal = false
	isAnal = false
	isOral = false
	cumAmount = 0.0
	cb = ""
	if GetReference() != None
		reserved = false
		return false
	endif
	RegisterForSingleUpdate(TIMER_TICK) ; OnUpdate hands the job over, or frees the slot
	return true
EndFunction

Function SetWait(bool wait, int hole, float target)
	canWait = wait
	fillHole = hole
	fillTarget = target
EndFunction

; A new fill no longer joins one waiting here: the DLL does that for its own queue
bool Function Merge(Actor a, int poolMask, float amount, String callback)
	return false
EndFunction

Function SetUp(bool inflate, int poolMask, float amount, float time = 3.0, String callback = "", int DoAnimate = 0 )
	absorbing = false
	SetLegacyJob(inflate, poolMask, amount, time, callback, DoAnimate)
EndFunction

Function SetUpAbsorb(bool inflate, int poolMask, float amount, float time = 6.0, String callback = "", int DoAnimate = 0 )
	absorbing = true
	SetLegacyJob(inflate, poolMask, amount, time, callback, DoAnimate)
EndFunction

Function SetLegacyJob(bool inflate, int poolMask, float amount, float time, String callback, int DoAnimate)
	inf = inflate
	isVaginal = Math.LogicalAnd(inflater.VAGINAL, poolMask) != 0
	isAnal = Math.LogicalAnd(inflater.ANAL, poolMask) != 0
	isOral = Math.LogicalAnd(inflater.ORAL, poolMask) != 0
	jobMask = poolMask
	cumAmount = amount
	tme = time
	cb = callback
	animate = DoAnimate
	RegisterForSingleUpdate(0.1) ; OnUpdate hands it over
EndFunction

Event StartInflation()
	if running || !reserved || jobId > 0
		UnregisterForModEvent(inflater.START_INFLATION)
		return
	endif
	AdoptLegacy()
EndEvent

Event StartAbsorption()
	if running || !reserved || jobId > 0
		UnregisterForModEvent(inflater.START_ABSORPTION)
		return
	endif
	AdoptLegacy()
EndEvent

; An older stack asks whether it may start the slot's job: never, OnUpdate hands it over
bool Function Starting()
	return false
EndFunction

Function StartJob()
	if running
		return
	endif
	if jobId > 0
		TryStart()
	elseif reserved
		AdoptLegacy()
	endif
EndFunction

bool Function TakeActor(Actor t)
	return false
EndFunction

; The job an older version left in this slot goes into the DLL's queue as it is, already
; started, and the slot is an idle executor again
Function AdoptLegacy()
	running = true ; first, with no call before it: nothing else gets into the slot meanwhile
	UnregisterForUpdate()
	UnregisterForModEvent(inflater.START_INFLATION)
	UnregisterForModEvent(inflater.START_ABSORPTION)
	Actor t = GetActorReference()
	int kind = 1
	if absorbing
		kind = 2
	elseif inf
		kind = 0
	endif
	; the flags may already be settled for her sex (a vaginal share turned anal);
	; the executor that takes the job settles them again, which then changes nothing
	int mask = 0
	if isVaginal
		mask += inflater.VAGINAL
	endif
	if isAnal
		mask += inflater.ANAL
	endif
	if isOral
		mask += inflater.ORAL
	endif
	String callback = cb
	float amount = cumAmount
	float time = tme
	int anim = animate
	bool wait = canWait || kind == 0 || callback != ""
	int hole = fillHole
	float target = fillTarget
	bool drop = cancelled || !t || mask == 0

	clear()
	inflater.ReleaseActor(slot)
	ClearJob()
	int index = inflater.threads.Find(self)
	if index >= 0
		slot = index
	endif

	if !inflater.EngineReady()
		inflater.warn("A job from before 1.1.0 was dropped: FillHerUp.dll is not loaded.")
		return
	endif
	if drop
		if t && callback != ""
			inflater.SendDroppedCallback(t, callback, kind == 0)
		endif
	else
		inflater.log("A job from before 1.1.0 goes into the queue.")
		FHUNative.Enqueue(t, kind, mask, amount, time, callback, anim, wait, hole, target, true)
	endif
	inflater.Dispatch()
	if index >= 0
		RegisterForSingleUpdate(0.1) ; the DLL may have given this executor a job meanwhile
	endif
EndFunction

Function log(String msg, int lvl = 0)
	msg = GetActorReference().GetLeveledActorBase().GetName() + ": " + msg
	If lvl == 1
		inflater.warn(msg)
	ElseIf lvl == 2
		inflater.error(msg)
	Else
		inflater.log(msg)
	EndIf
EndFunction
