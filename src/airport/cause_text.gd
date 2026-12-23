class_name CauseText
extends RefCounted
## Why bags do not get to their plane, in words: see sim::cause. The sign over a part, the panel,
## the late view and the report all speak through here, so they say the same thing.

## More flights than this are only counted.
const MOST_FLIGHTS: int = 3


## What is wrong, in a few words.
static func title(airport: Airport, why: Dictionary) -> String:
	return _say("CAUSE_" + _key(why), airport, why)


## What to do about it.
static func repair(airport: Airport, why: Dictionary) -> String:
	return _say("REPAIR_%s" % _key(why), airport, why)


## One line of the report: what, since when, and for whom.
static func details(airport: Airport, damage: Dictionary) -> String:
	var since: float = Fields.number(damage, "since") / Airport.TICKS_PER_SECOND
	return _tr("CAUSE_SINCE").format(
		{"time": airport.clock_text(since), "flights": flights(airport, damage)}
	)


## The number of bags, the cause and the repair, for the one thing to do tomorrow.
static func advice(airport: Airport, damage: Dictionary) -> String:
	var bags: int = Fields.whole(damage, "bags")
	var words: Dictionary = {
		"bags": bags,
		"cause": title(airport, damage),
		"repair": repair(airport, damage),
	}
	return Counted.text("CAUSE_ADVICE", bags).format(words)


## Where the mistake is: a fault has a cell, a damage has a place.
static func place(why: Dictionary) -> Vector2i:
	return Fields.cell(why, "place" if why.has("place") else "cell")


static func flights(airport: Airport, why: Dictionary) -> String:
	var codes: PackedStringArray = PackedStringArray()
	var all: Array = Fields.list(why, "flights")
	for flight: int in all.slice(0, MOST_FLIGHTS):
		codes.append(str(airport.flight_defs[flight]["code"]))
	var text: String = ", ".join(codes)
	if all.size() > MOST_FLIGHTS:
		text += _tr("CAUSE_MORE_FLIGHTS").format({"count": all.size() - MOST_FLIGHTS})
	return text


static func _halls(airport: Airport, why: Dictionary) -> String:
	var names: PackedStringArray = PackedStringArray()
	for hall: int in Fields.list(why, "halls"):
		names.append(airport.hall_name(hall))
	return ", ".join(names)


## The machine in question, which may be gone by the time somebody reads about it.
static func _part(airport: Airport, why: Dictionary) -> String:
	var part: Dictionary = airport.sim.part_at(place(why))
	if part.is_empty():
		return _tr("CAUSE_GONE_PART")
	return _tr(PartCatalog.title(str(part["kind"])))


static func _key(why: Dictionary) -> String:
	return str(why["cause"]).to_upper()


static func _say(key: String, airport: Airport, why: Dictionary) -> String:
	# A mistake that touches nobody today still has a name.
	var who: String = flights(airport, why)
	var gate: String = _tr("CAUSE_THEIR_GATE")
	if why.get("gate") != null:
		gate = _tr("CAUSE_GATE").format({"gate": Fields.whole(why, "gate") + 1})
	var words: Dictionary = {
		"flights": who if not who.is_empty() else _tr("CAUSE_SOME_FLIGHTS"),
		"hall": _halls(airport, why),
		"gate": gate,
		"part": _part(airport, why),
	}
	var text: String = _tr(key).format(words)
	return text.left(1).to_upper() + text.substr(1)


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
