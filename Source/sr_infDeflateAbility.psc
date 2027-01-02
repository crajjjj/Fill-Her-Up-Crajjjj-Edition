Scriptname sr_infDeflateAbility extends ReferenceAlias

import StorageUtil

sr_inflateConfig Property config auto
sr_inflateQuest Property inflater auto
Quest Property sr_inflateExternalEventManager Auto
bool keydown = false
bool spermout = false

Globalvariable Property sr_OnEventNoDeflation Auto
Globalvariable Property sr_ExpelFaliure Auto
Globalvariable Property sr_OnEventAbsorbSperm Auto
Globalvariable Property sr_Cumvariationingredients Auto

Ingredient Property FHUVomitCum Auto
Ingredient Property FHUHumanCum Auto
Ingredient Property FHUBeastCum Auto
Ingredient Property FHURottenCum Auto
Ingredient Property FHUSpiderEgg Auto
Ingredient Property FHUChaurusEggs Auto
Ingredient Property FHUAshHopperEggs Auto
Ingredient Property FHULarvae Auto
Ingredient Property FHUSlug Auto
Ingredient Property FHUTentacle Auto
Ingredient Property VoidSalts Auto
Ingredient Property FireSalts Auto
Ingredient Property FrostSalts Auto
Ingredient Property SprigganSap Auto
Ingredient Property DLC2AshHopperJelly Auto

soulgem property SoulGemBlack auto
formlist property sr_InjectorFormlist auto
MagicEffect Property sr_ExpelCumMGEF Auto

; The key Maintenance registered. The key events compare with this and do not read the
; config: a key pressed while the config started up waited on it, holding this script, which
; the start-up needed next (GitHub 16)
int expelKey = -1

Function Maintenance()
	UnregisterForAllKeys()
	spermout = false
	expelKey = config.defKey
	If expelKey >= 0
		RegisterForKey(expelKey)
	EndIf
EndFunction

Event OnPlayerLoadGame()
	lastDeflationTime = 0.0
EndEvent

float lastDeflationTime = 0.0
float deflationCooldownSecs = 5.0

Event OnKeyDown(int kc)
	if kc == expelKey
		float now = Utility.GetCurrentRealTime()
		if now - lastDeflationTime >= deflationCooldownSecs
			lastDeflationTime = now
			SpermOutStart()
		else
			log("Deflation attempt blocked. Cooldown active.")
		endif
	endif
EndEvent

