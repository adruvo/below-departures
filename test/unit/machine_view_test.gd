extends GdUnitTestSuite

## An arm that swings changes one number of one part, whatever the machine was before.

const EVENT: int = MachineView.CUSTOM_OFFSET + MachineView.CUSTOM_EVENT
const EVERYWHERE: Rect2 = Rect2(-100.0, -100.0, 400.0, 400.0)
## No other number of a part looks like this.
const NOW: float = 1234.5

var _airport: Airport
var _view: MachineView


func before_test() -> void:
	_airport = Airport.open("puddleton", 1)
	BotPlayer.prepare(_airport)
	_view = MachineView.new()
	add_child(_view)
	auto_free(_view)
	_view.rebuild(_airport.sim)


## How many parts moved at `time`, in what the MultiMeshes show.
func _moved(time: float) -> int:
	var count: int = 0
	for node: MultiMeshInstance3D in _view.get_children():
		var numbers: PackedFloat32Array = node.multimesh.buffer
		for at: int in range(EVENT, numbers.size(), MachineView.STRIDE):
			if is_equal_approx(numbers[at], time):
				count += 1
	return count


func _reader() -> Vector2i:
	for index: int in _airport.size.x * _airport.size.y:
		var cell: Vector2i = Vector2i(index % _airport.size.x, index / _airport.size.x)
		if _airport.sim.part_at(cell).get("kind") == "reader":
			return cell
	return Vector2i(-1, -1)


func test_one_reaction_moves_one_part() -> void:
	var cell: Vector2i = _reader()
	assert_int(_moved(NOW)).is_equal(0)
	_view.react([cell.x, cell.y, MachineView.READ], NOW, EVERYWHERE)
	assert_int(_moved(NOW)).is_equal(1)


func test_nothing_moves_where_nobody_looks() -> void:
	var cell: Vector2i = _reader()
	_view.react([cell.x, cell.y, MachineView.READ], NOW, Rect2(200.0, 200.0, 10.0, 10.0))
	assert_int(_moved(NOW)).is_equal(0)


func test_a_new_machine_keeps_the_swing_that_is_under_way() -> void:
	var cell: Vector2i = _reader()
	_view.react([cell.x, cell.y, MachineView.READ], NOW, EVERYWHERE)
	_view.rebuild(_airport.sim)
	assert_int(_moved(NOW)).is_equal(1)


## Two belts side by side and a sign between them that waits for a full way ahead.
func test_the_pointer_turns_while_the_way_ahead_is_full() -> void:
	_airport = Airport.open("old_harbour", 1)
	var sign: Dictionary = {
		"kind": "diverter",
		"cell": [12, 12],
		"dir": "east",
		"config": {"rule": {"by": "none", "full": true}}
	}
	var error: String = _airport.order({"do": "edit", "place": [sign]})
	assert_str(error).is_empty()
	_view.rebuild(_airport.sim)
	assert_int(_aside()).is_equal(0)
	_view.react([12, 12, MachineView.WAY_FULL], NOW, EVERYWHERE)
	_view.turn_pointers(1.0)
	assert_int(_aside()).is_equal(1)
	_view.react([12, 12, MachineView.WAY_CLEAR], NOW, EVERYWHERE)
	_view.turn_pointers(1.0)
	assert_int(_aside()).is_equal(0)


func test_the_pole_of_a_bar_stands_up_when_it_opens() -> void:
	_airport = Airport.open("meridian", 1)
	var bar: Dictionary = {"kind": "hold_bar", "cell": [12, 6], "dir": "east"}
	assert_str(_airport.order({"do": "edit", "place": [bar]})).is_empty()
	_view.rebuild(_airport.sim)
	var before: int = _aside()
	_view.react([12, 6, MachineView.BAR_UP], NOW, EVERYWHERE)
	_view.turn_pointers(1.0)
	assert_int(_aside()).is_equal(before + 1)


## How many pointers are turned to the side.
func _aside() -> int:
	var count: int = 0
	for node: MultiMeshInstance3D in _view.get_children():
		var numbers: PackedFloat32Array = node.multimesh.buffer
		for at: int in range(MachineView.CUSTOM_OFFSET, numbers.size(), MachineView.STRIDE):
			count += 1 if fposmod(numbers[at], 1.0) > 0.5 else 0
	return count
