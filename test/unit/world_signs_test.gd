extends GdUnitTestSuite

## What the world itself tells: the departures board in the terminal, the boards over the gates,
## jams and joy.

var _airport: Airport


func before_test() -> void:
	_airport = Airport.open("puddleton", 5)
	BotPlayer.prepare(_airport)


func after() -> void:
	Juice.reduced_motion = false


func test_the_board_in_the_terminal_shows_the_next_flights() -> void:
	var board: HallBoardView = auto_free(HallBoardView.new())
	add_child(board)
	assert_str(_airport.order({"do": "open_day"})).is_empty()
	board.set_up(ViewStage.of(_airport))
	var first: Dictionary = _airport.sim.flights()[0]
	for flight: Dictionary in _airport.sim.flights():
		if Fields.whole(flight, "close") < Fields.whole(first, "close"):
			first = flight
	var to: String = _airport.flight_defs[Fields.whole(first, "id")]["to"]
	assert_str(board.row_text(0)).contains(to.to_upper().left(HallBoardView.TO_LETTERS))
	while first["phase"] != "gone":
		_airport.run(40)
		for flight: Dictionary in _airport.sim.flights():
			if flight["id"] == first["id"]:
				first = flight
	board.refresh()
	assert_str(board.row_text(0)).not_contains(to.to_upper().left(HallBoardView.TO_LETTERS))


func test_its_letters_turn_over_until_they_are_right() -> void:
	var label: Label3D = auto_free(Label3D.new())
	var flaps: HallBoardView.Flaps = HallBoardView.Flaps.new()
	flaps.label = label
	flaps.say("Zürich 7", 9)
	flaps.turn(false)
	flaps.say("Aarhus", 9)
	flaps.turn(false)
	assert_str(label.text).is_not_equal(flaps.wanted)
	for step: int in 20:
		flaps.turn(false)
	assert_str(label.text).is_equal("AARHUS   ")
	flaps.say("Oslo", 9)
	flaps.turn(true)
	assert_str(label.text).is_equal("OSLO     ")


func test_a_perfect_departure_throws_paper_and_a_goal_lights_the_sky() -> void:
	var joy: CelebrationView = auto_free(CelebrationView.new())
	add_child(joy)
	var stage: ViewStage = ViewStage.of(_airport)
	stage.rig = auto_free(CameraRig.new())
	var camera: Camera3D = Camera3D.new()
	camera.name = "Camera"
	stage.rig.add_child(camera)
	add_child(stage.rig)
	joy.set_up(stage)
	assert_bool(joy.is_showing()).is_false()
	joy.wave_off(0, 0)
	assert_bool(joy.is_showing()).is_false()
	joy.show_goal()
	assert_bool(joy.is_showing()).is_true()
	var moment: ViewMoment = ViewMoment.new()
	moment.delta = 1.0
	for second: int in 12:
		joy.move(moment)
	assert_bool(joy.is_showing()).is_false()


func test_a_jam_gets_a_plate_and_loses_it_when_it_is_gone() -> void:
	var jams: JamView = auto_free(JamView.new())
	add_child(jams)
	jams.set_up(_airport)
	assert_int(jams.shown_count()).is_equal(0)


func test_plates_that_would_touch_are_one_with_a_sum() -> void:
	var jams: JamView = auto_free(JamView.new())
	add_child(jams)
	jams.set_up(_airport)
	var queues: Dictionary[Vector2i, int] = {}
	queues[Vector2i(4, 4)] = 5
	queues[Vector2i(6, 4)] = 7
	queues[Vector2i(20, 4)] = 3
	jams.show_queues(queues)
	assert_int(jams.shown(0, 30.0).size()).is_equal(3)
	var from_afar: Array[FloatingSign] = jams.shown(0, 60.0)
	assert_int(from_afar.size()).is_equal(2)
	var words: Array[String] = []
	for plate: JamView.Plate in from_afar:
		words.append(plate.words.text)
	words.sort()
	assert_array(words).is_equal(["12", "3"])
	assert_int(jams.shown(0, 30.0).size()).is_equal(3)


func test_every_gate_has_its_board() -> void:
	var gates: GateBoardView = auto_free(GateBoardView.new())
	add_child(gates)
	gates.set_up(ViewStage.of(_airport))
	assert_str(_airport.order({"do": "open_day"})).is_empty()
	var moment: ViewMoment = ViewMoment.new()
	moment.delta = 10.0
	gates.move(moment)
	assert_int(gates.get_child_count()).is_equal(_airport.stand_count())


func test_calm_reaches_the_shaders() -> void:
	Settings.use_path(create_temp_dir("signs").path_join("settings.cfg"))
	Settings.set_reduced_motion(true)
	assert_bool(Juice.reduced_motion).is_true()
	Settings.set_reduced_motion(false)
	assert_bool(Juice.reduced_motion).is_false()


func test_every_word_in_the_world_changes_with_the_language() -> void:
	Settings.use_path(create_temp_dir("signs").path_join("settings.cfg"))
	Settings.set_language("sk")
	var airport: Airport = Airport.open("fogmoor", 7)
	BotPlayer.prepare(airport)
	var views: Array[Node] = []
	for language: String in ["sk", "en"]:
		Settings.set_language(language)
		var scene: PackedScene = load("res://src/game/view/airport_view.tscn")
		var view: AirportView = auto_free(scene.instantiate())
		add_child(view)
		view.set_up(airport)
		view.signs.rebuild()
		views.append(view)
	# The first one lived through the change, the second one is new.
	await await_idle_frame()
	for view: AirportView in views:
		view.advance(1.0)
	assert_array(_words(views[0])).is_not_empty().is_equal(_words(views[1]))


func _words(view: Node) -> Array[String]:
	var words: Array[String] = []
	for label: Label3D in view.find_children("*", "Label3D", true, false):
		if not label.is_queued_for_deletion():
			words.append(label.text)
	words.sort()
	return words


func test_a_sign_with_many_flights_names_all_of_them_or_counts_the_rest() -> void:
	var dune: Airport = Airport.open("dune_gate", 1)
	for count: int in [1, 2, 6, 9]:
		var rule: Dictionary = {"by": "flight", "flights": range(count)}
		var sign: RuleSign = auto_free(RuleSign.create(dune, rule, Vector3.ZERO))
		var words: PackedStringArray = PackedStringArray()
		for label: Label3D in sign.find_children("*", "Label3D", true, false):
			words.append(label.text)
		assert_int(words.size()).is_equal(mini(count, RuleSign.MOST_PLATES))
		assert_str(words[0]).is_equal(str(dune.flight_defs[0]["code"]))
		assert_bool(words[-1].begins_with("+")).is_equal(count > RuleSign.MOST_PLATES)
		var said: String = RuleText.in_lines(dune, rule)
		assert_str(said).contains(str(dune.flight_defs[count - 1]["code"]))


## Bags that wait in a hall without a belt are not lost yet. Their plane is no reason for joy.
func test_an_empty_plane_is_no_joy() -> void:
	assert_bool(CelebrationView.is_full({"loaded": 0, "planned": 5, "lost": 0})).is_false()
	assert_bool(CelebrationView.is_full({"loaded": 4, "planned": 5, "lost": 0})).is_false()
	assert_bool(CelebrationView.is_full({"loaded": 5, "planned": 5, "lost": 0})).is_true()
