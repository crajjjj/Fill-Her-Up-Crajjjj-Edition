Scriptname sr_inflateThread extends ReferenceAlias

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

bool running = false

; Liveness for CheckAlive(): the stepping loops and WaitAlive bump heartbeat while a
; fill or deflation runs. A thread whose Papyrus stack died (a stack dump under VM
; load, a save cleaner, a script swap mid-fill) keeps running = true, its actor and
; the animating faction forever: QueueActor skips the slot and every FHU check
; refuses the actor from then on.
int heartbeat = 0
int healBeat = -1 ; heartbeat when the pending check started, -1 = none pending
int healTicks = 0
; what a dead stack leaves behind for ReleaseDead to undo
int leakType = 0 ; the cum type StartLeakage ran for, 0 = no leak running
int leakAnim = 0 ; the ANIMATING value StartLeakage wrote
bool cbSent = false

; The thread's one timer cadence: the start timeout, the moan tick and the liveness
; check all run on it, so the check counts ticks instead of reading a clock
float Property TIMER_TICK = 10.0 autoreadonly hidden
; A running job that shows no heartbeat for this many ticks has lost its stack
int Property HEAL_TICKS = 6 autoreadonly hidden

bool updateFHU = false
int updateCumType = 0

bool reserved = false ; the slot is taken, from Reserve() to the end of ResetThread()
int slot = 0 ; this thread's index, which is also its entry in the quest's busyActors
bool working = false ; it holds the actor and the job is running; running alone may be a try
bool cancelled = false ; CancelWait: drop the job at its next try
bool absorbing = false
; A fill that finds its actor busy waits for its turn. It used to be dropped, and its
; amount was lost: the pools are only written inside Inflate(). A job with a callback
; waits too, because a script is waiting for it.
bool canWait = false
int waits = 0 ; tries so far, one per WAIT_TICK
int fillHole = 0 ; an InflateTo job: fill this hole up to fillTarget; 0 = a plain amount
float fillTarget = -1.0
int jobMask = 0

float Property WAIT_TICK = 1.0 autoreadonly hidden
; After this many tries the holder may be a dead stack: have the quest check the threads,
; which frees one HEAL_TICKS later. MAX_WAITS is the way out when something else holds her.
int Property HEAL_WAITS = 60 autoreadonly hidden
int Property MAX_WAITS = 180 autoreadonly hidden

; Takes the slot, or returns false when it is in use. The flag is tested and set with no
; call in between, so two jobs queued at the same moment can't get the same slot (the
; second one overwrote the first).
bool Function Reserve(int index)
	if reserved || running
		return false
	endif
	reserved = true
	slot = index
	cancelled = false
	if GetReference() != None ; filled before 1.0.7, when there was no flag
		reserved = false
		return false
	endif
	RegisterForSingleUpdate(TIMER_TICK) ; frees the slot if the job never gets set up
	return true
EndFunction

; Before SetUp: whether the job may wait for a busy actor, and the InflateTo target
Function SetWait(bool wait, int hole, float target)
	canWait = wait
	fillHole = hole
	fillTarget = target
EndFunction

; Adds amount to this slot's job if it is a waiting fill of the same kind, so a mod that
; sends fills faster than they play takes one slot, not all of them
bool Function Merge(Actor a, int poolMask, float amount, String callback)
	if GetActorReference() != a
		return false
	endif
	; no calls from here on, so the job can't start before the amount is in
	if running || waits == 0 || cancelled || !inf || fillHole > 0 || jobMask != poolMask || cb != callback
		return false
	endif
	cumAmount += amount
	return true
EndFunction

; Reset Actors: a job still waiting would land on the actor who was just emptied. Its next
; try drops it. a = None cancels whoever the job is for
Function CancelWait(Actor a)
	if a && GetActorReference() != a
		return
	endif
	if reserved && !working ; no call before the write, see TakeActor
		cancelled = true
	endif
