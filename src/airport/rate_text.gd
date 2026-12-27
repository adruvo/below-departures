class_name RateText
extends RefCounted
## Numbers to plan with, as words: how many bags a minute a part takes and what it did today.


## "" for parts that never hold anybody up, and for the tools.
static func of_kind(airport: Airport, kind: String) -> String:
	if kind.is_empty():
		return ""
	var index: int = PartCatalog.index_of(kind)
	var room: int = airport.sim.room_of(index)
	if room > 0:
		return _tr("RATE_HOLDS").format({"room": room})
	var rate: int = airport.sim.rate_of(index)
	return _tr("RATE_TAKES").format({"rate": rate}) if rate > 0 else ""


## The lines for a part that stands: what it takes, and what is in it or came by.
static func of_part(part: Dictionary) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	var kind: String = part["kind"]
	if part.get("rate") != null:
		lines.append(_tr("RATE_TAKES").format({"rate": Fields.whole(part, "rate")}))
	if part.get("room") != null:
		var key: String = "RATE_TRAYS" if kind.begins_with("sorter") else "RATE_PLACES"
		lines.append(
			_tr(key).format(
				{"held": Fields.whole(part, "held"), "room": Fields.whole(part, "room")}
			)
		)
	if part.get("today") != null:
		var today: int = Fields.whole(part, "today")
		lines.append(Counted.text("RATE_TODAY", today).format({"count": today}))
	return lines


## What tomorrow asks of a part, a line for each number: bags that wait in it, bags that come by.
static func of_tomorrow(traffic: Dictionary) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	if traffic.is_empty():
		return lines
	if traffic.has("before"):
		lines.append(_tr("RATE_STAYS_EMPTY"))
	elif Fields.whole(traffic, "waits") > 0:
		lines.append(_tr("RATE_WAITS").format(traffic))
	if Fields.whole(traffic, "peak") > 0 and Fields.whole(traffic, "room") == 0:
		lines.append(_tr("RATE_COMES").format(traffic))
	return lines


## What tomorrow asks of an opening or a gate, "" when nothing comes.
static func of_load(load: Dictionary) -> String:
	if Fields.whole(load, "bags") == 0:
		return ""
	if Fields.whole(load, "flight") > 0:
		return _tr("RATE_DOOR").format(load)
	return _tr("RATE_ASKS").format({"peak": Fields.whole(load, "peak")})


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
