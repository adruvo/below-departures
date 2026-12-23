class_name MainMenu
extends Node3D
## Main menu in front of a running airport. The machine behind it is a real one, played by the
## simulation from a save that tools/build_showcase.gd makes.

const SETTINGS_SCENE: PackedScene = preload("res://src/ui/settings/settings_screen.tscn")
const SHOWCASE: String = "showcase.json"
const SHOWCASE_AIRPORT: String = "puddleton"
const TURN_SPEED: float = 0.55
const VIEW_FROM: Vector2 = Vector2(9.0, 7.0)
const DISTANCE: float = 46.0
const MENU_DRIVE: float = 0.4

var _drift: float = 0.0

@onready var _view: AirportView = $View
@onready var _content: MarginContainer = %Content
@onready var _continue: Button = %Continue
@onready var _airports: Button = %Airports
@onready var _daily: Button = %Daily
@onready var _visit: Button = %Visit
@onready var _new_game: Button = %NewGame
@onready var _settings: Button = %Settings
@onready var _credits: Button = %Credits
@onready var _quit: Button = %Quit
@onready var _where: Label = %Where
@onready var _version: Label = %Version
@onready var _hints: HintBar = %Hints


func _ready() -> void:
	_view.set_up(_showcase())
	_view.signs.is_wanted = false
	_view.faults.is_wanted = false
	_view.ground.show_prices(false)
	_continue.pressed.connect(_on_continue)
	_airports.pressed.connect(_on_airports)
	_daily.pressed.connect(_on_daily)
	_visit.pressed.connect(_on_visit)
	_new_game.pressed.connect(_on_new_game)
	_settings.pressed.connect(_on_settings)
	_credits.pressed.connect(_on_credits)
	_quit.pressed.connect(_on_quit)
	_version.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_version.text = "v%s" % str(ProjectSettings.get_setting("application/config/version", ""))
	_hints.set_hints([&"ui_accept", &"ui_cancel"], ["HINT_SELECT", "HINT_QUIT"])
	_refresh_career()
	Juice.slide_in(_content, Vector2(-60.0, 0.0), 0.4)
	Audio.music.play(MusicBox.Mood.MENU)
	Audio.music.set_drive(MENU_DRIVE)


func _process(delta: float) -> void:
	_view.advance(delta)
	if not Juice.reduced_motion:
		_drift += delta * TURN_SPEED
	var sway: float = sin(deg_to_rad(_drift * 6.0))
	_view.rig.look_at_cell(VIEW_FROM + Vector2(sway * 1.5, 0.0), DISTANCE, 38.0 + sway * 9.0)
	if not _view.airport.is_day():
		_view.airport.sim.resume(ContentFiles.text(SHOWCASE))
		_view.airport.refresh_look()
		_view.rebuild()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_refresh_career()


func _unhandled_input(event: InputEvent) -> void:
	if _is_blocked():
		return
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_quit()


func _is_blocked() -> bool:
	return _content.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED


func _showcase() -> Airport:
	var airport: Airport = Airport.open(SHOWCASE_AIRPORT, 0, ContentFiles.text(SHOWCASE))
	assert(airport != null, "run tools\\build_showcase.cmd, the content changed")
	return airport


func _refresh_career() -> void:
	var id: String = SaveProfile.current(Save.data)
	var has_career: bool = Edition.airports().has(id)
	_continue.text = "MENU_CONTINUE" if has_career else "MENU_PLAY"
	_airports.visible = has_career
	# Both lead to airports that the demo does not have.
	_daily.visible = has_career and not Edition.is_demo()
	_visit.visible = _daily.visible
	_new_game.visible = has_career
	_where.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_where.text = ""
	if has_career:
		var values: Dictionary = {
			"airport": tr("AIRPORT_" + id.to_upper()), "day": SaveProfile.day(Save.data, id)
		}
		_where.text = tr("MENU_WHERE").format(values)
	if not _is_blocked():
		UiOverlay.focus(_continue)


func _on_continue() -> void:
	Session.play_career()
	Audio.play_ui(&"ui_confirm")
	SceneRouter.go_to_game()


func _on_airports() -> void:
	UiOverlay.open(_content, AirportSelect.new(), $Layer)


func _on_daily() -> void:
	var page: DailyScreen = DailyScreen.create(Session.today())
	page.play_pressed.connect(_on_play_daily)
	UiOverlay.open(_content, page, $Layer)


func _on_play_daily() -> void:
	Session.play_daily(Session.today())
	SceneRouter.go_to_game()


func _on_visit() -> void:
	var dialog: CodeDialog = CodeDialog.create("airport")
	UiOverlay.open(_content, dialog, $Layer)
	dialog.accepted.connect(_on_code)


func _on_code(code: String, _holds: Dictionary) -> void:
	Session.visit(code)
	SceneRouter.go_to_game()


func _on_new_game() -> void:
	var dialog: ConfirmDialog = ConfirmDialog.create(
		"NEW_GAME_TITLE", "NEW_GAME_TEXT", "NEW_GAME_CONFIRM"
	)
	UiOverlay.open(_content, dialog, $Layer)
	dialog.finished.connect(_on_new_game_answer)


func _on_new_game_answer(confirmed: bool) -> void:
	if confirmed:
		SaveProfile.start_over(Save.data)
		Session.play_career()
		Save.save_game()
		SceneRouter.go_to_game()


func _on_settings() -> void:
	var screen: Control = SETTINGS_SCENE.instantiate()
	UiOverlay.open(_content, screen, $Layer)


func _on_credits() -> void:
	UiOverlay.open(_content, CreditsScreen.new(), $Layer)


func _on_quit() -> void:
	var dialog: ConfirmDialog = ConfirmDialog.create("QUIT_TITLE", "QUIT_TEXT", "QUIT_CONFIRM")
	UiOverlay.open(_content, dialog, $Layer)
	dialog.finished.connect(_on_quit_answer)


func _on_quit_answer(confirmed: bool) -> void:
	if confirmed:
		SceneRouter.quit_game()
