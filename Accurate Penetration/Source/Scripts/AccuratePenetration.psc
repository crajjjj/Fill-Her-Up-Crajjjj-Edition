Scriptname AccuratePenetration Hidden

;/
Accurate Penetration (PPA) Papyrus API. Check that PPA is installed with SKSE.GetPluginVersion("AccuratePenetration") > 0
before calling these, or the calls fail with "function not found" errors.

All of these do nothing (the HasFluid functions return false, GetHoleFluid 0) while [Fluids] Enabled is off in
accurate-penetration.toml.

Mod event: RegisterForModEvent("PPA_Ejaculation", "OnPPAEjaculation") reports cum PPA's ejaculations shoot (not AddHoleFluid):
    Event OnPPAEjaculation(String asEventName, String asWhat, Float afVolume, Form akSender)
asWhat is one of (volumes as in AddHoleFluid):
    "Started"                   akSender began ejaculating afVolume in all.
    "Vagina", "Anus", "Mouth"   A pulse put afVolume into akSender's hole. Sent for every such pulse, so add them up.
    "Body"                      akSender was hit from outside any hole, if that is the first cum of the ejaculation to reach
                                them. afVolume is 0.
It is never sent for cum the shooter gets on or in itself.
/;

; Removes all cum on akActor's body at once: what was painted on it, running and hanging drips, saved fluid not yet put
; back on it, and the coat on its penis. Cum still inside akActor stays and keeps leaking out.
Function WashActor(Actor akActor) Global Native

; Whether akActor has cum on its body, including saved fluid not yet put back on it. Cum inside it doesn't count.
Bool Function HasFluid(Actor akActor) Global Native

; Starts an ejaculation from akActor's penis. It fires only while the penis is drawn: inside a PPA scene PPA aims it,
; outside one it shoots where the penis points. It is dropped if the penis isn't drawn within about a second, and ignored
; while akActor is already ejaculating. PPA already ejaculates on SexLab and OStim orgasms; don't call this for those.
Function Ejaculate(Actor akActor) Global Native

; Whether akActor has cum on the skin of asBone (a skeleton bone name, such as "NPC Head [Head]"): where that bone carries
; the most weight, or with abIncludeChildren where any bone under it does. Checked on each call, so don't poll it rapidly.
; False for cum saved and not yet put back on akActor (just after a load), or still being painted on a fresh mesh.
Bool Function HasFluidOn(Actor akActor, String asBone, Bool abIncludeChildren = True) Global Native

; Whether akActor has cum on its mesh named asMesh (case-insensitive), such as the body's or the head's.
Bool Function HasFluidOnMesh(Actor akActor, String asMesh) Global Native

; Adds afVolume of cum inside akActor's asHole ("Vagina", "Anus" or "Mouth"), in or outside a scene, to leak out as if just
; shot there. A negative afVolume takes cum out, down to empty. An ejaculation is 2 to 2.5 by default; additions of 0.004 or
; less are ignored. Any amount drains within about a minute by default. Dropped if akActor isn't
; loaded or its outfit's mesh doesn't have the opening. Takes effect a moment after the call, so GetHoleFluid may lag behind.
Function AddHoleFluid(Actor akActor, String asHole, Float afVolume) Global Native

; How much cum is inside akActor's asHole, not counting what has already come out.
Float Function GetHoleFluid(Actor akActor, String asHole) Global Native
