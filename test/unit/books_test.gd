extends GdUnitTestSuite

## The books of the reader: contracts, gates, parts and rules, works and the report, each compared
## with the simulation it speaks for.

const DIVERTER: Vector2i = Onboarding.REPAIR_CELL

var _airport: Airport
var _read: AirportReader


func before_test() -> void:
	_airport = Airport.open("puddleton", 7)
	_read = AirportReader.new(_airport)


func _play_a_day() -> void:
	_airport.order({"do": "open_day"})
	while _airport.is_day():
		_airport.run(400)


func _put_diverter() -> void:
	var part: Dictionary = _airport.sim.part_at(DIVERTER)
	var place: Dictionary = {"kind": "diverter", "cell": [DIVERTER.x, DIVERTER.y]}
	place["dir"] = part["dir"]
	var command: Dictionary = {"do": "edit", "remove": [[DIVERTER.x, DIVERTER.y]]}
	command["place"] = [place]
	assert_str(_airport.order(command)).is_empty()


func test_a_letter_says_what_the_contract_says() -> void:
	BotPlayer.prepare(_airport)
	_play_a_day()
	var book: ContractBook = _read.contracts
	assert_bool(book.has_offers()).is_true()
	var letters: Array[Letter] = book.offers()
	assert_int(letters.size()).is_equal(Fields.list(_airport.sim.books(), "offers").size())
	for letter: Letter in letters:
		var contract: Dictionary = _airport.contract(letter.id)
		assert_int(letter.reward).is_equal(Fields.whole(contract, "reward"))
		assert_int(letter.target).is_equal(Fields.whole(contract, "target"))
		assert_int(letter.flights.size()).is_equal(Fields.list(contract, "flights").size())
		assert_int(letter.bags).is_greater(0)
		assert_str(letter.title).is_not_equal(ContractText.title(letter.id))
		assert_str(letter.leaves).contains(":")
	var next: Letter = letters[0]
	assert_str(_airport.order({"do": "sign_contract", "contract": next.id})).is_empty()
	var signed: Array[Letter] = book.signed()
	assert_bool(signed.any(func(one: Letter) -> bool: return one.id == next.id and one.is_new))
	assert_bool(signed[0].is_new).is_false()


func test_a_stamp_buys_parts_of_the_airport() -> void:
	BotPlayer.prepare(_airport)
	_play_a_day()
	var offers: Array[PartOffer] = _read.contracts.unlocks()
	assert_int(offers.size()).is_equal(_airport.sim.unlock_choices().size())
	for offer: PartOffer in offers:
		for kind: String in offer.kinds:
			assert_bool(PartCatalog.kinds().has(kind)).is_true()


func test_every_gate_says_whether_it_can_be_taken() -> void:
	var book: GateBook = _read.gates
	var flight: FlightNow = _read.flights()[0]
	var choices: Array[GateChoice] = book.choices(flight)
	assert_int(choices.size()).is_equal(_airport.stand_count())
	for choice: GateChoice in choices:
		assert_str(choice.words).is_not_empty()
		if choice.state == GateChoice.State.MINE:
			assert_int(choice.gate).is_equal(flight.gate)
			continue
		var order: Dictionary = {"do": "move_flight", "flight": flight.index, "stand": choice.gate}
		assert_bool(choice.can_be_taken()).is_equal(_airport.sim.check(order).is_empty())
	assert_bool(book.shut().has(flight.gate)).is_false()
	var hours: Dictionary[float, String] = book.hours(_read.flights())
	assert_float(hours.keys()[0]).is_less_equal(flight.opens)
	for flight_now: FlightNow in _read.flights():
		assert_float(hours.keys()[-1]).is_greater_equal(flight_now.closes)


func test_a_part_knows_its_rule_and_its_fault() -> void:
	assert_object(_read.parts.at(Vector2i(0, 0))).is_null()
	_put_diverter()
	var part: PartNow = _read.parts.at(DIVERTER)
	assert_str(part.kind).is_equal("diverter")
	assert_bool(part.can_be_removed()).is_true()
	assert_bool(part.can_flip).is_true()
	assert_bool(part.rule.is_blank()).is_true()
	assert_int(part.lead).is_equal(-1)
	assert_str(_read.parts.fault_of(DIVERTER).title).is_not_empty()


