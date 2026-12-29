class_name PartBook
extends RefCounted
## The parts that stand and what can be asked of them, for whoever looks at one. Nothing in here is
## asked for in every frame.

const MERGE_SIDES: Dictionary[String, String] = {
	"": "SIDE_TURNS", "back": "SIDE_BACK", "left": "SIDE_LEFT", "right": "SIDE_RIGHT"
}
const SPLIT_SIDES: Dictionary[String, String] = {
	"": "SIDE_TURNS", "front": "SIDE_FRONT", "left": "SIDE_LEFT", "right": "SIDE_RIGHT"
}
const SECONDS: PackedInt32Array = [10, 20, 30, 45, 60]
## Parts without another side that can be turned where they stand.
const TURNABLE: PackedStringArray = [
	"lift", "spiral", "second_look", "lost_found", "store", "tower", "foil_wrapper", "hold_bar"
]
const CHECKS: PackedStringArray = ["unscreened", "cleared", "suspicious"]
## The questions in the order of their tabs.
const TITLES: Dictionary[StringName, String] = {
	SortRule.FLIGHT: "RULE_BY_FLIGHT",
	SortRule.GATE: "RULE_BY_GATE",
	SortRule.STATUS: "RULE_BY_STATUS",
	SortRule.KIND: "RULE_BY_KIND",
	SortRule.AIRLINE: "RULE_BY_AIRLINE",
	SortRule.CLASS: "RULE_BY_CLASS",
	SortRule.TIME: "RULE_BY_TIME",
}

var _airport: Airport
var _board: FlightBoard


func _init(airport: Airport, board: FlightBoard) -> void:
	_airport = airport
	_board = board


## Null where nothing stands.
func at(cell: Vector2i) -> PartNow:
	var fields: Dictionary = _airport.sim.part_at(cell)
	if fields.is_empty():
		return null
	var part: PartNow = PartNow.new()
	part.cell = Fields.cell(fields)
	part.kind = str(fields["kind"])
	part.title = PartCatalog.title(part.kind)
	part.explanation = PartCatalog.explanation(part.kind)
	part.sold_as = PartCatalog.sold_as(part.kind)
	part.numbers = numbers_of(cell)
	part.can_flip = _can_flip(part.kind)
	part.can_turn = TURNABLE.has(part.kind)
	if PartCatalog.has_trait(part.kind, PartCatalog.RULE):
		part.rule = SortRule.read(RuleText.rule_of(fields))
	part.hold = HoldNow.read(fields)
	var config: Dictionary = {}
	if fields.get("config") is Dictionary:
		config = fields["config"]
	var can_merge: bool = PartCatalog.has_trait(part.kind, PartCatalog.MERGES)
	if can_merge and Fields.whole(fields, "entries") > 1:
		part.sides = MERGE_SIDES
		part.sides_title = "SIDE_MERGE_TITLE"
	elif part.kind == "splitter":
		part.sides = SPLIT_SIDES
		part.sides_title = "SIDE_SPLIT_TITLE"
	if config.get("first") != null:
		part.first = str(config["first"])
	if PartCatalog.has_trait(part.kind, PartCatalog.LEAD):
		part.lead = TowerOrder.lead_of(config)
	if part.kind == "tower":
		part.order = TowerOrder.read(config)
	return part


## The side of a track is the way its ring was drawn.
static func _can_flip(kind: String) -> bool:
	return PartCatalog.has_trait(kind, PartCatalog.MIRROR) and kind != "sorter_track"


func numbers_of(cell: Vector2i) -> PackedStringArray:
	var fields: Dictionary = _airport.sim.part_at(cell)
	if fields.is_empty():
		return PackedStringArray()
	var lines: PackedStringArray = RateText.of_part(fields)
	if not _airport.is_day():
		lines.append_array(RateText.of_tomorrow(_airport.sim.traffic_at(cell)))
	return lines


## What is wrong with a part and what to do about it, null when nothing is.
func fault_of(cell: Vector2i) -> WorryNow:
	var fault: Dictionary = _airport.fault_at(cell)
	if fault.is_empty():
		return null
	var worry: WorryNow = WorryNow.new()
	worry.kind = WorryNow.Kind.FAULT
	worry.title = CauseText.title(_airport, fault)
	worry.detail = CauseText.repair(_airport, fault)
	worry.cell = cell
	return worry


## Whether the player has a newer setting already, see `sim::arrival`.
func knows(setting: StringName) -> bool:
	return Fields.list(_airport.sim.books(), "settings").has(String(setting))


func gate_count() -> int:
	return _airport.stand_count()


