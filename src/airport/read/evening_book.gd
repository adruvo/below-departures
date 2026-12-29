class_name EveningBook
extends RefCounted
## The card of tonight and the wishes of today, or of tomorrow while it is night. An airport
## without a calendar has neither.

var wishes: Array[WishNow] = []

var _airport: Airport
var _board: FlightBoard


func _init(airport: Airport, board: FlightBoard) -> void:
	_airport = airport
	_board = board


## Null where no calendar tells what comes tonight.
func tonight() -> EveningNow:
	var fields: Dictionary = _airport.sim.evening()
	if fields.is_empty():
		return null
	var evening: EveningNow = EveningNow.new()
	evening.is_quiet = Fields.flag(fields, "is_quiet")
	for contract: String in Fields.list(fields, "left"):
		evening.left.append(_tr(ContractText.title(contract)))
	evening.gave_up = _gave_up()
	evening.parts = PackedStringArray(Fields.list(fields, "parts"))
	evening.flying = _board.flights.duplicate()
	evening.guests = PackedStringArray(Fields.list(fields, "guests"))
	var card: String = fields["card"]
	if evening.is_quiet:
		card = "quiet"
	elif card.is_empty():
		card = "last_letters"
	evening.title = _tr("EVENING_" + card.to_upper())
	evening.story = _tr("EVENING_%s_TEXT" % card.to_upper())
	for thing: Dictionary in _airport.sim.keepsakes():
		if thing["airport"] == _airport.id and thing["card"] == card and not thing["is_found"]:
			evening.rumour = _tr("KEEPSAKE_%s_HINT" % str(thing["id"]).to_upper())
	return evening


func _gave_up() -> PackedStringArray:
	var gone: PackedStringArray = []
	var books: Dictionary = _airport.sim.books()
	if not books.get("report") is Dictionary:
		return gone
	var signed: Array = Fields.list(books, "signed").map(
		func(contract: Dictionary) -> String: return contract["contract"]
	)
	for line: Dictionary in Fields.list(Fields.group(books, "report"), "contracts"):
		var is_over: bool = Fields.whole(line, "days_left") == 0
		if is_over and not signed.has(str(line["contract"])):
			gone.append(_tr(ContractText.title(str(line["contract"]))))
	return gone


## Whether one of the building works is to be chosen tonight, for the first time.
func is_works_evening() -> bool:
	var fields: Dictionary = _airport.sim.evening()
	return not fields.is_empty() and Fields.flag(fields, "is_works_evening")


## Reads the wishes of the day again. True when something else is to be shown.
func look() -> bool:
	var found: Array[WishNow] = []
	for fields: Dictionary in _airport.sim.wishes():
		var wish: WishNow = _wish(fields)
		if not _airport.is_day():
			# Nothing has flown yet: what counts tonight is what they want and where.
			wish.count = ""
			wish.slip = wish.rule
			wish.cell = marked_middle(Fields.group(fields, "wish"))
		found.append(wish)
	var is_same: bool = found.size() == wishes.size()
	for place: int in found.size():
		is_same = is_same and found[place].reads_like(wishes[place])
	wishes = found
	return not is_same


## The middle of the floor that has to stay empty.
static func marked_middle(wish: Dictionary) -> Vector2i:
	if not wish.has("strip"):
		return Floors.NOWHERE
	var strip: Rect2i = Rect2i(Fields.area(Fields.list(wish, "strip")))
	return strip.position + strip.size / 2


## What became of the wish of a contract, null when it had none. `verdict` is a
## sim::wish::WishReport.
func verdict_on(contract: String, verdict: Dictionary) -> WishNow:
	var definition: Dictionary = _airport.contract(contract)
	if verdict.is_empty() or not definition.has("wish"):
		return null
	var fields: Dictionary = verdict.duplicate()
	fields["contract"] = contract
	fields["wish"] = definition["wish"]
	return _wish(fields)


func _wish(fields: Dictionary) -> WishNow:
	var contract: String = fields["contract"]
	var wish: Dictionary = Fields.group(fields, "wish")
	var made: WishNow = WishNow.new()
	made.title = WishText.title(wish)
	made.rule = WishText.rule(_airport, contract, wish)
	made.count = WishText.count(wish, Fields.whole(fields, "kept"), Fields.whole(fields, "of"))
	for code: String in Fields.list(_airport.contract(contract), "flights"):
		made.flights.append(_board.any_flight(_airport.flight_index(code)))
	match str(fields.get("outcome", "")):
		"kept":
			made.state = WishNow.State.KEPT
		"too_few":
			made.state = WishNow.State.TOO_FEW
	var first: Variant = fields.get("first")
	if first is Dictionary:
		var breach: Dictionary = first
		made.state = WishNow.State.BROKEN
		made.slip = WishText.slip(_airport, breach)
		made.cell = Fields.cell(breach)
	return made


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
