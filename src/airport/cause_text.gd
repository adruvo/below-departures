class_name CauseText
extends RefCounted
## Why bags do not get to their plane, in words: see sim::cause. The sign over a part, the panel,
## the late view and the report all speak through here, so they say the same thing.

## More flights than this are only counted.
const MOST_FLIGHTS: int = 3
const BELTS: PackedStringArray = ["express_belt", "fast_belt", "belt"]
const STORES: PackedStringArray = ["store", "tower"]
const RULE_CAUSES: PackedStringArray = ["no_rule", "no_exit", "sent_away"]
const TURNED: PackedStringArray = ["hall_cut", "dead_end"]
const STEPS: Dictionary[String, Vector2i] = {
	"north": Vector2i.UP, "east": Vector2i.RIGHT, "south": Vector2i.DOWN, "west": Vector2i.LEFT
}
const SCANNERS: PackedStringArray = ["scanner", "second_look", "big_scanner"]
## The part that mends a cause. "faster" is the best belt, where a slower one lies.
const FUSE: String = "fuse_blown"
const HOLD_BAR: String = "hold_bar"
const HELPERS: Dictionary[String, String] = {
	"hall_cut": "belt",
	"gate_cut": "belt",
	"dead_end": "belt",
	"no_side_belt": "belt",
	"no_crossing": "crossing",
	"not_read": "reader",
	"not_screened": "scanner",
	"no_second_look": "second_look",
	"missed_bags": "diverter",
	"ring_full": "store",
	"rack_full": "store",
	"rack_mixed": "store",
	"shut_gate": "store",
	"too_early": "store",
	"too_slow": "faster",
	"motor": "belt",
	"circle": "faster",
}


## What is wrong, in a few words.
static func title(airport: Airport, why: Dictionary) -> String:
	return _say("CAUSE_" + _key(why), airport, why)


## Whom it touches, "" when the title says so already.
static func touched(airport: Airport, why: Dictionary) -> String:
	var who: String = flights(airport, why)
	if who.is_empty() or title(airport, why).contains(who):
		return ""
	var count: int = Fields.list(why, "flights").size()
	return Counted.text("WORRY_FOR", count).format({"flights": who})


## What to do about it.
## `ending` asks for another one, where there is one: see `TipText`.
static func repair(airport: Airport, why: Dictionary, ending: String = "") -> String:
	var key: String = "REPAIR_" + _key(why)
	var text: String = _say(_first([key + ending, key]), airport, why)
	if str(why["cause"]) == FUSE and _can_watch(airport):
		text = _say(key + "_WATCH", airport, why)
	if not why.has("also"):
		return text
	return text + " " + _say("REPAIR_ALSO", airport, why)


## Whether a hold bar can stand here and look at the fuse.
static func _can_watch(airport: Airport) -> bool:
	var books: Dictionary = airport.sim.books()
	var is_sold: bool = Fields.list(books, "parts").has(HOLD_BAR)
	return is_sold and Fields.list(books, "settings").has(String(HoldNow.WATCHES))


## The part that mends it, "" when none does or it is not sold here.
static func helper(airport: Airport, why: Dictionary) -> String:
	var kind: String = HELPERS.get(str(why["cause"]), "")
	if str(why["cause"]) == FUSE and _can_watch(airport):
		kind = HOLD_BAR
	if kind == "faster":
		if SCANNERS.has(_kind(airport, why)):
			kind = "splitter"
		elif _belt_at(airport, why) == _best_belt(airport):
			kind = "belt"
		else:
			kind = _best_belt(airport)
	return kind if Fields.list(airport.sim.books(), "parts").has(kind) else ""


## Advice that only names what is sold here: the text with BARE behind it knows no stores.
static func for_sale(airport: Airport, key: String) -> String:
	var parts: Array = Fields.list(airport.sim.books(), "parts")
	return key if parts.has(STORES[0]) or parts.has(STORES[1]) else _first([key + "_BARE", key])


## Since when and for whom.
static func details(airport: Airport, damage: Dictionary) -> String:
	var since: float = Fields.number(damage, "since") / Airport.TICKS_PER_SECOND
	return _tr("CAUSE_SINCE").format(
		{"time": airport.clock_text(since), "flights": flights(airport, damage)}
	)