Function SpermOutStart()
	keydown = true
	Actor p = GetActorReference()
		If (!p)
			return
		EndIf
	If p.IsInFaction(inflater.inflaterAnimatingFaction)
		log("Already animating!")
		inflater.notify("$FHU_DEF_FAIL")
		keydown = false
		return
	EndIf
	Utility.Wait(0.1)
	If keydown && !spermout
		spermout = true;To prevent trigger from continual press
		If p.GetActorValuePercentage("Stamina") >= 0.3
			SendModEvent("dhlp-Suspend") ; do not forgot about `dhlp-Resume` before exit this `If` and function
			int type = inflater.GetMostRecentInflationType(p);Important
			int err = 0
			;log("Type: " + type)
			If type > 0 && type < 3
				int plugged = inflater.isPlugged(p)
				;log("Plugged: " + plugged)
				If plugged < 3
					If type == plugged ; one plug and it's blocking
					If type == 1 ; determine which message to show
						err = 1;vaginal
					Else
						err = 2;anal
					EndIf
					EndIf
					
					If err == 1 && inflater.GetAnalCum(p) > 0	&& plugged != 2; switch pools if possible and clear the error
						type = 2
						err = 0
						log("Vaginal plug, switching to anal deflation")
					ElseIf err == 2 && inflater.GetVaginalCum(p) > 0 && plugged != 1
						type = 1
						err = 0
						log("Anal plug, switching to vaginal deflation")
					EndIf						
				Else
				err = 3 ; both plugs WIP
				EndIf
			elseif type == 3
				int gagged = inflater.isGagged(p)
				if gagged == 0;Not Gagged
					err = 0
				elseif gagged == 1;Gagged but permitoral
					;No mouthcontrol
					err = 0
				else;Gagged
					;WIP: When it crosses the capacity limit, you vomit. If not, you feel like vomiting but vomit nothing.
					err = 7
					type = inflater.GetMoreInflationType(p, type)
					
					if type > 0
						err = 0
						int plugged = inflater.isPlugged(p)
						If plugged < 3
							If type == plugged ; one plug and it's blocking
								If type == 1 ; determine which message to show
									err = 1;vaginal
								Else
									err = 2;anal
								EndIf
							EndIf
							
							If err == 1 && inflater.GetAnalCum(p) > 0 && plugged != 2; switch pools if possible and clear the error
								type = 2
								err = 0
								log("Vaginal plug, switching to anal deflation")
							ElseIf err == 2 && inflater.GetVaginalCum(p) > 0 && plugged != 1
								type = 1
								err = 0
								log("Anal plug, switching to vaginal deflation")
							EndIf
						endif
					endif
				endif
			
			else
				err = 10; no cum
			EndIf
			
			If err != 10 ; If has cum
				p.DamageActorValue("Stamina", ((p.GetActorValue("Stamina") / p.GetActorValuePercentage("Stamina")) * 0.4))				
				If p.HasSpell(inflater.sr_inflateBurstSpell) && !inflater.EndBurst(p)
					err = 5
					log("Bursting, can't deflate")
				EndIf
			EndIf
				
			If err == 0 && (Utility.RandomInt(0, 99) < sr_ExpelFaliure.getvalue() as int)
				If type > 0 && type < 3
					err = 4
				elseif type == 3
					err = 6
				endif
			;	log("RandomErrorNotEnoughRandom")
			EndIf
		
			If err == 0
			;	log("Pushing: " + type)
				doPush(type)
			else
				If err == 1
					inflater.notify("$FHU_DEF_BLOCK_V"); animation wip
					DeflateFailMotion(p, 1, true, 0)
				ElseIf err == 2
					inflater.notify("$FHU_DEF_BLOCK_A"); animation wip
					DeflateFailMotion(p, 1, true, 0)
				ElseIf err == 3
					inflater.notify("$FHU_DEF_BLOCK"); animation wip
					DeflateFailMotion(p, 1, true, 0)
				ElseIf err == 4
					inflater.notify("$FHU_DEF_FAIL")
					DeflateFailMotion(p, type, true, inflater.GetSpermLastActor(p, type));Vaginal or Anal
				ElseIf err == 5
					inflater.notify("$FHU_DEF_BURST_FAIL")
					DeflateFailMotion(p, 1, true, inflater.GetSpermLastActor(p, type))
				ElseIf err == 6
					inflater.notify("$FHU_DEF_ORAL_FAIL");Anal to Oral WIP
					DeflateFailMotion(p, 3, true, inflater.GetSpermLastActor(p, type))
				ElseIf err == 7
					inflater.notify("$FHU_EXPELFAILGAGGED_MESSAGES");Oral Gag WIP
					DeflateFailMotion(p, 3, true, 0)
				ElseIf err == 8;Stamina Out
					inflater.notify("$FHU_DEF_FIZZLE")
					DeflateFailMotion(p, 4, false, 0)
				ElseIf err == 9;expel fail vaginal wip - scanner
					inflater.notify("$FHU_DEF_REFUSE")
					DeflateFailMotion(p, 5, false, 0)
				ElseIf err == 10 ; no cum
					; maybe not need
					inflater.notify("$FHU_DEF_NOCUM")
					DeflateFailMotion(p, 4, false)
				Else ; other
					;
				EndIf
			EndIf
			SendModEvent("dhlp-Resume")
		Else
			inflater.notify("$FHU_DEF_FIZZLE")
			DeflateFailMotion(p, 4, false)
		EndIf
		spermout = false
	endIf
EndFunction

Function DeflateFailMotion(actor akactor, int CumType, bool btongue = true, int spermtype = 0)
	If  (akactor.IsInFaction(inflater.inflaterAnimatingFaction))
		return
	EndIf
	akactor.AddToFaction(inflater.inflaterAnimatingFaction)
	akactor.SetFactionRank(inflater.inflaterAnimatingFaction, 1)

	inflater.DeflateFailMotion(akactor, CumType, btongue, spermtype)

	akactor.RemoveFromFaction(inflater.inflaterAnimatingFaction)
EndFunction

Event OnKeyUp(int kc, float time)
	if kc == expelKey
		SpermOutStop()
	endIf
EndEvent

Function SpermOutStop()
	keydown = false
	Actor p= GetActorReference()
	If (p)
		MfgConsoleFuncExt.ResetMfg(p)
	EndIf