EndFunction

Function SetUp(bool inflate, int poolMask, float amount, float time = 3.0, String callback = "", int DoAnimate = 0 )
	absorbing = false
	inf = inflate
	isAnal = false
	isOral = false
	
	If Math.LogicalAnd(inflater.VAGINAL, poolMask) && (inflater.sexlab.GetGender(GetActorReference())==1);Female
		isVaginal = true
	ElseIf Math.LogicalAnd(inflater.VAGINAL, poolMask)
		isAnal = true
		isVaginal = false
	Else
		isVaginal = false
	EndIf
	
	If Math.LogicalAnd(inflater.ANAL, poolMask)
		isAnal = true
	EndIf

	If Math.LogicalAnd(inflater.ORAL, poolMask)
		isOral = true
	EndIf
	
	jobMask = poolMask
	cumAmount = amount
	tme = time
	cb = callback
	animate = DoAnimate
	
	RegisterForModEvent(inflater.START_INFLATION, "StartInflation")
	; Could also do a custom modevent and receive all the parameters in that.
	; However, this should allow for a more synchronized animation
	
	RegisterForSingleUpdate(TIMER_TICK)
EndFunction

Event StartInflation()
	if !Starting()
		return
	endif
	UnregisterForModEvent(inflater.START_INFLATION)
	StartJob()
EndEvent

; Two broadcasts sent close together both reach a slot set up before the first one. The
; second start found the actor busy with this slot's own job and reset the slot under it.
bool Function Starting()
	if running || waits > 0 || !reserved
		return false
	endif
	running = true ; with no call in between, so only one start gets here
	return true
EndFunction

; Runs the job this slot was set up for, or puts it back to wait (OnUpdate tries again)
Function StartJob()
	running = true
	heartbeat += 1
	healBeat = -1
	UnregisterForUpdate()
	Actor t = GetActorReference()
	if !t
		log("Can't process, Actor Reference is None.", 1)
		ResetThread()
		return
	endIf
	If !TakeActor(t)
		if cancelled
			log("Waiting job cancelled.")
			DropJob(t)
			return
		elseif !canWait || waits >= MAX_WAITS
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
	endIf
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
		endif
		if waits > 0 && !t.IsInFaction(inflater.slAnimatingFaction)
			; the scene ended while it waited, and the scene end is what resolves the overflow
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

; Makes this thread the only one working on t. The faction alone can't do that: two
; threads started by one broadcast both saw her free, and the later write of the pools
; dropped the other's fill. The faction still covers the manual push, which has no thread.
bool Function TakeActor(Actor t)
	if !inflater.ClaimActor(t, slot)
		return false
	endif
	if t.IsInFaction(inflater.inflaterAnimatingFaction) || cancelled
		inflater.ReleaseActor(slot)
		return false
	endif
	working = true ; no call since the test above, so CancelWait comes before it or not at all
	t.AddToFaction(inflater.inflaterAnimatingFaction)
	t.SetFactionRank(inflater.inflaterAnimatingFaction, 1)
	return true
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

Function SetUpAbsorb(bool inflate, int poolMask, float amount, float time = 6.0, String callback = "", int DoAnimate = 0 )
	absorbing = true
	inf = inflate
	isAnal = false
	isOral = false
	
	If Math.LogicalAnd(inflater.VAGINAL, poolMask) && (inflater.sexlab.GetGender(GetActorReference())==1)
		isVaginal = true
	ElseIf Math.LogicalAnd(inflater.VAGINAL, poolMask)
		isAnal = true
		isVaginal = false
	Else
		isVaginal = false
	EndIf
	
	If Math.LogicalAnd(inflater.ANAL, poolMask)
		isAnal = true
	EndIf
	
	If Math.LogicalAnd(inflater.ORAL, poolMask)
		isOral = true
	EndIf
	
	cumAmount = amount
	tme = time
	cb = callback
	animate = DoAnimate
	
	RegisterForModEvent(inflater.START_ABSORPTION, "StartAbsorption")
	; Could also do a custom modevent and receive all the parameters in that.
	; However, this should allow for a more synchronized animation
	
	RegisterForSingleUpdate(TIMER_TICK)
