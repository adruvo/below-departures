# gdlint: disable=unused-argument
extends GdUnitTestSuite

## The tools that are no parts, by mouse alone: a machine is copied, kept, taken from the shelf of
## machines and laid somewhere else, what stands too much is removed, and everything can be taken
## back.

var _hand: PlayerHand


func before_test() -> void:
	PlayerHand.prepare(create_temp_dir("machine_click"))
	_hand = PlayerHand.new(self)


func after_test() -> void:
	PlayerHand.put_back()


## The places of all airports of the content.
@warning_ignore("unused_parameter")
func test_a_machine_is_copied_kept_and_laid_again(
	place: int, test_parameters := [[0], [1], [2], [3], [4], [5]]
) -> void:
	var id: String = Catalog.airports()[place]
	await _hand.sit_down(PlayerHand.rich(PlayerHand.night_of(id, 3)))
	var area: Rect2i = _busy_area()
	var chips: ChipRow = _hand.game.ui().chips
	await _hand.click_on(chips.chip("copy"))
	await _hand.drag_fields(area.position, area.end - Vector2i.ONE)
	assert_int(_hand.game.tool.mode).is_equal(BuildTool.Mode.PASTE)
	_hand.game.tool.put_away()
	await _hand.click_on(chips.chip("blueprint"))
	await _press("BLUEPRINTS_KEEP")
	assert_int(SaveProfile.blueprints(Save.data).size()).is_equal(1)
	await _hand.click_on(_line())
	assert_int(_hand.game.tool.mode).is_equal(BuildTool.Mode.PASTE)
	var before: int = _parts()
	var at: Vector2i = _room()
	assert_vector(at).is_not_equal(Floors.NOWHERE)
	await _hand.click_field(at)
	var after: int = _parts()
	assert_int(after).is_greater(before)
	_hand.game.tool.put_away()
	await _hand.click_on(chips.chip("undo"))
	assert_int(_parts()).is_equal(before)
	# The chips hear of a new machine a few frames later.
	await _hand.frames(12)
	await _hand.click_on(chips.chip("redo"))
	assert_int(_parts()).is_equal(after)
	await _hand.click_on(chips.chip("erase"))
	await _hand.drag_fields(at - Vector2i(3, 3), at + Vector2i(3, 3))
	assert_int(_parts()).is_less(after)


func _parts() -> int:
	return _hand.game.airport.sim.parts_in(Rect2i(0, 0, 200, 100)).size()


## Where the most parts of the ground floor stand.
func _busy_area() -> Rect2i:
	var best: Rect2i
	var most: int = 0
	for y: int in range(3, 30, 2):
		for x: int in range(2, 60, 2):
			var area: Rect2i = Rect2i(x, y, 6, 5)
			var count: int = _hand.game.airport.sim.parts_in(area).size()
			if count > most:
				most = count
				best = area
	return best


func _room() -> Vector2i:
	var tool: BuildTool = _hand.game.tool
	for y: int in range(5, 40):
		for x: int in range(5, 80):
			tool.point_at(Vector2i(x, y))
			if tool.problem.is_empty() and tool.cost > 0 and _is_empty_below(tool.plan):
				return Vector2i(x, y)
	return Floors.NOWHERE


func _is_empty_below(plan: Array) -> bool:
	return plan.all(
		func(part: Dictionary) -> bool:
			return _hand.game.airport.sim.part_at(Fields.cell(part)).is_empty()
	)


func _press(text: String) -> void:
	for button: Button in _hand.game.ui().blueprints.find_children("*", "Button", true, false):
		if button.text == text:
			await _hand.click_on(button)
			return
	fail("no button " + text)


## The line of the only kept machine.
func _line() -> Button:
	for button: Button in _hand.game.ui().blueprints.find_children("*", "Button", true, false):
		if button.get_child_count() > 0 and button.get_child(0) is PlanPicture:
			return button
	return null
