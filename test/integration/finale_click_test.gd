extends GdUnitTestSuite

## The last evening by hand: from the last bag to the last page, with a click and with the pad, and
## once more from the menu. In the worst career there is: nothing stands in the hall, and nobody
## ever got what they had asked for.

const MENU: String = "res://src/game/menu/main_menu.tscn"
const FRAMES_AT_MOST: int = 9000

var _hand: PlayerHand


func before_test() -> void:
	PlayerHand.prepare(create_temp_dir("finale_click"))
	_hand = PlayerHand.new(self)


func after_test() -> void:
	Session.play_career()
	PlayerHand.put_back()


func test_the_last_evening_with_a_mouse() -> void:
	await _sit_down()
	var game: Game = _hand.game
	await _until_scene(FinaleScript.Scene.GLASS)
	assert_bool(game.view.glass.is_on()).is_true()
	# Nothing lies over the picture, and it goes along by itself.
	assert_bool(game.ui().is_visible_in_tree()).is_false()
	assert_bool(game.finale.is_following()).is_true()
	assert_bool(_lines().follow_button().is_visible_in_tree()).is_false()
	await _until_somebody_speaks()
	# Whoever moves the picture is not pulled back.
	game.view.rig.pan(Vector2(1.0, 0.0), 1.0)
	var mine: Vector3 = game.view.rig.target
	await _hand.frames(10)
	assert_vector(game.view.rig.target).is_equal(mine)
	await _hand.click_on(_lines().follow_button())
	await _hand.frames(10)
	assert_bool(game.finale.is_following()).is_true()
	assert_vector(game.view.rig.target).is_not_equal(mine)
	await _hand.click_on(_lines().skip_button())
	await _read_the_end()
	assert_bool(game.ui().is_visible_in_tree()).is_true()
	assert_float(game.view.pace.tempo).is_equal(1.0)
	assert_bool(Career.has_kept_ending()).is_true()


func test_the_last_evening_with_a_pad() -> void:
	await _sit_down()
	InputHints.set_device(InputGlyphs.Device.GAMEPAD)
	await _until_somebody_speaks()
	var game: Game = _hand.game
	game.view.rig.pan(Vector2(1.0, 0.0), 1.0)
	await _hand.frames(4)
	assert_bool(game.finale.is_following()).is_false()
	await _hand.pad(JOY_BUTTON_Y)
	assert_bool(game.finale.is_following()).is_true()
	# Once more, and it goes on to the end.
	await _hand.pad(JOY_BUTTON_Y)
	await _until_scene(FinaleScript.Scene.END)


## Closed while the glass was on, and opened again.
func test_whoever_leaves_in_the_middle_finds_the_evening_again() -> void:
	var airport: Airport = PlayerHand.before_the_last_bag()
	PlayerHand.run_to_the_last_bag(airport)
	airport.run(20 * 30)
	await _hand.sit_down(airport)
	_hand.game.view.pace.paused = false
	await _until_scene(FinaleScript.Scene.GLASS)


func test_the_last_evening_once_more() -> void:
	var airport: Airport = PlayerHand.before_the_last_bag()
	PlayerHand.run_to_the_last_bag(airport)
	Career.keep_ending(airport)
	SaveProfile.mark_hint(Save.data, Career.ENDING)
	var page: AirportsPage = auto_free(AirportsPage.create(Career.has_kept_ending()))
	var wanted: Array[bool] = []
	page.ending_wanted.connect(wanted.append.bind(true))
	add_child(page)
	await await_idle_frame()
	for button: Button in page.find_children("*", "Button", true, false):
		if button.text == "FINALE_AGAIN":
			button.pressed.emit()
	assert_int(wanted.size()).is_equal(1)
	Session.play_ending()
	var again: Airport = Session.open()
	assert_str(again.id).is_equal(Catalog.airports()[-1])
	assert_bool(Fields.flag(again.sim.farewell(), "is_last")).is_true()


func _sit_down() -> void:
	var airport: Airport = PlayerHand.before_the_last_bag()
	PlayerHand.run_to_the_last_bag(airport)
	await _hand.sit_down(airport)
	_hand.game.view.pace.paused = false


func _lines() -> FinaleLines:
	return _hand.game.layer.get_node("FinaleLines")


func _until_scene(scene: FinaleScript.Scene) -> void:
	for frame: int in FRAMES_AT_MOST:
		if _hand.game.finale.scene() >= scene:
			return
		await _hand.frames(1)
	fail("the evening does not get there")


func _until_somebody_speaks() -> void:
	for frame: int in FRAMES_AT_MOST:
		if _lines().words().begins_with("FINALE_"):
			return
		await _hand.frames(1)
	fail("nobody says a word")


func _read_the_end() -> void:
	_hand.game.view.pace.level = 4
	for frame: int in FRAMES_AT_MOST:
		if _hand.top() is BlankPage:
			break
		await _hand.frames(1)
	var seen: PackedStringArray = []
	for count: int in 3:
		var page: Page = await _hand.page()
		if page == null:
			break
		seen.append(page.name)
		if page is BlankPage:
			page._process(BlankPage.FIRST_KEY + 1.0)
		await _hand.click_on(page.first)
		await _hand.frames(4)
	assert_array(seen).is_equal(["BlankPage", "EndingPage", "ReportPage"])
