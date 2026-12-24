class_name ContractBook
extends RefCounted
## The contracts of an airport: what is offered tonight and what was signed.

var _airport: Airport
var _board: FlightBoard


func _init(airport: Airport, board: FlightBoard) -> void:
	_airport = airport
	_board = board


func has_offers() -> bool:
	return not Fields.list(_airport.sim.books(), "offers").is_empty()


func offers() -> Array[Letter]:
	var letters: Array[Letter] = []
	for id: String in Fields.list(_airport.sim.books(), "offers"):
		letters.append(_letter(id))
	return letters


func signed() -> Array[Letter]:
	var letters: Array[Letter] = []
	var books: Dictionary = _airport.sim.books()
	var judged: Array = Fields.list(Fields.group(books, "report"), "contracts").map(
		func(fields: Dictionary) -> String: return str(fields["contract"])
	)
	for fields: Dictionary in Fields.list(books, "signed"):
		var letter: Letter = _letter(str(fields["contract"]))
		letter.is_new = not judged.has(letter.id)
		letter.is_met = Fields.flag(fields, "met")
		letters.append(letter)
	return letters


## Parts that a stamp buys tonight.
func unlocks() -> Array[PartOffer]:
	var offers_now: Array[PartOffer] = []
	var groups: Array = Fields.list(_airport.map, "unlocks")
	for group: int in _airport.sim.unlock_choices():
		var offer: PartOffer = PartOffer.new()
		offer.group = group
		var sold: Dictionary = groups[group]
		offer.kinds = PackedStringArray(Fields.list(sold, "parts"))
		offers_now.append(offer)
	return offers_now


## Stamps the airport is meant to earn.
func goal() -> int:
	return Fields.whole(_airport.map, "goal")


## Percent the world has grown by, less than nothing while it does not, and the bags of the best
## day.
func growth() -> Vector2i:
	var books: Dictionary = _airport.sim.books()
	if not Fields.flag(books, "endless"):
		return Vector2i(-1, 0)
	return Vector2i(Fields.whole(books, "growth"), Fields.whole(books, "record"))


func _letter(id: String) -> Letter:
	var contract: Dictionary = _airport.contract(id)
	var airline: Dictionary = _airport.airlines[contract["airline"]]
	var letter: Letter = Letter.new()
	letter.id = id
	letter.title = _tr(ContractText.title(id))
	letter.story = _tr(ContractText.story(id))
	letter.airline = airline["name"]
	letter.color = Color(str(airline["color"]))
	letter.ink = FlightColors.ink_on(letter.color)
	letter.catches = ContractText.needs(_airport, contract)
	letter.reward = Fields.whole(contract, "reward")
	letter.target = Fields.whole(contract, "target")
	letter.stamps = Fields.whole(contract, "stamps")
	var times: PackedStringArray = []
	var halls: PackedStringArray = []
	for code: String in Fields.list(contract, "flights"):
		var index: int = _airport.flight_index(code)
		var definition: Dictionary = _airport.flight_defs[index]
		letter.flights.append(_board.any_flight(index))
		letter.bags += Halls.bags_of(_airport, index)
		times.append(_airport.clock_text(Fields.number(definition, "close")))
		var hall: String = Halls.of_flight(_airport, index)
		if not halls.has(hall):
			halls.append(hall)
	letter.symbol = letter.flights[0].symbol
	letter.leaves = ", ".join(times)
	letter.halls = ", ".join(halls)
	return letter


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
