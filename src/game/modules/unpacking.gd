class_name Unpacking
extends RefCounted
## A new airport starts with what the engineer brings along from the last one. That one pays.

const KINDS: PackedStringArray = ["stamp", "land", "work"]

var _airport: Airport
var _last: Airport


func _init(airport: Airport, last: Airport) -> void:
	_airport = airport
	_last = last


static func offer(airport: Airport, desk: PageDesk, on_done: Callable) -> void:
	if not Session.is_career():
		return
	var last: Airport = Career.before(airport)
	if last == null:
		return
	var unpacking: Unpacking = Unpacking.new(airport, last)
	if not unpacking.has_choice():
		return
	var page: PackingPage = unpacking.page()
	page.done.connect(
		func() -> void:
			Career.keep(last)
			on_done.call()
	)
	desk.open(page)


## Whether there is anything to choose: the airport is fresh and the last one can pay for a thing.
func has_choice() -> bool:
	for kind: String in KINDS:
		if _is_offered(kind):
			return true
	return false


func page() -> PackingPage:
	var left: Dictionary = {
		"money": Amounts.money(Fields.whole(_last.sim.books(), "money")),
		"airport": TranslationServer.translate("AIRPORT_" + _last.id.to_upper()),
	}
	var small: String = TranslationServer.translate("PACKING_SMALL").format(left)
	var made: PackingPage = PackingPage.create(small, gifts())
	made.gift_wanted.connect(
		func(kind: String) -> void:
			take(kind)
			made.show_offers(gifts())
	)
	return made


func gifts() -> Array[GiftNow]:
	var found: Array[GiftNow] = []
	for kind: String in KINDS:
		if kind != "work" or _airport.map.has("head_start"):
			found.append(_gift(kind))
	return found


func take(kind: String) -> void:
	if not _is_offered(kind):
		return
	var problem: String = _last.order({"do": "pack", "gift": kind})
	problem += _airport.order({"do": "take", "gift": kind})
	assert(problem.is_empty(), problem)
	Audio.play(&"stamp")


func _is_offered(kind: String) -> bool:
	return (
		_airport.sim.check({"do": "take", "gift": kind}).is_empty()
		and _last.sim.check({"do": "pack", "gift": kind}).is_empty()
	)


func _gift(kind: String) -> GiftNow:
	var gift: GiftNow = GiftNow.new()
	gift.kind = kind
	gift.title = "PACKING_" + kind.to_upper()
	gift.story = "PACKING_%s_TEXT" % kind.to_upper()
	gift.cost = Fields.whole(Fields.group(_last.map, "farewell"), kind)
	gift.is_taken = Fields.list(_airport.sim.books(), "gifts").has(kind)
	gift.is_possible = _is_offered(kind)
	if kind != "work":
		gift.picture = Ui.icon("stamp" if kind == "stamp" else "land")
		return gift
	var work: Dictionary = WorkCatalog.find(_airport, str(_airport.map["head_start"]))
	gift.picture = WorkCatalog.picture(work)
	gift.title = WorkCatalog.title(str(work["id"]))
	var rivals: PackedStringArray = WorkCatalog.rivals(_airport, work)
	if not rivals.is_empty():
		var words: String = TranslationServer.translate("WORKS_ASK_CHOICE")
		gift.loss = words.format({"others": ", ".join(rivals)})
	return gift
