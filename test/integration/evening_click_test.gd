# gdlint: disable=unused-argument
extends GdUnitTestSuite

## A night, a day and an evening of every airport by nothing but clicks: every chip and every page
## that comes, and everything on it that can be pressed. What the bots prove below the interface is
## of no use when a click does not get there.

## The first evening on which there is a crossroads, a second unlock or a worry somewhere.
const EVENING: int = 4
## As many as there are parameters below.
const PLACES: int = 8
const CHIPS: PackedStringArray = ["works", "shelf", "shift", "heat", "late", "floors", "show_me"]

var _hand: PlayerHand
var _seen: Dictionary[String, bool] = {}


func before_test() -> void:
	PlayerHand.prepare(create_temp_dir("evening_click"))
	_hand = PlayerHand.new(self)
	_seen.clear()


func after_test() -> void:
	PlayerHand.put_back()


## The places of all airports of the content. A list of names would forget the next one.
@warning_ignore("unused_parameter")
func test_an_evening_by_clicks(
	place: int, test_parameters := [[0], [1], [2], [3], [4], [5], [6], [7]]
) -> void:
	assert_int(Catalog.airports().size()).is_equal(PLACES)
	var id: String = Catalog.airports()[place]
	if not KeyFamilies.has_calendar(id):
		return
	await _hand.sit_down(PlayerHand.night_of(id, EVENING, 3))
	await _press_the_chips()
	await _live_the_day()
	await _read_the_evening()
	assert_array(_seen.keys()).contains(["WorksPage", "ShelfPage", "ReportPage", "ContractPage"])
	if _hand.game.port.read.shift.is_there():
		assert_bool(_seen.has("ShiftPage")).is_true()


func _press_the_chips() -> void:
	for name: String in CHIPS:
		var chip: Button = _hand.game.ui().chips.chip(name)
		if chip == null or not chip.is_visible_in_tree() or chip.disabled:
			continue
		await _hand.click_on(chip)
		await _hand.frames(6)
		await _read_all()


## Whoever rings gets the first answer that can be paid.
func _live_the_day() -> void:
	BotPlayer.prepare(_hand.game.airport)
	await _hand.click_on(_hand.game.ui().open_button())
	await _read_all()
	assert_bool(_hand.game.airport.is_day()).is_true()
	while _hand.game.airport.is_day():
		_hand.game.airport.run(20)
		_hand.game.reader.look_at_all()
		await _hand.frames(1)
		if _hand.game.ui().call.visible:
			await _answer()


func _answer() -> void:
	for place: int in 3:
		var button: Button = _hand.game.ui().call.answer_button(place)
		if button != null and not button.disabled:
			await _hand.frames(2)
			await _hand.click_on(button)
			_seen["CallCard"] = true
			return


func _read_the_evening() -> void:
	await _hand.frames(20)
	await _read_all()


func _read_all() -> void:
	for title: String in await _hand.read_all():
		_seen[title] = true
