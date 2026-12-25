extends GdUnitTestSuite

## A note lies near what it speaks about, never on a panel, and leaves room for its arrow.

const PICTURE: Rect2 = Rect2(16.0, 16.0, 1888.0, 1168.0)
const NOTE: Vector2 = Vector2(450.0, 140.0)
const CLOCK: Rect2 = Rect2(1270.0, 14.0, 630.0, 60.0)
const LABEL: Rect2 = Rect2(1240.0, 90.0, 600.0, 520.0)


func _beside(about: Vector2, panels: Array[Rect2], parts: PackedVector2Array = []) -> Rect2:
	var room: HintPlace = HintPlace.new(PICTURE, panels)
	var place: Rect2 = Rect2(room.beside(about, NOTE, parts, Vector2.ZERO), NOTE)
	if place.position != Vector2.ZERO:
		assert_bool(room.is_free(place)).is_true()
		var from: Vector2 = HintPlace.start(place, about)
		var way: float = from.distance_to(room.end_of_arrow(from, about))
		assert_float(way).is_between(HintPlace.PANEL_WAY, 420.0)
	return place


func test_a_note_lies_near_a_thing_on_the_floor() -> void:
	assert_float(_beside(Vector2(600.0, 400.0), []).position.x).is_greater(0.0)


func test_a_note_does_not_lie_on_the_machine_it_speaks_about() -> void:
	var belt: PackedVector2Array = []
	for x: int in range(300, 1500, 40):
		belt.append(Vector2(x, 200.0 + x * 0.5))
	var place: Rect2 = _beside(Vector2(600.0, 500.0), [], belt)
	for part: Vector2 in belt:
		assert_bool(place.has_point(part)).is_false()


## The button that lets time run stands in a corner, and a label often lies below it.
func test_a_note_finds_room_beside_a_label() -> void:
	_beside(Vector2(1520.0, 70.0), [CLOCK, LABEL])
	_beside(Vector2(1300.0, 300.0), [CLOCK, LABEL])


func test_without_any_room_it_lies_where_it_was_told() -> void:
	assert_vector(_beside(Vector2(600.0, 400.0), [PICTURE]).position).is_equal(Vector2.ZERO)


func test_a_note_about_nothing_lies_at_the_edge_of_the_hall() -> void:
	var size: Vector2 = Vector2(410.0, 160.0)
	var place: Vector2 = HintPlace.new(PICTURE, []).anywhere(size)
	assert_vector(place).is_equal(Vector2(PICTURE.position.x, PICTURE.end.y - size.y))
	var bar: Rect2 = Rect2(PICTURE.position.x, PICTURE.end.y - 120.0, PICTURE.size.x, 120.0)
	place = HintPlace.new(PICTURE, [bar]).anywhere(size)
	assert_float(place.x).is_equal(PICTURE.position.x)
	assert_float(place.y + size.y).is_less_equal(bar.position.y)


func test_an_arrow_ends_at_the_edge_of_a_panel() -> void:
	var room: HintPlace = HintPlace.new(PICTURE, [LABEL])
	var end: Vector2 = room.end_of_arrow(Vector2(900.0, 300.0), Vector2(1300.0, 300.0))
	assert_vector(end).is_equal(Vector2(1240.0, 300.0))
	end = room.end_of_arrow(Vector2(1300.0, 700.0), Vector2(1300.0, 300.0))
	assert_vector(end).is_equal(Vector2(1300.0, 610.0))
	end = room.end_of_arrow(Vector2(900.0, 300.0), Vector2(1000.0, 300.0))
	assert_vector(end).is_equal(Vector2(1000.0, 300.0))


func test_an_arrow_does_not_run_behind_another_panel() -> void:
	var about: Vector2 = Vector2(1520.0, 70.0)
	var place: Rect2 = _beside(about, [CLOCK, LABEL])
	var from: Vector2 = HintPlace.start(place, about)
	for step: int in 20:
		assert_bool(LABEL.has_point(from.lerp(about, step / 20.0))).is_false()


func test_an_arrow_at_a_thing_in_a_panel_comes_in_next_to_it() -> void:
	var case: Rect2 = Rect2(600.0, 1100.0, 280.0, 84.0)
	var about: Vector2 = Vector2(740.0, 1108.0)
	var room: HintPlace = HintPlace.new(PICTURE, [case])
	var from: Vector2 = HintPlace.start(_beside(about, [case]), about)
	assert_float(room.end_of_arrow(from, about).distance_to(about)).is_less(40.0)


## A real first day at 1280x800: between the flights and the clock is just enough room.
func test_the_note_about_the_clock_does_not_send_its_arrow_behind_the_label() -> void:
	var label: Rect2 = Rect2(1254.0, 88.0, 614.0, 520.0)
	var clock: Rect2 = Rect2(1268.0, 6.0, 642.0, 74.0)
	var flights: Rect2 = Rect2(323.0, -8.0, 380.0, 101.0)
	var about: Vector2 = Vector2(1522.0, 64.0)
	var panels: Array[Rect2] = [flights, clock, label]
	var from: Vector2 = HintPlace.start(_beside(about, panels), about)
	var end: Vector2 = HintPlace.new(PICTURE, panels).end_of_arrow(from, about)
	for step: int in 21:
		assert_bool(label.has_point(from.lerp(end, step / 20.0))).is_false()
