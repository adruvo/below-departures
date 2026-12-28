class_name WishText
extends RefCounted
## What an airline wishes, in words: its name, what is said about it, the rule in one sentence, and
## what went wrong with the first bag that broke it. For the fields see sim::wish.

## Wishes that count an amount with a limit instead of bags.
const AMOUNTS: PackedStringArray = ["thrifty", "silence", "spread", "few_carts"]
## Fields of a wish that are a time of the day.
const HOURS: PackedStringArray = ["from", "to"]
const PLAIN: PackedStringArray = ["seconds", "percent", "most", "fields", "carts"]


static func title(wish: Dictionary) -> String:
	return _tr(_key(wish))


static func says(wish: Dictionary) -> String:
	return _tr(_key(wish) + "_SAYS")


## The whole rule in one sentence, with its numbers.
static func rule(airport: Airport, contract: String, wish: Dictionary) -> String:
	var words: Dictionary = {}
	for field: String in PLAIN:
		if wish.has(field):
			words[field] = Fields.whole(wish, field)
	for field: String in HOURS:
		if wish.has(field):
			words[field] = airport.clock_text(Fields.number(wish, field))
	if wish.has("bag"):
		words["kind"] = _kind(str(wish["bag"]))
	if wish.get("bags") is Array:
		var kinds: Array = Fields.list(wish, "bags")
		words["kind"] = _kind(str(kinds[0]))
		words["other"] = _kind(str(kinds[1]))
	elif wish.has("bags"):
		words["bags"] = Fields.whole(wish, "bags")
	var key: String = _key(wish) + "_RULE"
	if wish.has("pushes"):
		key += "_ONCE" if Fields.whole(wish, "pushes") > 0 else "_NEVER"
	if wish.has("contract"):
		if str(wish["contract"]) == contract:
			key += "_OWN"
		else:
			var others: Array = Fields.list(airport.contract(str(wish["contract"])), "flights")
			words["flights"] = ", ".join(PackedStringArray(others))
	return _tr(key).format(words)


## How far it is: "34 of 90", or an amount and its limit.
static func count(wish: Dictionary, kept: int, of: int) -> String:
	var key: String = "WISH_AMOUNT" if AMOUNTS.has(str(wish["kind"])) else "WISH_COUNT"
	return _tr(key).format({"kept": Amounts.number(kept), "all": Amounts.number(of)})


## What the first bag did that broke it. For the fields see sim::wish::Breach.
static func slip(airport: Airport, breach: Dictionary) -> String:
	var words: Dictionary = {"count": Fields.whole(breach, "count")}
	if breach.has("bag"):
		words["bag"] = _label(airport, Fields.group(breach, "bag"))
	return _tr("SLIP_" + str(breach["slip"]).to_upper()).format(words)


## A bag as its label says it: "Trolley SC 114".
static func _label(airport: Airport, bag: Dictionary) -> String:
	var code: String = airport.flight_defs[Fields.whole(bag, "flight")]["code"]
	return "%s %s %d" % [_kind(str(bag["kind"])), code, Fields.whole(bag, "serial")]


static func _kind(kind: String) -> String:
	return _tr(RuleText.KIND_KEYS[kind])


static func _key(wish: Dictionary) -> String:
	return "WISH_" + str(wish["kind"]).to_upper()


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