EndFunction

Event StartAbsorption()
	if !Starting()
		return
	endif
	UnregisterForModEvent(inflater.START_ABSORPTION)
	StartJob()
EndEvent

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
	
	float currentInflation = GetFloatValue(akActor, inflater.INFLATION_AMOUNT)
	float vagCum = GetFloatValue(akActor, inflater.CUM_VAGINAL)
	float analCum = GetFloatValue(akActor, inflater.CUM_ANAL)
	float oralCum = GetFloatValue(akActor, inflater.CUM_ORAL)
	float currentOralInflation = oralCum
	;debug.notification("Oralcum = " + oralCum)
;	if isOral
;		debug.notification("IsOral")
;	else
;		debug.notification("!IsOral")
;	endif
	float maxInflation = inflater.GetPoolSize(akActor)	

	; Allow a bit extra inflation - the BURST_MULT overflow (burst) zone above the
	; normal pool max. Applied to any fill so a single hole can also be pushed past
	; 100% and burst, not only double-fill scenes.
	maxInflation *= inflater.BURST_MULT
	
	float OralcumAmount = 0
	if(isOral)
		If isAnal && isVaginal
			OralcumAmount = cumAmount/3
			cumAmount = cumAmount - OralcumAmount
		ElseIf isAnal || isVaginal
			OralcumAmount = cumAmount/2
			cumAmount = cumAmount - OralcumAmount
		Else
			OralcumAmount = cumAmount
		EndIf
		OralcumAmount = OralcumAmount * 0.75
	EndIf

	If isAnal && isVaginal
		cumAmount /= 2
	EndIf
	float AnaltoOral = 0
	float OralBursting = 0
	bool updatedTull = false

	float startVag = vagCum
	float startAn = analCum
	float startOral = oralCum

	int belted = 0	
	If isAnal
		If !inflater.isBelted(akActor, 2)
			analCum += cumAmount
			If ((analCum + vagCum) > maxInflation)
				AnaltoOral = (analCum + vagCum) - maxInflation
				analCum = maxInflation - vagCum
			EndIf
			SetFloatValue(akActor, inflater.LAST_TIME_ANAL, inflater.GameDaysPassed.GetValue())
			SetFloatValue(akActor, inflater.CUM_ANAL, analCum)
			updatedTull = true
		Else
			If !isVaginal
				log("Anal sex blocked, done.")
				return 
			EndIf
			belted += 1
		EndIf
	EndIf
	
	If isVaginal
		If !inflater.isBelted(akActor, 1)
			vagCum += cumAmount
			If (analCum + vagCum) > maxInflation
				vagCum = maxInflation - analCum
			EndIf
			SetFloatValue(akActor, inflater.LAST_TIME_VAG, inflater.GameDaysPassed.GetValue())
			SetFloatValue(akActor, inflater.CUM_VAGINAL, vagCum)
			updatedTull = true
		Else
			If !isAnal
				log("Vaginal sex blocked, done.")
				return
			EndIf
			belted += 1
		EndIf
	EndIf

	If isOral || AnaltoOral > 0
		If isOral
			oralCum += OralcumAmount
		EndIf
		oralCum += AnaltoOral
		If oralCum > inflater.GetOralPoolSize(akActor)
			OralBursting = oralCum - inflater.GetOralPoolSize(akActor)
			oralCum = inflater.GetOralPoolSize(akActor)
			; the mouth can't take the overflow - queue it for resolution at scene end
			SetFloatValue(akActor, inflater.ORAL_OVERFLOW, GetFloatValue(akActor, inflater.ORAL_OVERFLOW) + OralBursting)
		EndIf
		SetFloatValue(akActor, inflater.LAST_TIME_ORAL, inflater.GameDaysPassed.GetValue())
		SetFloatValue(akActor, inflater.CUM_ORAL, oralCum)
		updatedTull = true
	EndIf

	if updatedTull
		ScheduleTullAnimatedCreampieUnequip()
	endif

	If belted > 1
		log("Fully belted, done.")
		return
	EndIf
			
	float inflationTarget = vagCum + analCum
	If inflationTarget > maxInflation
		inflationTarget = maxInflation
	EndIf
	; Burst on the COMBINED belly (vaginal + anal + oral) exceeding the normal pool
	; max - any mix of pools that overstuffs the visible belly triggers it, not just
	; vaginal+anal. (The old check compared vag+anal against the already-clamped cap,
	; so it never fired at all.)
	bool bursting = (inflationTarget + oralCum) > inflater.config.maxInflation
	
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

	; a scene that ended during the ramp moved the oral overflow into the anal pool, and
	; the ramp then drew the belly without it
	vagCum = GetFloatValue(akActor, inflater.CUM_VAGINAL)
	analCum = GetFloatValue(akActor, inflater.CUM_ANAL)
	If vagCum + analCum > inflationTarget + 0.001 && inflationTarget < maxInflation
		inflationTarget = vagCum + analCum
		SetFloatValue(akActor, inflater.INFLATION_AMOUNT, inflationTarget) ; ApplyBellyMorphs reads it
		inflater.ApplyBellyMorphs(akActor)
	EndIf
	
	FormListAdd(inflater, inflater.INFLATED_ACTORS, akActor, false)
	SetFloatValue(akActor, inflater.INFLATION_AMOUNT, inflationTarget)
	;SetFloatValue(akActor, inflater.CUM_ORAL, oralCum)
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

