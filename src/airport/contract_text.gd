class_name ContractText
extends RefCounted
## Translation keys of contracts.

## Bags that come so many seconds before their gate opens need a place to wait.
const LONG_WAIT: float = 20.0
## Kinds of bags that some part cannot take, each with a line of its own on the card.
const DEMANDING: PackedStringArray = ["instrument", "pram", "skis", "pet_crate", "pouch", "wet_box"]


## What the bags of a contract cannot stand, and the land its hall is on when that is not bought
## yet. Known before anybody signs.
static func needs(airport: Airport, flights: Array) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	for flight: Dictionary in flights:
		var hall: int = Fields.whole(flight, "source")
		var parcel: int = Land.for_sale(airport, airport.source_cell(hall))
		if parcel >= 0:
			var land: Dictionary = Fields.list(airport.map, "parcels")[parcel]
			var words: Dictionary = {
				"hall": Halls.title(airport, hall),
				"cost": Amounts.money(Fields.whole(land, "cost"))
			}
			_add(lines, TranslationServer.translate("NEED_LAND").format(words))
		if _comes_early(flight):
			_add(lines, _early_line(airport, flight))
		for kind: String in Fields.group(flight, "mix"):
			if DEMANDING.has(kind):
				_add(lines, TranslationServer.translate("NEED_" + kind.to_upper()))
	return lines


static func _comes_early(flight: Dictionary) -> bool:
	return Fields.number(flight, "open") - Fields.list(flight, "checkin")[0] >= LONG_WAIT


## Whether a day with such bags went well here.
static func _knows_early_bags(airport: Airport) -> bool:
	for signed: Dictionary in Fields.list(airport.sim.books(), "signed"):
		if not Fields.flag(signed, "stamped"):
			continue
		var contract: Dictionary = airport.contract(str(signed["contract"]))
		for code: String in Fields.list(contract, "flights"):
			if _comes_early(airport.flight_defs[airport.flight_index(code)]):
				return true
	return false


static func _early_line(airport: Airport, flight: Dictionary) -> String:
	var first: float = Fields.list(flight, "checkin")[0]
	var times: Dictionary = {
		"first": airport.clock_text(first),
		"gate": airport.clock_text(Fields.number(flight, "open"))
	}
	# Whoever has managed it once needs no advice, only the times.
	if _knows_early_bags(airport):
		return TranslationServer.translate("NEED_EARLY_KNOWN").format(times)
	var is_for_sale: bool = Fields.list(airport.map, "unlocks").any(
		func(group: Dictionary) -> bool: return Fields.list(group, "parts").has("store")
	)
	var line: String = "NEED_EARLY"
	return (
		TranslationServer
		. translate(line if is_for_sale else CauseText.for_sale(airport, line))
		. format(times)
	)


static func _add(lines: PackedStringArray, line: String) -> void:
	if not lines.has(line):
		lines.append(line)


static func title(id: String) -> String:
	return "CONTRACT_" + id.to_upper()


static func story(id: String) -> String:
	return "CONTRACT_%s_TEXT" % id.to_upper()


## The flights of a contract, with the hours of tonight.
static func flights_of(airport: Airport, contract: Dictionary) -> Array[Dictionary]:
	var codes: Array = Fields.list(contract, "flights")
	return airport.flight_defs.filter(
		func(flight: Dictionary) -> bool: return codes.has(flight["code"])
	)
