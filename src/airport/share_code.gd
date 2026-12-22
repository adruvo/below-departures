class_name ShareCode
extends RefCounted
## Codes players send each other. The rules check every number in them, see native/sim/src/share.rs;
## this says what a code is for.

## How every code starts.
const MARK: String = "BELOW"
## Letters. The biggest airport stays far below.
const LONGEST: int = 200000


## What a code holds, or {problem} when it is none, or not of the `wanted` kind.
static func read(code: String, wanted: String) -> Dictionary:
	if code.length() > LONGEST:
		return {"problem": "no_code"}
	var content: Dictionary = SimWorld.read_code(code)
	if content.has("problem"):
		return content
	if content["is"] != wanted:
		return {"problem": "other_kind"}
	if not GameConfig.AIRPORTS.has(str(content["airport"])):
		return {"problem": "impossible"}
	return content


static func of_airport(airport: Airport) -> String:
	return airport.sim.share_code()


static func of_blueprint(airport_id: String, parts: Array) -> String:
	return SimWorld.blueprint_code(airport_id, parts)