func test_every_question_has_answers() -> void:
	var book: PartBook = _read.parts
	var questions: Array[StringName] = book.questions()
	assert_array(questions).contains([SortRule.FLIGHT, SortRule.STATUS])
	for by: StringName in questions:
		var options: Array[RuleOption] = _read.parts.options(by)
		assert_array(options).is_not_empty()
		for option: RuleOption in options:
			assert_str(option.text).is_not_empty()
			assert_bool(SortRule.new().with(option).has(option)).is_true()


func test_a_rule_survives_the_simulation() -> void:
	var options: Array[RuleOption] = _read.parts.options(SortRule.FLIGHT)
	var rule: SortRule = SortRule.new().with(options[0]).with(options[1])
	assert_int(rule.numbers.size()).is_equal(2)
	assert_bool(rule.with(options[1]).has(options[1])).is_false()
	assert_bool(rule.turned_round().except).is_true()
	for by: StringName in SortRule.FIELDS:
		for option: RuleOption in _read.parts.options(by):
			var one: SortRule = SortRule.new().with(option)
			assert_dict(SortRule.read(one.to_fields()).to_fields()).is_equal(one.to_fields())


func test_a_preview_counts_the_bags_of_the_day() -> void:
	_put_diverter()
	var rule: SortRule = SortRule.new().with(_read.parts.options(SortRule.FLIGHT)[0])
	var preview: RulePreview = _read.parts.preview(DIVERTER, rule)
	assert_int(preview.day).is_greater(0)
	assert_int(preview.day).is_less(preview.of_day)
	assert_int(preview.count()).is_equal(preview.leaves.size())
	assert_bool(preview.reads_like(preview)).is_true()
	assert_bool(preview.reads_like(null)).is_false()


func test_works_cost_what_the_simulation_asks() -> void:
	var book: WorksBook = _read.works
	assert_array(book.all()).is_not_empty()
	for work: WorkNow in book.all():
		assert_int(work.short_of).is_equal(maxi(work.cost - _airport.sim.money(), 0))
		assert_bool(work.is_built).is_equal(_airport.sim.has_work(work.id))
		assert_str(book.find(work.id).title).is_equal(work.title)
		assert_object(work.picture).is_not_null()
	var painted: Array[WorkNow] = book.liveries().filter(
		func(work: WorkNow) -> bool: return work.is_painted
	)
	assert_int(painted.size()).is_equal(1)
	assert_int(painted[0].livery).is_equal(0)


func test_the_report_adds_up() -> void:
	_play_a_day()
	var report: DayReport = _read.reports.last_day()
	var bags: int = report.other_bags
	for loss: LossNow in report.losses:
		assert_int(loss.bags).is_greater(0)
		assert_str(loss.title).is_not_empty()
		bags += loss.bags
	assert_int(report.losses.size()).is_greater(0)
	assert_int(bags).is_equal(report.planned - report.delivered)
	assert_int(report.medals.size()).is_equal(3)
	for medal: MedalDay in report.medals:
		assert_int(medal.level).is_between(0, 3)
		assert_bool(medal.next.is_empty()).is_equal(medal.level == 3)


func test_reasons_are_told_again_only_when_they_changed() -> void:
	var one: LateReason = LateReason.new()
	one.bags = 3
	one.title = "Belt"
	var other: LateReason = LateReason.new()
	other.bags = 3
	other.title = "Belt"
	assert_bool(LateReason.read_the_same([one], [other])).is_true()
	other.bags = 4
	assert_bool(LateReason.read_the_same([one], [other])).is_false()
	assert_bool(LateReason.read_the_same([one], [])).is_false()


func test_a_gift_can_be_taken_along() -> void:
	var gift: GiftNow = GiftNow.new()
	gift.kind = "fast_belt"
	gift.title = "Fast belt"
	gift.is_possible = true
	gift.picture = Ui.icon("stamp")
	var page: PackingPage = auto_free(PackingPage.create("small", [gift]))
	add_child(page)
	for frame: int in 20:
		await get_tree().process_frame
	var texts: Array = page.find_children("*", "Label", true, false).map(
		func(label: Label) -> String: return label.text
	)
	assert_array(texts).contains(["Fast belt"])