## The number of bags, the cause and the repair, for the one thing to do tomorrow.
static func advice(airport: Airport, damage: Dictionary, ending: String = "") -> String:
	var bags: int = Fields.whole(damage, "bags")
	var words: Dictionary = {
		"bags": bags,
		"cause": title(airport, damage),
		"repair": repair(airport, damage, ending),
	}
	return Counted.text("CAUSE_ADVICE", bags).format(words)


## The number of bags and the cause.
static func what_happened(airport: Airport, damage: Dictionary) -> String:
	var bags: int = Fields.whole(damage, "bags")
	var words: Dictionary = {"bags": bags, "cause": title(airport, damage)}
	return Counted.text("CAUSE_TOLD", bags).format(words)


## The gate of these bags, as it stands behind a verb of motion.
static func to_gate(airport: Airport, why: Dictionary) -> String:
	return _gate(airport, why, "gate", "TO_")


## Damages that read the same are one: the first keeps its place and time, the bags add up.
static func grouped(airport: Airport, damages: Array) -> Array[Dictionary]:
	var groups: Dictionary[String, Dictionary] = {}
	for damage: Dictionary in damages:
		var name: String = title(airport, damage)
		if not groups.has(name):
			groups[name] = damage.duplicate(true)
			continue
		var group: Dictionary = groups[name]
		group["bags"] = Fields.whole(group, "bags") + Fields.whole(damage, "bags")
		group["since"] = mini(Fields.whole(group, "since"), Fields.whole(damage, "since"))
		var known: Array = Fields.list(group, "flights")
		for flight: int in Fields.list(damage, "flights"):
			if not known.has(flight):
				known.append(flight)
	var all: Array[Dictionary] = []
	all.assign(groups.values())
	return all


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


## Where these bags come from.
static func halls(airport: Airport, why: Dictionary) -> String:
	var names: PackedStringArray = PackedStringArray()
	for hall: int in Fields.list(why, "halls"):
		names.append(Halls.title(airport, hall))
	return ", ".join(names)


## The machine in question, which may be gone by the time somebody reads about it.
static func _part(airport: Airport, why: Dictionary) -> String:
	var part: Dictionary = airport.sim.part_at(place(why))
	if part.is_empty():
		return _tr("CAUSE_GONE_PART")
	return _tr(PartCatalog.title(str(part["kind"])))


static func _key(why: Dictionary) -> String:
	return str(why["cause"]).to_upper()


## The most exact text there is about a cause at this place.
static func _exact(key: String, airport: Airport, why: Dictionary) -> String:
	if why.get("other") != null:
		return _first([key + "_OTHER", key])
	var keys: PackedStringArray = PackedStringArray()
	if why["cause"] == "not_screened" and _has_pouches(airport, why):
		keys.append(key + ("_POUCH" if why.has("sealed") else "_POUCH_LOST"))
		keys.append(key + "_POUCH")
	if RULE_CAUSES.has(str(why["cause"])):
		keys.append(key + _rule_ending(airport, why))
	for ending: String in _place_endings(airport, why):
		keys.append(key + ending)
	keys.append(key)
	return for_sale(airport, _first(keys))


## Pouches must go around the scanner that all the others of their flight need.
static func _has_pouches(airport: Airport, why: Dictionary) -> bool:
	return Fields.list(why, "flights").any(
		func(flight: int) -> bool:
			return Fields.group(airport.flight_defs[flight], "mix").has("pouch")
	)


## Whether a sign has to be told gates instead of flights: it is one for gates already, or nobody
## knows yet where these flights leave from.
static func _rule_ending(airport: Airport, why: Dictionary) -> String:
	var rule: Dictionary = RuleText.rule_of(airport.sim.part_at(place(why)))
	if rule.get("except", false):
		return "_EXCEPT"
	var is_late: Callable = func(flight: Dictionary) -> bool:
		return Fields.list(why, "flights").has(flight["id"]) and not Fields.flag(flight, "is_known")
	var by_gate: bool = rule.get("by", "none") == "gate" or airport.flights().any(is_late)
	return "_GATE" if by_gate and why.get("gate") != null else ""


