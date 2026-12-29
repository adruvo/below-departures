# gdlint: disable=unused-argument
extends GdUnitTestSuite

## What comes once in an airport, by clicks: what is brought along, the first letters, a stamp for
## parts, a piece of land, a kept machine, and the card for the next airport.

const EVENINGS_AT_MOST: int = 12

var _hand: PlayerHand


func before_test() -> void:
	PlayerHand.prepare(create_temp_dir("arrival_click"))
	_hand = PlayerHand.new(self)


func after_test() -> void:
	PlayerHand.put_back()


## The places of all airports of the content but the first one.
@warning_ignore("unused_parameter")
func test_an_airport_begins_by_clicks(
	place: int, test_parameters := [[1], [2], [3], [4], [5], [6], [7]]
) -> void:
	var id: String = Catalog.airports()[place]
	var last: String = Catalog.airports()[place - 1]
	Career.keep(PlayerHand.finished(Airport.open(last, 1)))
	await _hand.sit_down(Airport.open(id, 1), false)
	var seen: PackedStringArray = await _hand.read_all()
	assert_array(Array(seen)).contains(["PackingPage"])
	assert_bool(seen.has("ContractPage")).is_equal(KeyFamilies.has_calendar(id))
	var taken: Array = Fields.list(_hand.game.airport.sim.books(), "gifts")
	assert_int(taken.size()).is_greater(0)


## A click on a piece of land asks, and the answer buys it.
@warning_ignore("unused_parameter")
func test_land_is_bought_by_clicks(
	place: int, test_parameters := [[0], [1], [2], [3], [4], [5], [6], [7]]
) -> void:
	var id: String = Catalog.airports()[place]
	await _hand.sit_down(PlayerHand.rich(Airport.open(id, 1)))
	var cell: Vector2i = _land_for_sale()
	if cell == Floors.NOWHERE:
		return
	await _hand.click_field(cell)
	var dialog: ConfirmDialog = await _hand.page() as ConfirmDialog
	assert_object(dialog).is_not_null()
	if dialog != null:
		await _hand.click_on(dialog.first)
		assert_int(Land.for_sale(_hand.game.airport, cell)).is_equal(-1)


func _land_for_sale() -> Vector2i:
	for y: int in 60:
		for x: int in 120:
			var cell: Vector2i = Vector2i(x, y)
			if Land.for_sale(_hand.game.airport, cell) >= 0:
				return cell
	return Floors.NOWHERE


## A stamp for a group of parts: the page after the letters, and the part lies in the case.
@warning_ignore("unused_parameter")
func test_a_stamp_is_spent_by_clicks(
	id: String, test_parameters := [["puddleton"], ["costa_mirage"], ["dune_gate"]]
) -> void:
	var airport: Airport = Airport.open(id, 1)
	var evening: int = 1
	while evening < EVENINGS_AT_MOST and not _has_stamp(airport):
		evening += 1
		PlayerHand.play_on(airport, evening)
	assert_bool(_has_stamp(airport)).is_true()
	await _hand.sit_down(airport)
	var before: int = _stamps(_hand.game.airport)
	await _hand.click_on(_hand.game.ui().contracts_button())
	assert_array(Array(await _hand.read_all())).contains(["UnlockPage"])
	assert_int(_stamps(_hand.game.airport)).is_less(before)


static func _has_stamp(airport: Airport) -> bool:
	return _stamps(airport) > 0 and not airport.sim.unlock_choices().is_empty()


static func _stamps(airport: Airport) -> int:
	return Fields.whole(airport.sim.books(), "stamps")
