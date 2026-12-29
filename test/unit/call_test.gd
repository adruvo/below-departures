extends GdUnitTestSuite

## Somebody rings in the middle of a day: the card says it, an answer ends it, and silence as well.

const LETTERS: PackedStringArray = [
	"A quiet evening.",
	"A quiet evening. One sled dog has not flown. It lies on the warm grate and is a crate.",
	"A quiet evening. The hall is so dark that one can see the stars through the roof.",
]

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
	# The bag with the ribbon was announced, the call was not.
	var is_known: Callable = func(worry: WorryNow) -> bool:
		return worry.kind == WorryNow.Kind.ANNOUNCED
	assert_int(_port.read.worries.list.filter(is_known).size()).is_equal(1)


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


func test_the_key_for_trouble_goes_to_one_of_them() -> void:
	var note: TroubleNoteCard = auto_free(TroubleNoteCard.new())
	add_child(note)
	_run_to(Caller.RINGS_AT + 2)
	var worry: WorryNow = WorryNow.new()
	worry.cell = Vector2i.ONE
	_port.read.worries.worst = worry
	note.set_up(_port)
	assert_bool(note._key.visible).is_false()
	_port.orders.decide(Caller.ID, "wait")
	_port.read.calls.look(0)
	_port.read.changed.emit(AirportReader.CALLS)
	assert_bool(note._key.visible).is_true()


## A letter lies whole on the card, with all of its answers, where the card hangs in the game.
func test_every_answer_lies_on_the_card() -> void:
	_run_to(Caller.RINGS_AT + 2)
	var side: FitBox = auto_free(FitBox.new())
	add_child(side)
	side.align = Vector2(1.0, 0.0)
	side.size = Vector2(760, 800)
	var panels: VBoxContainer = Ui.column(side, 12)
	var card: CallCard = CallCard.new()
	card.size_flags_horizontal = Control.SIZE_SHRINK_END
	panels.add_child(card)
	card.set_up(_port)
	var call: CallNow = _port.read.calls.now
	call.until = INF
	for words: String in LETTERS:
		call.words = words
		call.answers[0].words = "Drive it to its team. They have been counting to ten all day."
		call.answers[1].words = "Leave it there. It is a good crate."
		_port.read.changed.emit(AirportReader.CALLS)
		for frame: int in 4:
			await get_tree().process_frame
		var paper: Rect2 = card.get_global_rect()
		var last: Rect2 = card.answer_button(call.answers.size() - 1).get_global_rect()
		assert_float(last.end.y).override_failure_message(words).is_less(paper.end.y)
