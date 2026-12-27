Scriptname PourFX Hidden
{Liquid poured from any point: a stream that thins, breaks into drops, splashes and
leaves a puddle. Nothing of it is saved; every pour ends when a game is loaded.

Handles: every Pour function returns one, above 0, or 0 when nothing was started (no
source, no flow, an unknown liquid, or PourFX is off).
Units: flow is millilitres per second (a trickle 5, a jug 100 to 200, a bucket 500 and
up), volume millilitres, speed metres per second, offsets game units.}

; Goes up when functions are added.
Int Function GetAPIVersion() global native

; Pours from a node of akSource ("" is its root) for afSeconds, or until stopped when 0.
; The liquid leaves forwards and down, as seen from the source.
Int Function Pour(ObjectReference akSource, String asNode = "", String asLiquid = "water", Float afFlow = 120.0, Float afSeconds = 5.0) global native

; Pours until Stop is called with the handle it returns, or StopFrom with the source.
Int Function Start(ObjectReference akSource, String asNode = "", String asLiquid = "water", Float afFlow = 120.0) global
	Return Pour(akSource, asNode, asLiquid, afFlow, 0.0)
EndFunction

; Empties a vessel of afVolume: it starts at afFlow, weakens as it drains and ends
; dripping. It takes about 2 x afVolume / afFlow seconds.
Int Function PourVolume(ObjectReference akSource, String asNode = "", String asLiquid = "water", Float afVolume = 500.0, Float afFlow = 200.0) global native

; Everything there is to set. afVolume above 0 drains like PourVolume (afSeconds may cut
; it short). afSpeed 0 picks a speed that suits the flow.
; aiSpace, whose axes the direction and the offset are in:
;   0  the source's: x right, y forward, z up
;   1  the node's own
;   2  the world's; the offset is then the world position itself, and akSource only has
;      to be something in the same cell
Int Function PourEx(ObjectReference akSource, String asNode, String asLiquid, Float afFlow, Float afSeconds, Float afVolume, Float afSpeed, Int aiSpace, Float afDirX, Float afDirY, Float afDirZ, Float afOffsetX, Float afOffsetY, Float afOffsetZ) global native

; Closes the mouth; what is in the air falls, puddles dry in their own time.
Function Stop(Int aiHandle) global native
Function StopFrom(ObjectReference akSource) global native
; abClear also removes the liquid in the air and every puddle at once.
Function StopAll(Bool abClear = false) global native

; Changes the flow of a running pour; 0 stops it.
Function SetFlow(Int aiHandle, Float afFlow) global native

; Off, what lands from now on leaves no puddle; one that is there dries in its own time. On
; is how every pour starts, unless the settings allow no puddles at all. Since API version 2.
Function SetPuddles(Int aiHandle, Bool abOn) global native

; True from the call that started it until its mouth has closed.
Bool Function IsPouring(Int aiHandle) global native
; Millilitres poured so far; 0 once it has ended.
Float Function GetPoured(Int aiHandle) global native

; What is pouring, in one line; also written to PourFX.log.
String Function GetStatus() global native
; The names of the liquids, separated by commas.
String Function GetLiquids() global native
Function ReloadConfig() global native

; Pours straight down from a place in the world. akNear is anything in the same cell.
Int Function PourAt(ObjectReference akNear, Float afX, Float afY, Float afZ, String asLiquid = "water", Float afFlow = 120.0, Float afSeconds = 5.0) global
	Return PourEx(akNear, "", asLiquid, afFlow, afSeconds, 0.0, 0.0, 2, 0.0, 0.0, -1.0, afX, afY, afZ)
EndFunction
