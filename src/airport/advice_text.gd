class_name AdviceText
extends RefCounted
## What would have saved the bags of the day, in words: see sim::cause::advice. Every number in it
## comes from a day that was played once more with the change.

const PARTS: PackedStringArray = ["belts", "bends", "room"]


## `advice` as the report keeps it, `damage` what it is about.
static func sentence(
	airport: Airport, damage: Dictionary, advice: Dictionary, is_good_day: bool = false
) -> String:
	var door: Dictionary = Fields.group(advice, "door")
	var idea: String = str(advice["idea"])
	var cost: int = Fields.whole(advice, "cost")
	var stores: int = Fields.whole(advice, "count")
	var words: Dictionary = {
		"gain": Fields.whole(advice, "gain"),
		"part": _tr(PartCatalog.title(str(advice["part"]))) if advice.has("part") else "",
		"cost": Amounts.money(absi(cost)),
		"seconds": Fields.whole(advice, "seconds"),
		"count": stores,
		"flights": CauseText.flights(airport, damage),
		"hall": CauseText.halls(airport, damage),
		"to_gate": CauseText.to_gate(airport, damage),
		"at_gate": _at_gate(airport, door),
		"bends": Fields.whole(advice, "bends"),
		"bags": Fields.whole(door, "bags"),
		"plain": Fields.whole(door, "plain"),
		"minutes": OutlookText.minutes_of(airport, Fields.number(door, "open")),
	}
	var texts: PackedStringArray = []
	if words["bends"] > 0:
		texts.append(_tr("ADVICE_SKIS"))
	elif words["bags"] > words["plain"] and idea in ["belts", "nothing"]:
		texts.append(_tr("ADVICE_DOOR"))
	texts.append(
		_tr(
			(
				"ADVICE_NOTHING_FEW"
				if idea == "nothing" and is_good_day
				else "ADVICE_" + idea.to_upper()
			)
		)
	)
	if PARTS.has(idea) and cost != 0:
		texts.append(_tr("ADVICE_COSTS" if cost > 0 else "ADVICE_PAYS"))
	return " ".join(texts).format(words)


## The part to begin with, "" when one alone does not help.
static func part(advice: Dictionary) -> String:
	return str(advice["part"]) if PARTS.has(str(advice["idea"])) and advice.has("part") else ""


## There is not always a door in the advice.
static func _at_gate(airport: Airport, door: Dictionary) -> String:
	return Doors.words(airport, "CAUSE_AT_GATE", Fields.whole(door, "gate"))


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
