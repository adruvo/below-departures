class_name Land
extends RefCounted
## The ground of an airport: what belongs to the player, what is for sale, and what lies on it for
## good.


## The parcels that belong to the player.
static func owned(airport: Airport) -> Array[Rect2]:
	var land: Array[Rect2] = []
	var is_owned: PackedByteArray = airport.sim.owned_parcels()
	for index: int in is_owned.size():
		if is_owned[index] == 1:
			land.append(_area_of(airport, index))
	return land


## Number of the parcel at a field, -1 when it is not for sale.
static func for_sale(airport: Airport, cell: Vector2i) -> int:
	var is_owned: PackedByteArray = airport.sim.owned_parcels()
	for index: int in is_owned.size():
		if is_owned[index] == 0 and _area_of(airport, index).has_point(Vector2(cell)):
			return index
	return -1


## Names of the gates and halls that a parcel opens.
static func openings(airport: Airport, parcel: int) -> PackedStringArray:
	var area: Rect2 = _area_of(airport, parcel).grow(1.0)
	var names: PackedStringArray = PackedStringArray()
	for stand: int in airport.stand_count():
		if area.has_point(Vector2(airport.chute_cell(stand))):
			names.append(TranslationServer.translate("LAND_GATE").format({"gate": stand + 1}))
	for hall: int in airport.source_count():
		if area.has_point(Vector2(airport.source_cell(hall))):
			names.append(Halls.title(airport, hall))
	return names


## Rectangles of the lower floor where nothing tall can stand.
static func low(airport: Airport) -> Array:
	return _without(airport, "low", airport.sim.raised_ceilings())


## Rectangles of the lower floor where tractors drive and only carts get across.
static func tunnels(airport: Airport) -> Array:
	return _without(airport, "tunnels", airport.sim.covered_tunnels())


## The rectangles of a list in the airport file that no building work has done away with.
static func _without(airport: Airport, list: String, gone: PackedByteArray) -> Array:
	var all: Array = Fields.list(airport.map, list) if airport.map.has(list) else []
	var left: Array = []
	for index: int in all.size():
		if gone[index] == 0:
			left.append(all[index])
	return left


static func _area_of(airport: Airport, parcel: int) -> Rect2:
	var definition: Dictionary = Fields.list(airport.map, "parcels")[parcel]
	return Fields.area(Fields.list(definition, "area"))


## Whether this place belongs to the player.
static func holds(field: Vector2, airport: Airport) -> bool:
	for area: Rect2 in owned(airport):
		if area.has_point(field):
			return true
	return false
