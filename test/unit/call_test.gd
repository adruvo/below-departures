extends GdUnitTestSuite

## Somebody rings in the middle of a day: the card says it, an answer ends it, and silence as well.

var _airport: Airport
var _port: Port


func before_test() -> void:
	_airport = Caller.airport()
	_port = Port.new(_airport)


func _run_to(second: int) -> void:
	if not _airport.is_day():
		_airport.order({"do": "open_day"})
	while _airport.now() < second:
		_airport.run(10)
	_port.read.look_at_all()


func _card() -> CallCard:
	var card: CallCard = auto_free(CallCard.new())
	add_child(card)
	card.set_up(_port)
	return card


func test_nobody_knows_of_a_call_before_it_rings() -> void:
	_run_to(Caller.RINGS_AT - 5)
	assert_object(_port.read.calls.now).is_null()
	assert_bool(_card().visible).is_false()


func test_a_call_has_answers_with_a_price() -> void:
	_run_to(Caller.RINGS_AT + 2)
	var book: CallBook = _port.read.calls
	var call: CallNow = book.now
	assert_str(call.id).is_equal(Caller.ID)
	assert_bool(call.is_page()).is_false()
	assert_float(call.until).is_equal(Caller.RINGS_AT + 15.0)
	var prices: Array = call.answers.map(func(answer: AnswerNow) -> int: return answer.price)
	assert_array(prices).is_equal([0, 100, 99999])
	assert_bool(call.answers[1].is_affordable).is_true()
	assert_bool(call.answers[2].is_affordable).is_false()
	for worry: WorryNow in _port.read.worries.list:
		assert_int(worry.kind).is_not_equal(WorryNow.Kind.ANNOUNCED)


func test_an_answer_ends_the_call() -> void:
	_run_to(Caller.RINGS_AT + 2)
	var card: CallCard = _card()
	assert_bool(card.visible).is_true()
	card.pick_up()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(card.answer_button(0))
	assert_bool(card.answer_button(2).disabled).is_true()
	var money: int = _airport.sim.money()
	card.answer_button(1).pressed.emit()
	assert_int(_airport.sim.money()).is_equal(money - 100)
	_port.read.look_at_all()
	assert_bool(card.visible).is_false()
	assert_str(String(_port.orders.decide(Caller.ID, "wait"))).is_equal("not_now")


func test_who_is_not_answered_hangs_up() -> void:
	_run_to(Caller.RINGS_AT + 2)
	var card: CallCard = _card()
	_run_to(Caller.RINGS_AT + 16)
	assert_bool(card.visible).is_false()
	assert_object(_port.read.calls.now).is_null()
