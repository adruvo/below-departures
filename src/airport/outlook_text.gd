class_name OutlookText
extends RefCounted
## What a day brings and the hall cannot take yet, with the numbers of both sides.

const BOXES: String = "box_machine"


## Places for animals first: who has none loses the whole plane.
static func lines(airport: Airport, outlook: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if outlook.has("beds"):
		found.append(_tr("OUTLOOK_BEDS").format(Fields.group(outlook, "beds")))
	if outlook.has("cold"):
		found.append(_tr("OUTLOOK_COLD").format(_cold(airport, Fields.group(outlook, "cold"))))
	for rush: Dictionary in Fields.list(outlook, "rushes"):
		var words: Dictionary = rush.merged(
			{"hall": Halls.title(airport, Fields.whole(rush, "hall"))}, true
		)
		found.append(_tr("OUTLOOK_RUSH").format(words))
	for door: Dictionary in doors(outlook):
		var words: String = _tr(_door_key(airport, door)).format(_door(airport, door))
		found.append(words + (" " + _tr("OUTLOOK_DOOR_BOX") if _wants_boxes(airport, door) else ""))
	return found


## No belt is fast enough for this door, and there is a machine that packs.
static func _wants_boxes(airport: Airport, door: Dictionary) -> bool:
	var packs: bool = Fields.list(airport.sim.books(), "parts").has(BOXES)
	return packs and Fields.number(door, "bags") > Fields.number(door, "fast")


## How long so many ticks are on the clock in the hall.
static func minutes_of(airport: Airport, ticks: float) -> int:
	var clock: Array = Fields.list(airport.map, "clock")
	var from: float = clock[0]
	var to: float = clock[1]
	var share: float = ticks / Airport.TICKS_PER_SECOND / Fields.number(airport.map, "day_seconds")
	return roundi(share * (to - from))


## Flights with more bags than a plain belt loads.
static func doors(outlook: Dictionary) -> Array:
	return Fields.list(outlook, "doors") if outlook.has("doors") else []


static func _door_key(airport: Airport, door: Dictionary) -> String:
	var is_family: bool = Doors.is_family(airport, Fields.whole(door, "gate"))
	return "OUTLOOK_DOOR_HOME" if is_family else "OUTLOOK_DOOR"


static func _door(airport: Airport, door: Dictionary) -> Dictionary:
	return (
		door
		. merged(
			{
				"flight": str(airport.flight_defs[Fields.whole(door, "flight")]["code"]),
				"gate": Doors.short(airport, Fields.whole(door, "gate")),
				"minutes": minutes_of(airport, Fields.number(door, "open")),
			},
			true
		)
	)


static func _cold(airport: Airport, cold: Dictionary) -> Dictionary:
	var warm: PackedStringArray = []
	for gate: int in Fields.list(cold, "warm"):
		warm.append(Doors.short(airport, gate))
	return {
		"flight": str(airport.flight_defs[Fields.whole(cold, "flight")]["code"]),
		"gate": Doors.short(airport, Fields.whole(cold, "gate")),
		"warm": ", ".join(warm),
	}


## The same in a few words, for a board without room.
static func titles(airport: Airport, outlook: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if outlook.has("beds"):
		found.append(_tr("OUTLOOK_BEDS_TITLE"))
	if outlook.has("cold"):
		found.append(_tr("OUTLOOK_COLD_TITLE"))
	for rush: Dictionary in Fields.list(outlook, "rushes"):
		var hall: String = Halls.title(airport, Fields.whole(rush, "hall"))
		found.append(_tr("OUTLOOK_RUSH_TITLE").format({"hall": hall}))
	for door: Dictionary in doors(outlook):
		found.append(_tr("OUTLOOK_DOOR_TITLE").format(_door(airport, door)))
	return found


## Where to look for each of them.
static func places(airport: Airport, outlook: Dictionary) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	if outlook.has("beds"):
		found.append(Fields.cell(Fields.group(outlook, "beds"), "cell"))
	if outlook.has("cold"):
		found.append(airport.chute_cell(Fields.whole(Fields.group(outlook, "cold"), "gate")))
	for rush: Dictionary in Fields.list(outlook, "rushes"):
		found.append(Fields.cell(rush, "cell"))
	for door: Dictionary in doors(outlook):
		found.append(airport.chute_cell(Fields.whole(door, "gate")))
	return found


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
