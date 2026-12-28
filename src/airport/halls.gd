class_name Halls
extends RefCounted
## Names of the openings where bags come down, and how many bags a flight has in all of them.


## "Hall 1" or "Hatch 1", each counted for itself.
static func title(airport: Airport, source: int) -> String:
	var kind: String = "HATCH_NUMBER" if airport.is_hatch(source) else "HALL_NUMBER"
	return TranslationServer.translate(kind).format({"number": _number(airport, source)})


## "1" or "H1", for a narrow column.
static func short(airport: Airport, source: int) -> String:
	return ("H%d" if airport.is_hatch(source) else "%d") % _number(airport, source)


## True for an opening that waits for a wing of the terminal: its desks come with the wing.
static func is_wing(airport: Airport, source: int) -> bool:
	return Fields.list(airport.map, "works").any(
		func(work: Dictionary) -> bool:
			var gives: Dictionary = Fields.group(work, "gives")
			return gives["what"] == "wing" and Fields.whole(gives, "source") == source
	)


## Everywhere the bags of a flight come down: "Hall 3 + Hatch 2", or "3+H2" in short. `hall` is the
## one a signpost sends it to, if there is one.
static func of_flight(
	airport: Airport, flight: int, is_short: bool = false, hall: int = -1
) -> String:
	var definition: Dictionary = airport.flight_defs[flight]
	var source: int = hall if hall >= 0 else Fields.whole(definition, "source")
	var name_of: Callable = short if is_short else title
	var names: PackedStringArray = [name_of.call(airport, source)]
	for transfer: Dictionary in _transfers(definition):
		var hatch: String = name_of.call(airport, Fields.whole(transfer, "source"))
		if not names.has(hatch):
			names.append(hatch)
	return ("+" if is_short else " + ").join(names)


## Bags of a usual day, with those of passengers who change planes.
static func bags_of(airport: Airport, flight: int) -> int:
	return bags_in(airport.flight_defs[flight])


static func bags_in(definition: Dictionary) -> int:
	var bags: int = Fields.whole(definition, "bags")
	for transfer: Dictionary in _transfers(definition):
		bags += Fields.whole(transfer, "bags")
	return bags


static func _transfers(definition: Dictionary) -> Array:
	return Fields.list(definition, "transfers") if definition.has("transfers") else []


static func _number(airport: Airport, source: int) -> int:
	var number: int = 1
	for other: int in source:
		if airport.is_hatch(other) == airport.is_hatch(source):
			number += 1
	return number
