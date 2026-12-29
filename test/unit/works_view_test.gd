extends GdUnitTestSuite

## Landmarks: bought through the rules, seen in the picture, each built once.

var _airport: Airport
var _view: WorksView
var _stage: ViewStage


func before_test() -> void:
	Juice.reduced_motion = true


func after_test() -> void:
	Juice.reduced_motion = false


func _open(id: String, airport: Airport = null) -> void:
	_airport = Airport.open(id, 1) if airport == null else airport
	_view = WorksView.new()
	add_child(_view)
	auto_free(_view)
	_stage = ViewStage.of(_airport)
	_view.set_up(_stage)


func test_nothing_stands_before_it_is_bought() -> void:
	_open("dune_gate")
	_view.refresh_books()
	assert_int(_view.get_child_count()).is_equal(0)
	assert_bool(_view.is_shown("courtyard")).is_false()


func test_what_was_bought_stands_once() -> void:
	_open("meridian", RichAirport.open("meridian"))
	var monitor: Array[int] = [0]
	_stage.landmark_built.connect(func(_things: Array) -> void: monitor[0] += 1)
	assert_str(_airport.order({"do": "build", "work": "underpass"})).is_empty()
	_view.refresh_books()
	_view.refresh_books()
	assert_bool(_view.is_shown("underpass")).is_true()
	assert_bool(_view.is_shown("boiler_house")).is_false()
	assert_int(_view.get_child_count()).is_equal(1)
	assert_int(monitor[0]).is_equal(1)


func test_a_new_one_rises_out_of_the_ground() -> void:
	Juice.reduced_motion = false
	_open("puddleton")
	_view.show_work("duck_pond", true)
	var pond: SceneryView = _view.get_child(0)
	assert_float(pond.position.y).is_equal_approx(-pond.height, 0.01)
	await get_tree().create_timer(WorksView.RISE_SECONDS + 0.3).timeout
	assert_float(pond.position.y).is_equal(0.0)


func test_with_reduced_motion_it_is_simply_there() -> void:
	_open("puddleton")
	_view.show_work("duck_pond", true)
	assert_float((_view.get_child(0) as SceneryView).position.y).is_equal(0.0)


func test_the_next_stage_of_the_dome_hides_the_one_before() -> void:
	_open("meridian")
	for id: String in ["dome_1", "dome_2", "dome_3"]:
		_view.show_work(id, false)
	assert_bool(_view.is_shown("dome_1")).is_false()
	assert_bool(_view.is_shown("dome_2")).is_false()
	assert_bool(_view.is_shown("dome_3")).is_true()


func test_the_carousel_turns_and_glows_at_night() -> void:
	_open("old_harbour")
	_view.show_work("carousel", false)
	var ride: MeshInstance3D = null
	for node: Node in _view.find_children("*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).mesh == ModelLibrary.building("works/carousel_ride"):
			ride = node
	var moment: ViewMoment = ViewMoment.new()
	moment.seconds = 1.0
	_view.move(moment)
	assert_float(ride.rotation_degrees.y).is_equal_approx(14.0, 0.01)
	var lamp: OmniLight3D = _view.find_children("*", "OmniLight3D", true, false)[0]
	assert_bool(lamp.visible).is_false()
	moment.day = 0.0
	_view.move(moment)
	assert_bool(lamp.visible).is_true()
	assert_float(lamp.light_energy).is_greater(0.0)
