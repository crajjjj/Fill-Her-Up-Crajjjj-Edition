Scriptname PourFXTest Hidden
{Console harness for PourFX, exposed through ConsoleUtil Extended by
SKSE\CustomConsole\PourFX.yaml: "pour start", "pour jug" and so on. Commands act on the
console-selected reference, or on the player when none is selected.
Returned strings print to the console; they must never contain a percent sign.}

ObjectReference Function Target() global
	ObjectReference target = Game.GetCurrentConsoleRef()
	If !target
		target = Game.GetPlayer()
	EndIf
	Return target
EndFunction

String Function Report(Int aiHandle, String asLiquid) global
	If PourFX.GetAPIVersion() < 1
		Return "PourFX.dll is not loaded."
	EndIf
	If aiHandle < 1
		Return "Nothing started. Liquids: " + PourFX.GetLiquids()
	EndIf
	Return "Pour " + aiHandle + ": " + asLiquid + ". Close the console to see it."
EndFunction

; Params in YAML order: liquid, flow, seconds, node
String Function Start(String liquid, Float flow, Float seconds, String node) global
	Return Report(PourFX.Pour(Target(), node, liquid, flow, seconds), liquid)
EndFunction

; Params in YAML order: liquid, volume, flow, node
String Function Jug(String liquid, Float volume, Float flow, String node) global
	Return Report(PourFX.PourVolume(Target(), node, liquid, volume, flow), liquid)
EndFunction

; Params in YAML order: liquid, flow, seconds, height, forward
String Function Above(String liquid, Float flow, Float seconds, Float height, Float forward) global
	ObjectReference source = Target()
	Float angle = source.GetAngleZ()
	Float x = source.GetPositionX() + forward * Math.Sin(angle)
	Float y = source.GetPositionY() + forward * Math.Cos(angle)
	Return Report(PourFX.PourAt(source, x, y, source.GetPositionZ() + height, liquid, flow, seconds), liquid)
EndFunction

; Params in YAML order: liquid, flow, seconds, node, space, x, y, z, speed
String Function Aim(String liquid, Float flow, Float seconds, String node, Int space, Float x, Float y, Float z, Float speed) global
	Return Report(PourFX.PourEx(Target(), node, liquid, flow, seconds, 0.0, speed, space, x, y, z, 0.0, 0.0, 0.0), liquid)
EndFunction

; Params in YAML order: handle, flow
String Function Flow(Int handle, Float flow) global
	If !PourFX.IsPouring(handle)
		Return "Pour " + handle + " is not running."
	EndIf
	PourFX.SetFlow(handle, flow)
	Return "Pour " + handle + " set to " + flow + " ml/s."
EndFunction

String Function Stop() global
	PourFX.StopAll(false)
	Return "Every pour closes."
EndFunction

String Function Clear() global
	PourFX.StopAll(true)
	Return "Every pour and puddle is removed."
EndFunction

String Function Status() global
	If PourFX.GetAPIVersion() < 1
		Return "PourFX.dll is not loaded."
	EndIf
	Return PourFX.GetStatus()
EndFunction

String Function Reload() global
	PourFX.ReloadConfig()
	Return "Settings read again. Liquids: " + PourFX.GetLiquids()
EndFunction
