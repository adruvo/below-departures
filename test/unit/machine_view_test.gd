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
	_airport.sim.let_bot_prepare()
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