Function Deflate()
	Actor akActor = GetActorReference()
	;log("Deflating")
	int Cumtype
	If !isOral
		isAnal = !isVaginal ; A bit of hack to have the same parameter on both inflate and deflate despite different usage
	EndIf
	
	float currentInflation
	
	float vagCum = GetFloatValue(akActor, inflater.CUM_VAGINAL)
	float analCum = GetFloatValue(akActor, inflater.CUM_ANAL)
	float oralCum = GetFloatValue(akActor, inflater.CUM_ORAL)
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
		currentInflation = GetFloatValue(akActor, inflater.INFLATION_AMOUNT)
		totalInf = vagCum + analCum
		Cumtype = 1
		maxInflation = inflater.config.maxInflation
		log("deflateTarget Vaginal = "+vagCum+" + "+analCum+" - "+cumAmount)
	elseif isAnal
		currentInflation = GetFloatValue(akActor, inflater.INFLATION_AMOUNT)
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
			;SetFloatValue(akActor, inflater.INFLATION_AMOUNT, deflateTarget)
		endif
		
		log("Deflated to: " + deflateTarget +" (" +currentInflation + ")")
		if isAnal
			analCum -= cumAmount
			if analCum < 0.1
				analCum = 0.0
				UnsetFloatValue(akActor, inflater.LAST_TIME_ANAL)
				UnsetFloatValue(akActor, inflater.CUM_ANAL)
				inflater.EndImpregnation(akActor, 2)
				FormListClear(akActor, "sr.inflater.analinjector")
			Else
				SetFloatValue(akActor, inflater.CUM_ANAL, analCum)
			EndIf
		Elseif isVaginal
			vagCum -= cumAmount
			if vagCum < 0.1
				vagCum = 0.0
				UnsetFloatValue(akActor, inflater.LAST_TIME_VAG)
				UnsetFloatValue(akActor, inflater.CUM_VAGINAL)
				inflater.EndImpregnation(akActor, 1)
				if akActor == inflater.player
					inflater.sr_InjectorFormlist.revert()
				else
					FormListClear(akActor, "sr.inflater.injector")
				EndIf
			Else
				SetFloatValue(akActor, inflater.CUM_VAGINAL, vagCum)
			EndIf
		else
			oralCum -= cumAmount
			if oralCum < 0.1
				oralCum = 0.0
				UnsetFloatValue(akActor, inflater.LAST_TIME_ORAL)
				UnsetFloatValue(akActor, inflater.CUM_ORAL)
			Else
				SetFloatValue(akActor, inflater.CUM_ORAL, oralCum)
			EndIf
			;SetFloatValue(akActor, inflater.CUM_ORAL, oralCum)
		EndIf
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
			UnsetFloatValue(akActor, inflater.INFLATION_AMOUNT)


			;SetFloatValue(akActor, inflater.CUM_ANAL, analCum)
			;SetFloatValue(akActor, inflater.CUM_VAGINAL, analCum)
			;SetFloatValue(akActor, inflater.CUM_VAGINAL, vagCum)
			;SetFloatValue(akActor, inflater.INFLATION_AMOUNT, 0.0)
			;log("Deflated to removal of NIO scale")
			;FormListRemove(inflater, inflater.INFLATED_ACTORS, akActor, true)
			;inflater.RemoveFaction(akActor)
			;inflater.UnencumberActor(akActor)
			;If akActor == inflater.player
			;	inflater.sr_plugged.setValueInt(0)
			;EndIf
		else
			deflateTarget = analCum + vagCum
			SetFloatValue(akActor, inflater.INFLATION_AMOUNT, deflateTarget)
			inflater.UpdateFaction(akActor)
			inflater.EncumberActor(akActor)
		endif
	elseif Cumtype == 3
		if OralCum <= 0.0
			If(inflater.config.bellyScale)
				doInflation(akActor, false, 0.0, startVag, startAn, startOral)
			endif
			;SetFloatValue(akActor, inflater.CUM_ORAL, oralCum)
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

	float vagCum = GetFloatValue(akActor, inflater.CUM_VAGINAL)
	float analCum = GetFloatValue(akActor, inflater.CUM_ANAL)
	float oralCum = GetFloatValue(akActor, inflater.CUM_ORAL)
	float deflationTick = inflater.config.BodyMorphApplyPeriod
	float tick = deflationTick
	bool BodyMorphApplied = true
	; Starting values for the callback, current values can be fetched directly
	float startVag = vagCum
	float startAn = analCum
	float startOral = oralCum
	float totalInf
	float maxInflation
	
	;if isAnal || isVaginal
	;	currentInflation = GetFloatValue(akActor, inflater.INFLATION_AMOUNT)
	;	totalInf = vagCum + analCum
	;elseif isOral
	;	currentInflation = oralCum
	;	totalInf = oralCum
	;endif

	if isVaginal
		currentInflation = GetFloatValue(akActor, inflater.INFLATION_AMOUNT)
		totalInf = vagCum + analCum
		Cumtype = 1
		maxInflation = inflater.config.maxInflation
	elseif isAnal
		currentInflation = GetFloatValue(akActor, inflater.INFLATION_AMOUNT)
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
			;SetFloatValue(akActor, inflater.INFLATION_AMOUNT, deflateTarget)
		endif

		log("Absorb to: " + deflateTarget +" (" +currentInflation + ")")
		if isAnal
			analCum -= cumAmount
			if analCum < 0.1
				analCum = 0.0
				UnsetFloatValue(akActor, inflater.LAST_TIME_ANAL)
				UnsetFloatValue(akActor, inflater.CUM_ANAL)
				inflater.EndImpregnation(akActor, 2)
				FormListClear(akActor, "sr.inflater.analinjector")
			else
				SetFloatValue(akActor, inflater.CUM_ANAL, analCum)
			EndIf
		Elseif isVaginal
			vagCum -= cumAmount
			if vagCum < 0.1
				vagCum = 0.0
				UnsetFloatValue(akActor, inflater.LAST_TIME_VAG)
				UnsetFloatValue(akActor, inflater.CUM_VAGINAL)
				inflater.EndImpregnation(akActor, 1)
				if akActor == inflater.player
					inflater.sr_InjectorFormlist.revert()
				else
					FormListClear(akActor, "sr.inflater.injector")
				EndIf
			else
				SetFloatValue(akActor, inflater.CUM_VAGINAL, vagCum)
			EndIf
		else
			oralCum -= cumAmount
			if oralCum < 0.1
				oralCum = 0.0
				UnsetFloatValue(akActor, inflater.LAST_TIME_ORAL)
				UnsetFloatValue(akActor, inflater.CUM_ORAL)
			Else
				SetFloatValue(akActor, inflater.CUM_ORAL, oralCum)
			EndIf
		EndIf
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
			UnsetFloatValue(akActor, inflater.INFLATION_AMOUNT)
		else
			deflateTarget = analCum + vagCum
			SetFloatValue(akActor, inflater.INFLATION_AMOUNT, deflateTarget)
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

