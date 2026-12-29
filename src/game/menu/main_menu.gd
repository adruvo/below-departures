class_name MainMenu
extends Node3D
## The main menu before an airport at work. It is the one of the last save, a copy of it whose day
## nobody writes down. Who has none yet looks at the machine that tools/build_showcase.gd makes.

const SHOWCASE: String = "showcase.json"
const SHOWCASE_AIRPORT: String = "puddleton"
const DISTANCE: float = 44.0
const YAW: float = 34.0
## Where the camera looks, seen from the middle of the gates. The board covers the left half.
const BESIDE: Vector2 = Vector2(-7.0, 2.0)
const MENU_SHARE: float = 0.12
## The day of a copy is well under way when the menu opens, as far as this many milliseconds go.
const HEAD_START: float = 95.0
const MOST_WAITING: int = 350
## The flight from the menu into the hall. A press ends it.
const FLIGHT_SECONDS: float = 1.0

var board: MenuBoard = MenuBoard.new()

var _text: String = ""
var _demo: Airport
## Percent of the bags that were on time yesterday, -1 for nothing to boast of.
var _on_time: int = -1
var _is_leaving: bool = false

@onready var _view: AirportView = $View
@onready var _layer: CanvasLayer = $Layer


func _ready() -> void:
	_demo = _open_demo()
	_view.set_up(_demo)
	_view.signs.is_wanted = false
	_view.rig.look_at_cell(_gates_of(_demo) + BESIDE, DISTANCE, YAW)
	_view.halls.is_wanted = false
	_view.ground.show_prices(false)
	_layer.add_child(_shade())
	_layer.add_child(board)
	board.show_version(Build.text())
	board.chosen.connect(_on_chosen)
	refresh()
	Juice.fade_in(board, 0.3)
	Audio.enter(SoundBook.COMMON)
	Audio.music.play(MusicPlan.Mood.MENU)
	Audio.music.layers.share = MENU_SHARE


func _process(delta: float) -> void:
	_view.advance(delta)
	if not _view.airport.is_day():
		_view.airport.sim.resume(_text)
		_view.airport.order({"do": "open_day"})
		_run_ahead(_view.airport)
		_view.airport.refresh_look()
		_view.rebuild()


func _input(event: InputEvent) -> void:
	if _is_leaving and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		SceneRouter.go_to_game()


func _unhandled_input(event: InputEvent) -> void:
	if not UiOverlay.covers(board) and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_chosen(&"quit")


## What the save allows to do now.
func refresh() -> void:
	var id: String = SaveProfile.current(Save.data)
	var has_career: bool = Edition.airports().has(id)
	var lines: Array[MenuLine] = []
	if has_career:
		var day: String = tr("SELECT_DAY").format({"day": SaveProfile.day(Save.data, id)})
		lines.append(MenuLine.create(&"continue", "MENU_NOW", "MENU_CONTINUE", day))
		var open: String = tr("MENU_OPEN").format({"count": _open_airports()})
		lines.append(MenuLine.create(&"airports", "11:45", "MENU_AIRPORTS", open))
		# Both lead to airports that the demo does not have.
		if not Edition.is_demo():
			var is_new: bool = SaveProfile.daily_machine(Save.data, Session.today()).is_empty()
			var remark: String = "MENU_NEW" if is_new else ""
			lines.append(MenuLine.create(&"daily", "12:10", "MENU_DAILY", remark))
			lines.append(MenuLine.create(&"visit", "12:30", "MENU_VISIT"))
	else:
		lines.append(MenuLine.create(&"continue", "MENU_NOW", "MENU_PLAY"))
	if RoomBook.new(Save.data).is_open():
		lines.append(MenuLine.create(&"room", "12:45", "ROOM_TITLE", _boards_solved()))
	if has_career or SaveProfile.has_other_career(Save.data):
		lines.append(MenuLine.create(&"careers", "13:05", "MENU_CAREERS"))
	lines.append(MenuLine.create(&"settings", "13:20", "MENU_SETTINGS"))
	lines.append(MenuLine.create(&"credits", "13:40", "MENU_CREDITS"))
	if LastRun.ended_badly:
		lines.append(MenuLine.create(&"report", "13:50", "PROBLEM_REPORT", "MENU_STOPPED"))
	lines.append(MenuLine.create(&"quit", "22:00", "MENU_QUIT"))
	var where: String = ""
	if has_career:
		var words: Dictionary = {
			"airport": tr("AIRPORT_" + id.to_upper()), "day": SaveProfile.day(Save.data, id)
		}
		words["percent"] = _on_time
		where = tr("MENU_WHERE" if _on_time < 0 else "MENU_ON_TIME").format(words)
	board.show_lines(lines, where)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


## The airport of the save, already open for the day, or the one that was built for this.
func _open_demo() -> Airport:
	var airport: Airport = Career.copy_of_current()
	if airport != null and airport.floors >= 1:
		_text = airport.sim.save_text()
		_on_time = _percent_of(airport)
		if airport.is_day():
			return airport
		if airport.order({"do": "open_day"}).is_empty():
			_run_ahead(airport)
			return airport
	_text = ContentFiles.text(SHOWCASE)
	airport = Airport.open(SHOWCASE_AIRPORT, 0, _text)
	assert(airport != null, "run tools\\build_showcase.cmd, the content changed")
	return airport


