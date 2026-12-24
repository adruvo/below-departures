class_name Orders
extends RefCounted
## Everything a player can tell an airport to do, and the only place where orders are put together.
## Each one gives back why it was refused, `&""` when it was done; its twin `can_...` only asks.

var _airport: Airport


func _init(airport: Airport) -> void:
	_airport = airport


func open_day() -> StringName:
	return _give({"do": "open_day"})


## Sends a flight to another gate, both by their places in the airport file.
func move_flight(flight: int, gate: int) -> StringName:
	return _give(_move(flight, gate))


func can_move_flight(flight: int, gate: int) -> StringName:
	return _ask(_move(flight, gate))


func buy_land(parcel: int) -> StringName:
	return _give({"do": "buy_parcel", "parcel": parcel})


func can_buy_land(parcel: int) -> StringName:
	return _ask({"do": "buy_parcel", "parcel": parcel})


func undo() -> StringName:
	return _give({"do": "undo"})


func redo() -> StringName:
	return _give({"do": "redo"})


## The text for a refusal.
static func words(refusal: StringName) -> String:
	return "ERROR_" + String(refusal).to_upper()


static func _move(flight: int, gate: int) -> Dictionary:
	return {"do": "move_flight", "flight": flight, "stand": gate}


func _give(command: Dictionary) -> StringName:
	return StringName(_airport.order(command))


func _ask(command: Dictionary) -> StringName:
	return StringName(_airport.sim.check(command))