Event OnUpdate()
	If !running
		if waits > 0
			StartJob()
			return
		endif
		running = true ; a start event arriving now must not run the job under the reset
		log("Thread timed out, clearing.")
		ResetThread()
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

Function ResetThread()
	UnregisterForUpdate()
	; a slot that timed out before its start event still listened for it, and
	; the next broadcast for another job started this one
	UnregisterForModEvent(inflater.START_INFLATION)
	UnregisterForModEvent(inflater.START_ABSORPTION)
	clear()
	if reserved ; not for a job from before 1.0.7, which has no entry
		inflater.ReleaseActor(slot)
	endif
	; All in one go, with no call in between: until here the slot still counts as running,
	; so neither a late start event nor the next job gets into a half-cleared one
	updateFHU = false
	updateCumType = 0
	healBeat = -1
	healTicks = 0
	leakType = 0
	leakAnim = 0
	cbSent = false
	canWait = false
	waits = 0
	fillHole = 0
	fillTarget = -1.0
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

; This thread is running a job on a (alive or not: CheckAlive tells which). A job from
; before 1.0.7 has no reserved and no working
bool Function Holds(Actor a)
	return (working || (running && !reserved)) && a && GetActorReference() == a
EndFunction

; Called by the quest on every game load, every MCM close and from Reset Actors.
; A running job proves it is alive by moving heartbeat; HEAL_TICKS ticks without
; a beat mean its stack is gone (see the heartbeat comment at the top). Ticks and
; Utility.Wait both stop in menus, so a live stack, which beats at least once a
; second, always beats long before the count runs out. A check already pending
; keeps its count, so reopening the MCM never restarts it; only its timer is set
; again, because the tick that would have done that can lose its stack too.
Function CheckAlive()
	if reserved && !running
		RegisterForSingleUpdate(TIMER_TICK) ; OnUpdate goes on waiting, or frees the slot
		return
	endif
	if !running
		return ; idle
	endif
	; no actor is no reason to skip it: she can be deleted under a dead stack, and
	; Reserve refuses a running slot
	if healBeat < 0
		healBeat = heartbeat
		healTicks = 0
	endif
	RegisterForSingleUpdate(TIMER_TICK) ; replaces a pending moan tick, which runs on TIMER_TICK too
EndFunction

; The stack is gone: undo what it held (the leak animation with its control lock,
; the animating faction), let a scene chained on the callback go on, free the slot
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
		log("Thread lost its stack, releasing.", 1)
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
			SendJobCallback(a, GetFloatValue(a, inflater.CUM_VAGINAL), GetFloatValue(a, inflater.CUM_ANAL), GetFloatValue(a, inflater.CUM_ORAL))
		endif
	endif
	ResetThread()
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