## What stands at the place, as far as the texts tell it apart, the most exact ending first.
static func _place_endings(airport: Airport, why: Dictionary) -> PackedStringArray:
	var kind: String = _kind(airport, why)
	if TURNED.has(str(why["cause"])) and not _ahead(airport, why).is_empty():
		return ["_GATE", "_TURNED"] if _kind_ahead(airport, why) == "chute" else ["_TURNED"]
	if BELTS.has(kind) or kind == "source":
		var endings: PackedStringArray = ["_HALL"] if kind == "source" else []
		if _belt_at(airport, why) == _best_belt(airport):
			endings.append("_BEST")
		endings.append("_BELT")
		return endings
	if STORES.has(kind):
		return ["_STORE"]
	if SCANNERS.has(kind):
		return ["_SCANNER"]
	return ["_" + kind.to_upper()] if kind in ["crossing", "chute"] else []


## The part right in front of a belt or an opening that leads nowhere: it faces another way.
## {} for a hole.
static func _ahead(airport: Airport, why: Dictionary) -> Dictionary:
	var at: Dictionary = airport.sim.part_at(place(why))
	if at.is_empty() or not at.has("dir"):
		return {}
	var step: Vector2i = STEPS[str(at["dir"])]
	var cell: Vector2i = place(why) + step
	while airport.sim.part_at(cell).get("cell") == at["cell"]:
		cell += step
	return airport.sim.part_at(cell)


static func _kind_ahead(airport: Airport, why: Dictionary) -> String:
	return _ahead(airport, why).get("kind", "belt")


static func _best_belt(airport: Airport) -> String:
	var sold: Array = Fields.list(airport.sim.books(), "parts")
	for belt: String in BELTS:
		if sold.has(belt):
			return belt
	return ""


## The belt in question. Of a hall it is the first one.
static func _belt_at(airport: Airport, why: Dictionary) -> String:
	var kind: String = _kind(airport, why)
	if kind != "source":
		return kind
	var hall: int = Fields.list(why, "halls")[0]
	var first: Vector2i = place(why) - Vector2i(airport.outwards(hall))
	return str(airport.sim.part_at(first).get("kind", ""))


static func _kind(airport: Airport, why: Dictionary) -> String:
	return str(airport.sim.part_at(place(why)).get("kind", ""))


static func _first(keys: PackedStringArray) -> String:
	for key: String in keys:
		if StringTable.has(key):
			return key
	return keys[-1]


## `way` is "", "TO_" or "AT_": many languages bend the word for it.
static func _gate(airport: Airport, why: Dictionary, field: String, way: String = "") -> String:
	if why.get(field) == null:
		return _tr("CAUSE_%sTHEIR_GATE" % way)
	return Doors.words(airport, "CAUSE_%sGATE" % way, Fields.whole(why, field))


static func _say(plain: String, airport: Airport, why: Dictionary) -> String:
	var key: String = _exact(plain, airport, why)
	# A mistake that touches nobody today still has a name.
	var who: String = flights(airport, why)
	var seconds: int = Fields.whole(why, "seconds") if why.get("seconds") != null else 0
	if why["cause"] == "held_too_long":
		seconds = Lead.at_least(seconds)
	var index: int = PartCatalog.index_of(_belt_at(airport, why))
	var rate: int = airport.sim.rate_of(index) if index >= 0 else 0
	var words: Dictionary = {
		"flights": who if not who.is_empty() else _tr("CAUSE_SOME_FLIGHTS"),
		"of_flights": who if not who.is_empty() else _tr("CAUSE_OF_SOME_FLIGHTS"),
		"hall": halls(airport, why),
		"gate": _gate(airport, why, "gate"),
		"to_gate": _gate(airport, why, "gate", "TO_"),
		"at_gate": _gate(airport, why, "gate", "AT_"),
		"other": _gate(airport, why, "other"),
		"to_other": _gate(airport, why, "other", "TO_"),
		"seconds": seconds,
		"bags": Fields.whole(why, "bags") if why.has("bags") else 0,
		"sealed": Fields.whole(why, "sealed") if why.has("sealed") else 0,
		"rate": rate,
		"part": _part(airport, why),
		"ahead": _tr(PartCatalog.title(_kind_ahead(airport, why))),
	}
	var text: String = _tr(key).format(words)
	return text.left(1).to_upper() + text.substr(1)


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
