class_name WorkCatalog
extends RefCounted
## Building works as a player sees them: names and pictures. What they do is in the simulation.

const PICTURES: String = "res://assets/textures/works"
## Works that share a picture.
const SAME_PICTURE: Dictionary[String, String] = {
	"wing_b": "wing_a",
	"wing_c": "wing_a",
	"wing_d": "wing_a",
}


static func title(id: String) -> String:
	return "WORK_" + id.to_upper()


static func explanation(id: String) -> String:
	return "WORK_%s_TEXT" % id.to_upper()


static func picture(work: Dictionary) -> Texture2D:
	var gives: Dictionary = Fields.group(work, "gives")
	if gives.has("part"):
		return PartCatalog.thumbnail(str(gives["part"]))
	var id: String = work["id"]
	var texture: Texture2D = load(PICTURES.path_join("%s.png" % SAME_PICTURE.get(id, id)))
	return texture


static func is_livery(work: Dictionary) -> bool:
	return str(Fields.group(work, "gives")["what"]) == "livery"


## All works of an airport in the order of its file, none where there are none.
static func of(airport: Airport) -> Array[Dictionary]:
	var works: Array[Dictionary] = []
	if airport.map.has("works"):
		for work: Dictionary in Fields.list(airport.map, "works"):
			works.append(work)
	return works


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
