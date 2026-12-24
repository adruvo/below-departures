class_name ContractText
extends RefCounted
## Translation keys of contracts.

## Kinds of bags that some part cannot take, each with a line of its own on the card.
const DEMANDING: PackedStringArray = ["instrument", "pram", "skis", "pet_crate", "pouch", "wet_box"]


## What the bags of a contract cannot stand, and the land its hall is on when that is not bought
## yet. Known before anybody signs.
static func needs(airport: Airport, contract: Dictionary) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	for code: String in Fields.list(contract, "flights"):
		var flight: Dictionary = airport.flight_defs[airport.flight_index(code)]
		var hall: int = Fields.whole(flight, "source")
		var parcel: int = airport.parcel_for_sale(airport.source_cell(hall))
		if parcel >= 0:
			var land: Dictionary = Fields.list(airport.map, "parcels")[parcel]
			var words: Dictionary = {
				"hall": Halls.title(airport, hall), "cost": Ui.money(Fields.whole(land, "cost"))
			}
			_add(lines, TranslationServer.translate("NEED_LAND").format(words))
		for kind: String in Fields.group(flight, "mix"):
			if DEMANDING.has(kind):
				_add(lines, TranslationServer.translate("NEED_" + kind.to_upper()))
	return lines


static func _add(lines: PackedStringArray, line: String) -> void:
	if not lines.has(line):
		lines.append(line)


static func title(id: String) -> String:
	return "CONTRACT_" + id.to_upper()


static func story(id: String) -> String:
	return "CONTRACT_%s_TEXT" % id.to_upper()
