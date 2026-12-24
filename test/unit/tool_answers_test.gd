extends GdUnitTestSuite
## No click and no drag goes without an answer: something is built, or a sentence says why not.

const EMPTY: Vector2i = Vector2i(20, 8)
const BELT: Vector2i = Vector2i(10, 5)
const READER: Vector2i = Vector2i(5, 5)
const CHUTE: Vector2i = Vector2i(8, 0)
const PILLAR: Vector2i = Vector2i(12, 10)
const FOREIGN: Vector2i = Vector2i(34, 6)

var _airport: Airport
var _tool: BuildTool
var _answers: PackedStringArray = PackedStringArray()


func before_test() -> void:
	_airport = _with_everything()
	_tool = auto_free(BuildTool.new(_airport))
	_answers.clear()
	_tool.refused.connect(
		func(problem: String) -> void: _answers.append("ERROR_" + problem.to_upper())
	)
	_tool.built.connect(func(_parts: Array, _money: int) -> void: _answers.append("built"))
	_tool.removed.connect(func(_count: int, _money: int) -> void: _answers.append("removed"))
	_tool.copied.connect(func(_parts: Array) -> void: _answers.append("copied"))


## A purse that never ends and every part that exists, on the first airport.
func _with_everything() -> Airport:
	var saved: String = Airport.open("puddleton", 1).sim.save_text()
	saved = RegEx.create_from_string('"money":\\d+').sub(saved, '"money":900000')
	var kinds: PackedStringArray = PartCatalog.kinds()
	kinds.append("cart_end")
	var parts: String = '"parts":["%s"]' % '","'.join(kinds)
	saved = RegEx.create_from_string('"parts":\\["[^\\]]*\\]').sub(saved, parts)
	return Airport.open("puddleton", 1, saved)


func test_every_tool_answers_a_click_on_every_kind_of_field() -> void:
	for cell: Vector2i in [EMPTY, BELT, READER, CHUTE, PILLAR, FOREIGN]:
		for kind: String in PartCatalog.kinds():
			_tool.take_part(kind)
			_assert_answers("%s at %s" % [kind, cell], cell, cell)
		_tool.take_eraser()
		_assert_answers("eraser at %s" % cell, cell, cell)
		_tool.take_copier()
		_assert_answers("copier at %s" % cell, cell, cell)


func test_every_tool_answers_a_drag_into_every_kind_of_field() -> void:
	for cell: Vector2i in [EMPTY, BELT, READER, CHUTE, PILLAR, FOREIGN]:
		for kind: String in ["belt", "sorter_track", "cart_start"]:
			for start: Vector2i in [Vector2i(18, 7), BELT, READER, PILLAR, FOREIGN]:
				_tool.take_part(kind)
				_assert_answers("%s from %s to %s" % [kind, start, cell], start, cell)


func _assert_answers(what: String, from: Vector2i, to: Vector2i) -> void:
	_answers.clear()
	_tool.point_at(from)
	_tool.press()
	_tool.point_at(to)
	_tool.release()
	assert_array(_answers).override_failure_message(what + " says nothing").is_not_empty()
	for answer: String in _answers:
		if answer.begins_with("ERROR_"):
			assert_str(tr(answer)).override_failure_message(what + ": " + answer).is_not_equal(
				answer
			)
	if _answers.has("built") or _answers.has("removed"):
		_tool.undo()
	_tool.point_at(BuildTool.NOWHERE)


func test_a_diverter_is_told_who_leaves_there() -> void:
	var told: Array = []
	_tool.rules_filled.connect(func(parts: Array) -> void: told.append_array(parts))
	_tool.take_part("diverter")
	_tool.point_at(Vector2i(8, 5))
	_tool.press()
	assert_array(told).has_size(1)
	var rule: Dictionary = RuleText.rule_of(_airport.sim.part_at(Vector2i(8, 5)))
	assert_str(str(rule["by"])).is_equal("flight")
	assert_array(Fields.list(rule, "flights")).is_equal([0])
	assert_str(_tool.kind).is_equal("diverter")


func test_the_first_lesson_lets_the_player_say_it() -> void:
	_tool.fills_rules = false
	_tool.take_part("diverter")
	_tool.point_at(Vector2i(8, 5))
	_tool.press()
	var rule: Dictionary = RuleText.rule_of(_airport.sim.part_at(Vector2i(8, 5)))
	assert_str(str(rule.get("by", "none"))).is_equal("none")


func test_a_snake_is_laid_in_one_drag() -> void:
	_tool.take_part("belt")
	_tool.point_at(Vector2i(2, 7))
	_tool.press()
	for corner: Vector2i in [Vector2i(20, 7), Vector2i(20, 9), Vector2i(4, 9), Vector2i(4, 11)]:
		_tool.point_at(corner)
	_tool.release()
	for cell: Vector2i in [Vector2i(12, 7), Vector2i(20, 8), Vector2i(10, 9), Vector2i(4, 11)]:
		assert_str(str(_airport.sim.part_at(cell).get("kind", ""))).is_equal("belt")


func test_a_side_that_was_chosen_by_hand_stays() -> void:
	_tool.take_part("diverter")
	_tool.point_at(Vector2i(8, 5))
	var before: bool = _tool.plan[0]["mirror"]
	_tool.flip()
	assert_bool(_tool.plan[0]["mirror"]).is_equal(not before)
	_tool.point_at(Vector2i(9, 5))
	_tool.point_at(Vector2i(8, 5))
	assert_bool(_tool.plan[0]["mirror"]).is_equal(not before)


func test_belts_that_would_turn_are_marked_before_they_do() -> void:
	_tool.take_part("belt")
	_tool.point_at(Vector2i(6, 8))
	_tool.press()
	_tool.point_at(Vector2i(6, 5))
	_tool.point_at(Vector2i(2, 5))
	assert_array(_tool.turns).is_not_empty()
	_tool.cancel()
	assert_array(_tool.turns).is_empty()
