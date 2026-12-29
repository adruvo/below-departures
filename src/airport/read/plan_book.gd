class_name PlanBook
extends RefCounted
## Plans of machines that players keep and send each other, as codes.

var _airport: Airport


func _init(airport: Airport) -> void:
	_airport = airport


func code_of(parts: Array) -> String:
	return ShareCode.of_blueprint(_airport, parts)


## The parts of a code as it was drawn, for its picture.
static func parts_of(code: String) -> Array:
	return ShareCode.read(code, "blueprint").get("parts", [])


## The parts of a code as they can be built here. Rules about flights and gates of another airport
## mean nothing here and stay behind.
func for_here(code: String) -> Array:
	return _airport.sim.parts_for_here(code)


## The scanner of the player with its second look and the way back, as one piece to lay again.
func screening() -> Array:
	return _airport.sim.screening()


static func cost_of(parts: Array) -> int:
	var cost: int = 0
	for part: Dictionary in parts:
		cost += PartCatalog.cost(str(part["kind"]))
	return cost
