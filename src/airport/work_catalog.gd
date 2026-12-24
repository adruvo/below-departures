class_name WorkCatalog
extends RefCounted
## Building works as a player sees them: names and pictures. What they do is in the simulation.

## Rails and machines before anybody paints them.
const BARE: Color = Color("dedad0")
const PICTURES: String = "res://assets/textures/works"


static func title(id: String) -> String:
	return "WORK_" + id.to_upper()


static func explanation(id: String) -> String:
	return "WORK_%s_TEXT" % id.to_upper()


static func picture(work: Dictionary) -> Texture2D:
	var gives: Dictionary = Fields.group(work, "gives")
	if gives.has("part"):
		return PartCatalog.thumbnail(str(gives["part"]))
	var id: String = work["id"]
	var texture: Texture2D = load(PICTURES.path_join(id + ".png"))
	return texture


## What the machine gets out of it, in words, "" for what is only nice to look at.
static func effect(work: Dictionary) -> String:
	var gives: Dictionary = Fields.group(work, "gives")
	var key: String = "EFFECT_" + str(gives["what"]).to_upper()
	if not StringTable.has(key):
		return ""
	var words: Dictionary = gives.duplicate()
	if gives.has("part"):
		words["part"] = TranslationServer.translate(PartCatalog.title(str(gives["part"])))
	return TranslationServer.translate(key).format(words)


static func is_livery(work: Dictionary) -> bool:
	return str(Fields.group(work, "gives")["what"]) == "livery"


## All works of an airport in the order of its file, none where nobody can have one.
static func of(airport: Airport) -> Array[Dictionary]:
	var works: Array[Dictionary] = []
	if airport.sim.has_order("build"):
		for work: Dictionary in Fields.list(airport.map, "works"):
			works.append(work)
	return works


## Names of the works that money alone does not buy any more once this one stands.
static func rivals(airport: Airport, work: Dictionary) -> PackedStringArray:
	var names: PackedStringArray = []
	for other: Dictionary in of(airport):
		var is_rival: bool = work.has("choice") and other.get("choice") == work["choice"]
		if is_rival and other["id"] != work["id"]:
			names.append(TranslationServer.translate(title(str(other["id"]))))
	return names


## Of a building that grows in stages only one is on offer: the last one built, or the next.
static func is_next_stage(airport: Airport, work: Dictionary) -> bool:
	if work.has("after") and not airport.sim.has_work(str(work["after"])):
		return false
	if not airport.sim.has_work(str(work["id"])):
		return true
	return of(airport).all(func(other: Dictionary) -> bool: return other.get("after") != work["id"])


static func find(airport: Airport, id: String) -> Dictionary:
	for work: Dictionary in of(airport):
		if work["id"] == id:
			return work
	return {}


## Name of the airline that waits until a work is there, "" when nobody does.
static func waiting_airline(airport: Airport, id: String) -> String:
	for contract: Dictionary in Fields.list(airport.map, "contracts"):
		if str(contract.get("needs", "")) == id:
			var airline: Dictionary = airport.airlines[contract["airline"]]
			return str(airline["name"])
	return ""
