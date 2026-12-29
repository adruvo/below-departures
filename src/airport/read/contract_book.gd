class_name ContractBook
extends RefCounted
## The contracts of an airport: what is offered tonight and what was signed.

## Ways to begin a second letter.
const VOICES: int = 4

var _airport: Airport
var _board: FlightBoard


func _init(airport: Airport, board: FlightBoard) -> void:
	_airport = airport
	_board = board


func has_offers() -> bool:
	return not Fields.list(_airport.sim.books(), "offers").is_empty()


## One letter for each contract, or two where two people want it.
func offers() -> Array[Letter]:
	var letters: Array[Letter] = []
	for id: String in Fields.list(_airport.sim.books(), "offers"):
		var offer: Dictionary = _airport.sim.offer(id)
		var people: Array = Fields.list(offer, "people")
		if people.is_empty():
			letters.append(_letter(id))
		for person: Dictionary in people:
			letters.append(_letter_of(id, person))
		for letter: Letter in letters:
			if letter.id == id:
				_note(letter, offer)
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
		if letter.full_days > 0:
			letter.full_days = maxi(letter.full_days - Fields.whole(fields, "good"), 0)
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
		offer.rate = RateText.of_kind(_airport, offer.kinds[0])
		offers_now.append(offer)
	return offers_now


## What the town gives for a stamp tonight, 0 when it takes none.
func stamp_price() -> int:
	return _airport.sim.stamp_price()


## Stamps the airport is meant to earn.
func goal() -> int:
	return Fields.whole(_airport.map, "goal")


## Whether a contract that was on target once goes on counting, as it does with a calendar.
func counts_once() -> bool:
	return not _airport.sim.evening().is_empty()


## Percent the world has grown by, less than nothing while it does not, and the bags of the best
## day.
func growth() -> Vector2i:
	var books: Dictionary = _airport.sim.books()
	if not Fields.flag(books, "endless"):
		return Vector2i(-1, 0)
	return Vector2i(Fields.whole(books, "growth"), Fields.whole(books, "record"))


## The letter of one of two people who want the slot, with their wish and their hours.
func _letter_of(id: String, person: Dictionary) -> Letter:
	var letter: Letter = _letter(id, Fields.list(person, "flights"))
	letter.person_id = person["id"]
	_introduce(letter, letter.person_id)
	letter.story = ""
	_add_wish(letter, Fields.group(person, "wish"))
	return letter


func _introduce(letter: Letter, person: String) -> void:
	letter.person = PeopleText.title(person)
	if not letter.person.is_empty():
		letter.says = PeopleText.says(person)
		letter.picture = PeopleText.picture(_airport, person)


func _add_wish(letter: Letter, wish: Dictionary) -> void:
	letter.wish = WishText.title(wish)
	letter.wish_rule = WishText.rule(_airport, letter.id, wish)


func _note(letter: Letter, offer: Dictionary) -> void:
	var outlook: Dictionary = _airport.sim.outlook(letter.id, letter.person_id)
	if outlook.has("beds"):
		letter.catches.erase(_tr("NEED_PET_CRATE"))
	letter.catches.append_array(OutlookText.lines(_airport, outlook))
	if Fields.whole(offer, "letters") > 1:
		letter.story = _story_of_return(letter, offer)
	for other: String in Fields.list(offer, "leaving"):
		var words: Dictionary = {"contract": _tr(ContractText.title(other))}
		letter.notes.append(_tr("EVENING_MAKES_ROOM").format(words))


## Whoever asks again remembers the last time, and tells why the wish is another one.
func _story_of_return(letter: Letter, offer: Dictionary) -> String:
	var letters: int = Fields.whole(offer, "letters")
	var has_flown: bool = offer.get("percent") != null
	var key: String = "LETTER_THIRD_" if letters > 2 else "LETTER_BACK_"
	key += "PERCENT" if has_flown else "NO"
	if Fields.flag(offer, "was_content") and letters == 2:
		key = "LETTER_BACK_CONTENT"
	if letters == 2:
		key += _voice_of(letter.id)
	var words: Dictionary = {"letters": letters, "percent": offer.get("percent")}
	var story: PackedStringArray = [_tr(key).format(words)]
	if letter.person_id.is_empty():
		story.append(_tr(again_key(letter.id, offer.get("turn"))))
	return " ".join(story)


## Why somebody writes again, `turn` as in sim::evening::diary::Turn.
static func again_key(id: String, turn: Variant) -> String:
	if turn == "plain":
		return "LETTER_AGAIN_PLAIN"
	return "LETTER_AGAIN_" + id.to_upper() + ("_OTHER" if turn == "other" else "")


## Not everybody says it in the same words: the ending of the text that this one uses.
func _voice_of(id: String) -> String:
	var place: int = 0
	for contract: Dictionary in Fields.list(_airport.map, "contracts"):
		if contract["id"] == id:
			break
		place += 1
	var voice: int = place % VOICES
	return "" if voice == 0 else "_%d" % (voice + 1)


## `flights` as they fly for this letter, or as they are known.
func _letter(id: String, hours: Array = []) -> Letter:
	var contract: Dictionary = _airport.contract(id)
	var airline: Dictionary = _airport.airlines[contract["airline"]]
	var flights: Array = ContractText.flights_of(_airport, contract) if hours.is_empty() else hours
	var letter: Letter = Letter.new()
	letter.id = id
	letter.title = _tr(ContractText.title(id))
	letter.story = _tr(ContractText.story(id))
	letter.airline = airline["name"]
	letter.color = Color(str(airline["color"]))
	letter.ink = FlightColors.ink_on(letter.color)
	letter.catches = ContractText.needs(_airport, flights)
	_introduce(letter, str(contract["airline"]))
	if contract.has("wish"):
		_add_wish(letter, Fields.group(contract, "wish"))
	var evening: Dictionary = _airport.sim.evening()
	letter.full_days = Fields.whole(evening, "full_days") if evening.has("full_days") else 0
	letter.reward = Fields.whole(contract, "reward")
	letter.target = Fields.whole(contract, "target")
	letter.stamps = Fields.whole(contract, "stamps")
	var times: PackedStringArray = []
	var halls: PackedStringArray = []
	for definition: Dictionary in flights:
		var index: int = _airport.flight_index(str(definition["code"]))
		letter.flights.append(_board.any_flight(index))
		letter.bags += Halls.bags_in(definition)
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