EndFunction

bool updateFHU = false
int updateCumType
Event OnUpdate()
	if inflater.UpdateFHUmoan(GetReference(), updateCumType)
		RegisterForSingleUpdate(10.0)
	Else
		updateCumType = 0
		updateFHU = false
	EndIf
EndEvent

Function RegisterFHUUpdate(int CumType)
	updateCumType = CumType
	updateFHU = true
	RegisterForSingleUpdate(10.0)
EndFunction

; The expel key: cum leaves one hole for as long as the key is held and stamina lasts.
; The pools are in FillHerUp.dll: this reads where they start, draws the belly going
; down, and at the end takes what left out of the pool as it is by then.
Function doPush(int type)
	log("doPush")
	Actor p = GetActorReference()
	If !inflater.EngineReady()
		log("FillHerUp.dll is not loaded: nothing can be expelled")
		return
	EndIf
	If p.IsInFaction(inflater.inflaterAnimatingFaction)
		return
	endif
	p.AddToFaction(inflater.inflaterAnimatingFaction)
	p.SetFactionRank(inflater.inflaterAnimatingFaction, 1)
	inflater.TakeOver(p, true) ; what an older version left in her, before anything changes it
	;Done during leakage call.This is slow
		;Game.DisablePlayerControls()
		;Game.ForceThirdPerson()
	;int spermtype = inflater.GetSpermLastActor(p)
	inflater.StartLeakage(p, type, 1)
	RegisterFHUUpdate(type)
	float baseStamina = p.GetBaseActorValue("Stamina")
	float dps = baseStamina * 0.01
	;float dps = ((p.GetActorValue("Stamina") / p.GetActorValuePercentage("Stamina")) * 0.01)
	float currentInf
	float cum
	float rest ; the part of the belly this push leaves alone

	float vagCum = inflater.GetVaginalCum(p)
	float analCum = inflater.GetAnalCum(p)
	float oralCum = inflater.GetOralCum(p)

	if type == 1
		currentInf = inflater.GetInflation(p)
		cum = vagCum
		rest = oralCum
		log("doPush Vaginal = "+vagCum)
	elseif type == 2
		currentInf = inflater.GetInflation(p)
		cum = analCum
		rest = oralCum
		log("doPush Anal = "+analCum)
	elseif type == 3
		currentInf = inflater.GetOralCum(p)
		cum = oralCum
		rest = vagCum + analCum
		log("doPush Oral = "+oralCum)
	endif

	float originalCum = cum
	float poured = cum ; how far the leak that is drawn has come
	float elapsed = inflater.BELLY_SECONDS ; the first pass sends the belly at once
	; what one pass of the loop below lets out: it takes 0.3 s, and the setting
	; deflation.push_ml_per_second says how fast (5 ml a second at 30 ml a step are the
	; 0.05 this always was)
	float rate = inflater.config.pushRate
	If rate <= 0.0
		rate = 0.1667 ; a save from before there was such a setting, not read yet
	EndIf
	float delta = rate * 0.3 / inflater.config.animMult
	float perThirty = inflater.BellyMl() / 30.0 ; steps as they are when one is 30 ml
	float nothing = 0.02 / perThirty ; 0.6 ml, whatever a step is
	;Cumout(actor p, currentInf);While Script
	While (keydown || p.HasMagicEffect(sr_ExpelCumMGEF)) && p.GetActorValuePercentage("Stamina") > 0.02 && cum > nothing
		currentInf -= delta
		cum -= delta

		; one value per interval: SLIF NG smooths what lies between
		if elapsed >= inflater.BELLY_SECONDS
			inflater.SlifBelly(p, currentInf + rest, inflater.BELLY_SECONDS)
			inflater.CheckLeak(p, type)
			inflater.PourLeak(p, type, poured - cum)
			if poured > cum ; nothing has run out yet in the first pass
				inflater.PourOut(p, type, (poured - cum) / elapsed)
			endif
			inflater.KeepLeakSound(p, type)
			; the pool loses it after the loop: until then the meters of other mods see it go
			inflater.Leaving(p, type, originalCum - cum)
			poured = cum
			elapsed = 0.0
		endif

		p.DamageActorValue("Stamina", dps)
		Utility.Wait(0.3)
		elapsed += 0.3
	EndWhile

	If cum <= nothing
		cum = 0.0
	EndIf
	
	float diff = originalCum - cum
	log("Final cum: "+cum+", cum diff from original: " + diff)

	; What left comes out of the pool as it is now: swallowed cum that digested into the
	; anal pool while the key was held stays in it. An emptied pool ends what it carried.
	float[] d = FHUNative.Drain(p, type, diff)
	inflater.Mirror(p)
	If d && d.length >= 4
		vagCum = d[1]
		analCum = d[2]
		oralCum = d[3]
		If d[0] > 0.0
			If type == 1
				inflater.EndImpregnation(p, 1)
				sr_InjectorFormlist.revert()
			ElseIf type == 2
				FormListClear(p, "sr.inflater.analinjector")
			EndIf
		EndIf
	EndIf

	If type == 1
		cum = vagCum
	ElseIf type == 2
		cum = analCum
	Else
		cum = oralCum
	EndIf

	log("Cum amounts after doPush, v: "+ vagCum +", a: "+ analCum +", t: "+ (analCum+vagCum) + ", o: " + oralCum)

	inflater.ApplyBellyMorphs(p)
	
	Utility.Wait(0.1)
	inflater.StopLeakage(p, type)
	inflater.UpdateFaction(p)
	inflater.UpdateOralFaction(p)
	if type == 1
		inflater.SendPlayerCumUpdate(cum, false)
	elseif type == 2
		inflater.SendPlayerCumUpdate(cum, true)
	endif
	p.RemoveFromFaction(inflater.inflaterAnimatingFaction)
	inflater.EncumberActor(p) ; Has a 2s wait in it, do it after returning controls to keep it responsive
	int cumcompare = 0
	If diff > 0
		cumcompare = (diff * perThirty) as Int ; one for every 30 ml
	EndIf
	
	if sr_Cumvariationingredients.getvalue() == 1 && cumcompare > 0
		int spermtype = GetIntValue(p, inflater.ANIMATING_SPERMTYPE, -1)
		if type < 3
			if spermtype < 0;none
				; skip
			elseif spermtype == 0;human
				p.additem(FHUHumanCum, cumcompare)
			elseif spermtype == 1;beast
				p.additem(FHUBeastCum, cumcompare)
			elseif spermtype == 2;Draugr
				p.additem(FHURottenCum, cumcompare)
			elseif spermtype == 3;spider
				p.additem(FHUSpiderEgg, cumcompare)
			elseif spermtype == 4;chaurus
				if originalCum * perThirty > 3.0
					p.additem(FHULarvae, 1)
				endif
				p.additem(FHUChaurusEggs, cumcompare)
			elseif spermtype == 5;spriggan
				p.additem(SprigganSap, cumcompare)
				if originalCum * perThirty > 3.0
					p.additem(FHUSlug, 1)
				endif
			elseif spermtype == 6;Stone
				p.additem(VoidSalts, cumcompare)
				if originalCum * perThirty > 3.0
					p.additem(SoulGemBlack, 1)
				endif
			elseif spermtype == 7;Ashhopper
				p.additem(DLC2AshHopperJelly, cumcompare)
				if originalCum * perThirty > 3.0
					p.additem(FHUAshHopperEggs, 2)
				endif
			elseif spermtype == 8;Flame
				p.additem(FireSalts, cumcompare)
				if originalCum * perThirty > 3.0
					p.additem(SoulGemBlack, 1)
				endif
			elseif spermtype == 9;Frost
				p.additem(FrostSalts, cumcompare)
				if originalCum * perThirty > 3.0
					p.additem(SoulGemBlack, 1)
				endif
			else
				p.additem(FHUHumanCum, cumcompare)
			endif
		elseif type == 3
			If spermtype >= 0
				p.additem(FHUVomitCum, cumcompare)
			EndIf
		endif
	endif

	if analCum <= 0.0
		inflater.RemoveAnalFaction(p)
		if vagCum <= 0.0
			inflater.RemoveFaction(p)
			if OralCum <= 0.0
				StorageUtil.FormListRemove(inflater, inflater.INFLATED_ACTORS, p, true)
				inflater.SweepUnlessBare(p) ; last visit for this actor - sweep any orphaned overlay before they leave the list
				inflater.UnencumberActor(p)
				inflater.sr_plugged.setValueInt(0)
			endif
		endif
	endif
	
EndFunction

Function log(String msg)
	inflater.log("[DefAbility]: " + msg)
EndFunction
