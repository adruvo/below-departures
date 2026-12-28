class_name HoldNow
extends RefCounted
## What a hold bar waits for, as a typed thing: one of five, and how much of it.

const BAGS: StringName = &"bags"
const HOUR: StringName = &"hour"
const GATE: StringName = &"gate"
const FIELD: StringName = &"field"
const FUSE: StringName = &"fuse"
## What can be picked, in the order of the choices, with the text of each.
const TITLES: Dictionary[StringName, String] = {
	BAGS: "HOLD_BY_BAGS",
	HOUR: "HOLD_BY_HOUR",
	GATE: "HOLD_BY_GATE",
	FIELD: "HOLD_BY_FIELD",
	FUSE: "HOLD_BY_FUSE",
}
const TITLE: String = "HOLD_TITLE"
const HINT: String = "HOLD_HINT"
const COUNTS: PackedInt32Array = [4, 10, 20, 40]
## How warm the fuse may be, in percent.
const WARMTHS: PackedInt32Array = [20, 40, 60, 80]
## What a bar has to learn before it can watch a fuse.
const WATCHES: StringName = &"watch_fuse"
## Seconds of the day between two hours that can be picked.
const HOUR_STEP: int = 30

var by: StringName = BAGS
## Bags, a second of the day, the place of a gate in the airport file, or percent.
var number: int = 10
## The field it is tied to.
var cell: Vector2i


static func of(wanted: StringName, amount: int) -> HoldNow:
	var hold: HoldNow = HoldNow.new()
	hold.by = wanted
	hold.number = amount
	return hold


static func tied_to(field: Vector2i) -> HoldNow:
	var hold: HoldNow = of(FIELD, 0)
	hold.cell = field
	return hold


## Null for a part that holds nothing.
static func read(spec: Dictionary) -> HoldNow:
	var config: Variant = spec.get("config")
	if not config is Dictionary:
		return null
	var fields: Dictionary = config
	if not fields.has("hold"):
		return null
	var until: Dictionary = fields["hold"]
	var wanted: StringName = until.keys()[0]
	if wanted == FIELD:
		return tied_to(Fields.cell(until, String(FIELD)))
	return of(wanted, Fields.whole(until, String(wanted)))


## As the simulation wants it.
func to_fields() -> Dictionary:
	var value: Variant = [cell.x, cell.y] if by == FIELD else number
	return {String(by): value}


## A few letters for the sign above the bar.
func short(airport: Airport) -> String:
	match by:
		HOUR:
			return airport.clock_text(number)
		GATE:
			return _tr("RULE_GATES").format({"gates": number + 1})
		FIELD:
			return _tr("HOLD_SHORT_FIELD")
		FUSE:
			return _tr("HOLD_SHORT_FUSE").format({"percent": number})
	return Counted.text("HOLD_SHORT_BAGS", number).format({"bags": number})


## A whole sentence for the panel.
func sentence(airport: Airport) -> String:
	var time: String = airport.clock_text(number)
	var words: Dictionary = {"bags": number, "gate": number + 1, "time": time, "percent": number}
	return _tr("HOLD_SENTENCE_" + String(by).to_upper()).format(words)


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