func hour_text(second: int) -> String:
	return _airport.clock_text(second)


## The last hour a bar can wait for.
func last_hour() -> int:
	var length: int = Fields.whole(_airport.map, "day_seconds")
	return length - length % HoldNow.HOUR_STEP


func sentence_of(hold: HoldNow) -> String:
	return hold.sentence(_airport)


## What a bar waits for first when the player picks bags, an hour or a gate.
func hold_begins_with(by: StringName) -> int:
	match by:
		HoldNow.BAGS:
			return HoldNow.COUNTS[1]
		HoldNow.HOUR:
			return snappedi(int(last_hour() * 0.5), HoldNow.HOUR_STEP)
		HoldNow.FUSE:
			return HoldNow.WARMTHS[1]
	return 0


## The questions that make sense here. On the first airport one is enough; from the second one on
## a gate in a rule saves the clicks for every new flight.
func questions() -> Array[StringName]:
	var found: Array[StringName] = []
	for by: StringName in TITLES:
		if by == SortRule.GATE and not _airport.has_gate_rules():
			continue
		if by == SortRule.CLASS and not _has_classes():
			continue
		found.append(by)
	return found


func options(by: StringName) -> Array[RuleOption]:
	var found: Array[RuleOption] = []
	match by:
		SortRule.FLIGHT:
			for flight: FlightNow in _board.flights:
				var option: RuleOption = _numbered(by, flight.index, String(flight.id))
				option.flight = flight
				found.append(option)
		SortRule.GATE:
			for gate: int in _airport.stand_count():
				found.append(_numbered(by, gate, Doors.short(_airport, gate)))
		SortRule.TIME:
			for seconds: int in SECONDS:
				found.append(_numbered(by, seconds, _seconds_text(seconds)))
		SortRule.STATUS:
			for status: String in RuleText.STATUS_KEYS:
				if not CHECKS.has(status) or Fields.flag(_airport.map, "security"):
					found.append(_named(by, status, RuleText.STATUS_KEYS[status]))
		# The ribbon is a look like the others, and only there while such a bag flies.
		SortRule.KIND, SortRule.MARKED:
			for kind: String in kinds():
				found.append(_named(SortRule.KIND, kind, RuleText.KIND_KEYS[kind]))
			if by == SortRule.MARKED or not Incidents.effects(_airport, "bring").is_empty():
				found.append(_numbered(SortRule.MARKED, 0, "RULE_MARKED"))
		SortRule.AIRLINE:
			for airline: String in _airlines():
				found.append(_named(by, airline, str(_airport.airlines[airline]["name"])))
		SortRule.CLASS:
			found.append(_named(by, "priority", "RULE_PRIORITY"))
			found.append(_named(by, "standard", "RULE_STANDARD"))
	return found


## What a rule would do at a part.
func preview(cell: Vector2i, rule: SortRule) -> RulePreview:
	var found: RulePreview = RulePreview.new()
	var fields: Dictionary = _airport.sim.preview_rule(cell, rule.to_fields())
	var bags: PackedInt32Array = fields["bags"]
	for place: int in range(0, bags.size(), 2):
		found.flights.append(bags[place])
		found.leaves.append(bags[place + 1])
		found.leaving += bags[place + 1]
	found.day = fields["day"]
	found.of_day = fields["of_day"]
	return found


func _has_classes() -> bool:
	return _airport.flight_defs.any(func(flight: Dictionary) -> bool: return flight.has("priority"))


static func _numbered(by: StringName, number: int, text: String) -> RuleOption:
	var option: RuleOption = RuleOption.new()
	option.by = by
	option.number = number
	option.text = text
	return option


static func _named(by: StringName, name: String, text: String) -> RuleOption:
	var option: RuleOption = _numbered(by, 0, text)
	option.name = name
	return option


static func _seconds_text(seconds: int) -> String:
	var key: StringName = &"RULE_LESS_THAN"
	return String(TranslationServer.translate(key)).format({"seconds": seconds})


## The bags of tonight's flights.
func kinds() -> PackedStringArray:
	var kinds: PackedStringArray = PackedStringArray()
	for flight: FlightNow in _board.flights:
		for kind: String in Fields.group(_airport.flight_defs[flight.index], "mix"):
			if not kinds.has(kind):
				kinds.append(kind)
	return kinds


func _airlines() -> PackedStringArray:
	var airlines: PackedStringArray = PackedStringArray()
	for flight: FlightNow in _board.flights:
		var airline: String = _airport.flight_defs[flight.index]["airline"]
		if not airlines.has(airline):
			airlines.append(airline)
	return airlines