static func _percent_of(airport: Airport) -> int:
	# Nothing is written down before the first day is over.
	var written: Variant = airport.sim.books().get("report")
	if not written is Dictionary:
		return -1
	var report: Dictionary = written
	var planned: int = Fields.whole(report, "planned")
	return -1 if planned == 0 else floori(100.0 * Fields.whole(report, "delivered") / planned)


## An empty hall before dawn invites nobody.
static func _run_ahead(airport: Airport) -> void:
	var start: int = Time.get_ticks_msec()
	while airport.is_day() and airport.now() < HEAD_START:
		airport.run(Airport.TICKS_PER_SECOND)
		if Time.get_ticks_msec() - start > MOST_WAITING:
			return


static func _gates_of(airport: Airport) -> Vector2:
	var sum: Vector2 = Vector2.ZERO
	var gates: int = airport.stand_count()
	for gate: int in gates:
		sum += Vector2(Floors.flat(airport.chute_cell(gate)))
	return sum / maxi(gates, 1)


## The left of the picture is darker, so that everything written there can be read.
static func _shade() -> TextureRect:
	var ramp: Gradient = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var dark: Color = Tokens.HINGE
	ramp.colors = PackedColorArray([Color(dark, 0.78), Color(dark, 0.5), Color(dark, 0.0)])
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = ramp
	texture.height = 4
	var shade: TextureRect = TextureRect.new()
	shade.texture = texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.anchor_right = 0.62
	shade.anchor_bottom = 1.0
	return shade


static func _boards_solved() -> String:
	var count: int = 0
	for drawer: RoomDrawer in RoomBook.new(Save.data).drawers():
		count += drawer.solved
	return TranslationServer.translate("MENU_ROOM").format({"count": count})


static func _open_airports() -> int:
	var count: int = 0
	for id: String in Edition.airports():
		count += int(SaveProfile.is_open(Save.data, id))
	return count


func _on_chosen(id: StringName) -> void:
	match id:
		&"continue":
			_play_career()
		&"airports":
			var airports: AirportsPage = AirportsPage.create(Career.has_kept_ending())
			airports.airport_chosen.connect(_play_airport)
			airports.ending_wanted.connect(_play_ending)
			_open(airports)
			# The tickets lie on the picture without a sheet below them. Hidden would lose the focus.
			board.modulate.a = 0.0
			airports.done.connect(func() -> void: board.modulate.a = 1.0)
		&"daily":
			var daily: DailyPage = DailyDesk.open_page(Session.today())
			daily.play_pressed.connect(_play_daily)
			_open(daily)
		&"room":
			ModelRoom.is_from_airport = false
			SceneRouter.go_to_room()
		&"visit":
			var code: CodePage = CodePage.create("airport")
			code.accepted.connect(_play_visit)
			_open(code)
		&"careers":
			var careers: CareersPage = CareersPage.create()
			careers.career_chosen.connect(_choose_career)
			careers.done.connect(refresh)
			_open(careers)
		&"settings":
			_open(SettingsPage.create())
		&"credits":
			_open(CreditsPage.create())
		&"report":
			HandIn.report()
			# Said once. The settings offer it at any time.
			LastRun.ended_badly = false
			refresh()
		&"quit":
			_ask_to_quit()


func _open(page: Page) -> void:
	UiOverlay.open(board, page, _layer)


func _play_career() -> void:
	Session.play_career()
	Audio.play(&"ui_confirm")
	_fly_in()


## The board steps aside and the camera goes down to the machine, where the game takes over.
func _fly_in() -> void:
	if _is_leaving:
		return
	if Juice.reduced_motion or _view.airport.id != SaveProfile.current(Save.data):
		SceneRouter.go_to_game()
		return
	_is_leaving = true
	for item: Node in _layer.get_children():
		if item is CanvasItem:
			Juice.fade_out(item as CanvasItem, Tokens.PAPER_TIME)
	_view.look_at_machine()
	await get_tree().create_timer(FLIGHT_SECONDS).timeout
	SceneRouter.go_to_game()


func _play_airport(id: String) -> void:
	SaveProfile.open_airport(Save.data, id)
	_play_career()


func _play_ending() -> void:
	Session.play_ending()
	SceneRouter.go_to_game()


func _play_daily(with_machine: bool) -> void:
	Session.play_daily(Session.today(), with_machine)
	SceneRouter.go_to_game()


func _play_visit(code: String, _holds: Dictionary) -> void:
	Session.visit(code)
	SceneRouter.go_to_game()


func _choose_career(slot: int) -> void:
	SaveProfile.switch_career(Save.data, slot)
	Save.save_game()
	_play_career()


func _ask_to_quit() -> void:
	var dialog: ConfirmDialog = ConfirmDialog.warn("QUIT_TITLE", "QUIT_TEXT", "QUIT_CONFIRM")
	_open(dialog)
	dialog.finished.connect(
		func(is_sure: bool) -> void:
			if is_sure:
				SceneRouter.quit_game()
	)
