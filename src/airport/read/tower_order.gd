class_name TowerOrder
extends RefCounted
## Which bags of a flight a tower hands out first, as a typed thing: a kind that goes first or last,
## or everybody as they came.

const ANY: StringName = &"as_they_came"
const FIRST: StringName = &"first"
const LAST: StringName = &"last"
## What can be picked, in the order of the choices, with the text of each.
const TITLES: Dictionary[StringName, String] = {
	ANY: "ORDER_AS_THEY_CAME", FIRST: "ORDER_FIRST", LAST: "ORDER_LAST"
}
const TITLE: String = "SETTING_KEEP_ORDER"
const HINT: String = "SETTING_KEEP_ORDER_TEXT"

var by: StringName = ANY
## A kind of bag, empty when all are treated alike.
var kind: String = ""


static func of(wanted: StringName, bag: String = "") -> TowerOrder:
	var order: TowerOrder = TowerOrder.new()
	order.by = wanted
	order.kind = "" if wanted == ANY else bag
	return order


## What the settings of a part say. Whoever has none hands out bags as they came.
static func read(config: Dictionary) -> TowerOrder:
	if not config.has("order"):
		return of(ANY)
	var wanted: Variant = Fields.group(config, "order").get("order")
	if not wanted is Dictionary:
		return of(ANY)
	var fields: Dictionary = wanted
	var way: StringName = fields.keys()[0]
	return of(way, str(fields[String(way)]))


static func lead_of(config: Dictionary) -> int:
	if config.has("order"):
		return Fields.whole(Fields.group(config, "order"), "lead")
	return Fields.whole(config, "lead") if config.has("lead") else 0


## The settings of a store as the simulation wants them.
func to_config(lead: int) -> Dictionary:
	if by == ANY:
		return {"lead": lead}
	return {"order": {"lead": lead, "order": {String(by): kind}}}


## A few words for the sign and for the panel, empty when there is nothing to say.
func short() -> String:
	match by:
		FIRST:
			return _tr("ORDER_SHORT_FIRST").format({"bag": _bag()})
		LAST:
			return _tr("ORDER_SHORT_LAST").format({"bag": _bag()})
	return ""


func _bag() -> String:
	return _tr(RuleText.KIND_KEYS[kind])


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
