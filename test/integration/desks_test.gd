extends GdUnitTestSuite

## Two modules of the game that work on their own: the advice, and room around a label.

const GAME: String = "res://src/game/game.tscn"
## Playing the day again takes its time in the background.
const PATIENCE: int = 3000

var _runner: GdUnitSceneRunner


func before_test() -> void:
	DevTools.force_automated = true
	var dir: String = create_temp_dir("desks")
	Settings.use_path(dir.path_join("settings.cfg"))
	Settings.set_reduced_motion(true)
	Save.use_path(dir.path_join("save.json"))
	Save.store.delete_all()
	Save.data = SaveMigrations.defaults()
	SaveProfile.mark_hint(Save.data, Onboarding.REPAIR)


func after_test() -> void:
	DevTools.force_automated = false
	get_tree().paused = false
	Settings.set_reduced_motion(false)
	Save.data = SaveMigrations.defaults()


func _open() -> Game:
	_runner = scene_runner(GAME)
	await _runner.simulate_frames(3)
	var game: Game = _runner.scene() as Game
	BotPlayer.prepare(game.airport)
	await _runner.simulate_frames(2)
	return game


func test_the_day_is_tried_again_while_the_report_is_read() -> void:
	var game: Game = await _open()
	var desk: AdviceDesk = auto_free(AdviceDesk.new())
	desk.game = game
	desk.begin()
	game.airport.order({"do": "open_day"})
	while game.airport.is_day():
		game.airport.run(400)
	assert_bool(game.reader.reports.is_thinking).is_true()
	var waited: int = 0
	while game.reader.reports.is_thinking and waited < PATIENCE:
		waited += 1
		await _runner.simulate_frames(1)
	assert_bool(game.reader.reports.is_thinking).is_false()


func test_the_picture_goes_back_when_a_label_closes() -> void:
	var game: Game = await _open()
	var rig: CameraRig = game.view.rig
	var room: LabelRoom = LabelRoom.new(game.ui(), rig)
	var label: PartLabel = game.ui().part
	var part: Dictionary = game.airport.sim.parts_in(Rect2i(Vector2i.ZERO, game.airport.size))[0]
	label.show_part(Fields.cell(part))
	await _runner.simulate_frames(3)
	var before: Vector3 = rig.target
	room.advance(label.get_rect().get_center())
	assert_bool(rig.target.is_equal_approx(before)).is_false()
	label.show_part(Floors.NOWHERE)
	await _runner.simulate_frames(1)
	room.advance(Vector2.ZERO)
	assert_vector(rig.target).is_equal_approx(before, Vector3.ONE * 0.01)
