# gdlint: disable=unused-argument
extends GdUnitTestSuite

## Every part that is for sale anywhere, by hand: a click on its tile, one in the hall, one on the
## part, and then every answer on its label.

const EVENING: int = 4
## So far the hand pulls with a part that is not laid by one click.
const PULLS: Dictionary[PartCatalog.Lay, Vector2i] = {
	PartCatalog.Lay.CLICK: Vector2i.ZERO,
	PartCatalog.Lay.DRAG: Vector2i(3, 0),
	PartCatalog.Lay.RING: Vector2i(7, 5),
	PartCatalog.Lay.CART: Vector2i(8, 0),
}

static var _laid: Dictionary[String, bool] = {}

var _hand: PlayerHand


func before_test() -> void:
	PlayerHand.prepare(create_temp_dir("parts_click"))
	_hand = PlayerHand.new(self)


func after_test() -> void:
	PlayerHand.put_back()


## Whatever an airport sells and no earlier one here has shown.
@warning_ignore("unused_parameter")
func test_the_parts_of_an_airport(
	id: String,
	evening: int,
	work: String,
	test_parameters := [
		["old_harbour", EVENING + 1, "goods_lift"],
		["dune_gate", EVENING, ""],
		["fogmoor", EVENING, "big_eye"],
		["meridian", 1, ""],
	]
) -> void:
	await _hand.sit_down(_build(PlayerHand.night_of(id, evening, 24), work))
	for group: PartGroup in _hand.game.reader.shop.groups:
		for part: PartForSale in group.parts:
			if _laid.has(part.kind):
				continue
			await _take(part.kind)
			assert_str(_hand.game.tool.kind).is_equal(part.kind)
			await _lay(part.kind)
			_laid[part.kind] = true


## Money is no question here, and some parts come with a building work.
func _build(airport: Airport, work: String) -> Airport:
	var rich: Airport = PlayerHand.rich(airport)
	if not work.is_empty():
		assert_str(rich.order({"do": "build", "work": work})).is_empty()
	return rich


func test_nothing_was_left_out() -> void:
	var missing: Array = Array(PartCatalog.kinds()).filter(
		func(kind: String) -> bool: return not _laid.has(kind)
	)
	assert_array(missing).is_empty()


## The tile of the group, and from its drawer the part that is meant.
func _take(kind: String) -> void:
	var case: ToolCase = _hand.game.ui().case
	await _hand.click_on(case.tile_with(kind))
	if _hand.game.tool.kind == kind:
		return
	if not case.drawer.visible:
		await _hand.click_on(case.tile_with(kind))
	await _hand.click_on(case.drawer.tile_of(kind))


func _lay(kind: String) -> void:
	var at: Vector2i = _room_for(kind)
	assert_vector(at).override_failure_message("no room for " + kind).is_not_equal(Floors.NOWHERE)
	var pull: Vector2i = PULLS[PartCatalog.lay_of(kind)]
	if pull == Vector2i.ZERO:
		await _hand.click_field(at)
	else:
		await _hand.drag_fields(at, at + pull)
	var part: Dictionary = _hand.game.airport.sim.part_at(at)
	assert_str(PartCatalog.sold_as(str(part.get("kind", "")))).is_equal(kind)
	_hand.game.tool.put_away()
	await _hand.click_field(at)
	var label: PartLabel = _hand.game.ui().part
	assert_bool(label.visible).override_failure_message("no label for " + kind).is_true()
	await _hand.press_all(label)
	_hand.game.tool.put_away()
	await _hand.frames(2)


## A field where the hand could lay what it holds.
func _room_for(kind: String) -> Vector2i:
	var tool: BuildTool = _hand.game.tool
	var pull: Vector2i = PULLS[PartCatalog.lay_of(kind)]
	for floor: int in _hand.game.airport.floors:
		for y: int in range(2, 40):
			for x: int in range(2, 90):
				var cell: Vector2i = Floors.on(floor, Vector2i(x, y))
				if _is_free(tool, cell, pull):
					return cell
	return Floors.NOWHERE


func _is_free(tool: BuildTool, cell: Vector2i, pull: Vector2i) -> bool:
	if not _hand.game.airport.sim.part_at(cell).is_empty():
		return false
	tool.point_at(cell)
	if pull != Vector2i.ZERO:
		tool.press()
		tool.point_at(cell + pull)
	var is_free: bool = (
		tool.problem.is_empty() and tool.stop.is_empty() and not tool.plan.is_empty()
	)
	if tool.is_dragging:
		tool.cancel()
	return is_free
