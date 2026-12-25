class_name ModelRoom
extends Node3D
## The Model Room: a table with the boards of a drawer on it, and the small cabinet they come from.
## Choosing one opens it as a game, see `TableDesk`.

const CAMERA_FROM: Vector3 = Vector3(5.0, 46.0, 41.0)
const CAMERA_AT: Vector3 = Vector3(5.0, 0.0, 1.2)
## With large letters the camera stands further away. The edge of the table stays out of sight.
const TABLE: Vector3 = Vector3(1.5, 1.0, 1.5)
const CABINET: Vector3 = Vector3(-5.0, 0.0, -18.0)
## Of a drawer in the cabinet: two beside each other, two rows.
## The boards on the table and the cabinet behind them.
const WHOLE: AABB = AABB(Vector3(-31.0, 0.0, -18.0), Vector3(52.0, 6.0, 30.0))
const ROUNDS: int = 4
## Of a drawer, from its own place.
const FRONT: AABB = AABB(Vector3(-6.0, 0.0, 4.1), Vector3(12.0, 3.75, 0.3))
const DRAWER_STEP: Vector2 = Vector2(12.95, 4.27)
const DRAWER_FIRST: Vector3 = Vector3(-6.5, 5.23, 0.3)
const DRAWER_OUT: float = 1.7
const OUT_SECONDS: float = 0.3
## Places on the table, rows from the back to the front.
const COLUMN: float = 13.2
const ROW: float = 11.6
const FIRST_ROW: float = -5.4
const THINGS: Array[Dictionary] = [
	{"model": "mug", "at": Vector2(24.0, -12.0), "turn": 160.0},
	{"model": "desk_lamp", "at": Vector2(-27.0, -14.0), "turn": -30.0},
	{"model": "spare_box", "at": Vector2(17.6, -15.4), "turn": -10.0},
	{"model": "ruler", "at": Vector2(-20.0, 17.6), "turn": 4.0},
	{"model": "pencil", "at": Vector2(-6.0, 18.4), "turn": -16.0},
	{"model": "tape", "at": Vector2(31.0, -14.0), "turn": 0.0},
]
## The drawer that was open the last time, and the board that was on the table.
static var last_drawer: int = 0
static var last_board: String = ""
## Whether somebody came from their airport and not from the menu.
static var is_from_airport: bool = false

var _book: RoomBook
var _models: Array[SmallModel] = []
var _drawers: Array[Node3D] = []
var _screen: RoomScreen

@onready var _light: DayLight = $DayLight
@onready var _camera: Camera3D = $Camera
@onready var _layer: CanvasLayer = $Layer


func _ready() -> void:
	_book = RoomBook.new(Save.data)
	_set_up_table()
	_screen = RoomScreen.create(_book)
	_screen.drawer_chosen.connect(_open_drawer)
	_screen.board_pointed.connect(_point_at)
	_screen.board_chosen.connect(_play)
	_screen.left.connect(_leave)
	_layer.add_child(_screen)
	_screen.resized.connect(_frame)
	_frame()
	_open_drawer(last_drawer if _book.drawers()[last_drawer].is_open else 0)
	Audio.enter(SoundBook.COMMON)
	Audio.music.play(MusicPlan.Mood.MENU)


func _process(_delta: float) -> void:
	var boards: Array[Rect2] = []
	for model: SmallModel in _models:
		var half: Vector2 = model.half()
		var corner: Vector3 = Vector3(half.x, 0.0, half.y)
		boards.append(_on_screen(AABB(model.global_position - corner, corner * 2.0)))
	var drawers: Array[Rect2] = []
	for place: int in _drawers.size():
		var front: Vector3 = _drawers[place].global_position + FRONT.position
		drawers.append(_on_screen(AABB(front, FRONT.size)))
	_screen.lay_out(boards, drawers)


## The camera stands so that the cabinet and all boards fill what the paper leaves free.
func _frame() -> void:
	var free: Rect2 = _screen.free_area()
	var way: Vector3 = (CAMERA_FROM - CAMERA_AT).normalized()
	var away: float = CAMERA_FROM.distance_to(CAMERA_AT)
	_camera.h_offset = 0.0
	_camera.v_offset = 0.0
	for turn: int in ROUNDS:
		_camera.look_at_from_position(CAMERA_AT + way * away, CAMERA_AT)
		var there: Rect2 = _on_screen(WHOLE)
		away *= maxf(there.size.x / free.size.x, there.size.y / free.size.y)
	_camera.look_at_from_position(CAMERA_AT + way * away, CAMERA_AT)
	var off: Vector2 = _on_screen(WHOLE).get_center() - free.get_center()
	var a_pixel: float = 2.0 * away * tan(deg_to_rad(_camera.fov) * 0.5)
	a_pixel /= get_viewport().get_visible_rect().size.y
	_camera.h_offset = off.x * a_pixel
	_camera.v_offset = -off.y * a_pixel


func _on_screen(box: AABB) -> Rect2:
	var place: Rect2 = Rect2(_camera.unproject_position(box.position), Vector2.ZERO)
	for corner: int in 8:
		place = place.expand(_camera.unproject_position(box.get_endpoint(corner)))
	return place


func _set_up_table() -> void:
	var first: String = RoomCatalog.boards(0)[0]
	var airport: Airport = ModelBoard.open(first)
	var stage: ViewStage = ViewStage.of(airport)
	_light.set_up(airport, stage.look)
	_light.light_land(func(_at: Vector2) -> bool: return true)
	_light.show_hour(stage.look.number("hour", "table", 12.0))
	_light.follow(CAMERA_FROM.length())
	var roof: RoofLight = RoofLight.new()
	add_child(roof)
	roof.set_up(stage)
	roof.open_all()
	_camera.look_at_from_position(CAMERA_FROM, CAMERA_AT)
	Prop.single(self, "room/table_top", Vector3.ZERO).scale = TABLE
	for thing: Dictionary in THINGS:
		var at: Vector2 = thing["at"]
		var turn: float = thing["turn"]
		Prop.single(self, TableView.FILE + str(thing["model"]), Vector3(at.x, 0.0, at.y), turn)
	var cabinet: MeshInstance3D = Prop.single(self, "room/cabinet", CABINET)
	for place: int in RoomCatalog.drawers().size():
		var at: Vector3 = DRAWER_FIRST
		at.x += (place % 2) * DRAWER_STEP.x
		at.y -= floori(place / 2.0) * DRAWER_STEP.y
		var drawer: MeshInstance3D = Prop.single(cabinet, "room/drawer", at)
		_drawers.append(drawer)


func _open_drawer(place: int) -> void:
	last_drawer = place
	for index: int in _drawers.size():
		var out: float = DRAWER_FIRST.z + (DRAWER_OUT if index == place else 0.0)
		if Juice.reduced_motion:
			_drawers[index].position.z = out
		else:
			var tween: Tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tween.tween_property(_drawers[index], "position:z", out, OUT_SECONDS)
	for model: SmallModel in _models:
		model.queue_free()
	_models.clear()
	var boards: PackedStringArray = RoomCatalog.boards(place)
	for index: int in boards.size():
		var best: Dictionary = RoomProfile.best_solution(Save.data, boards[index], 0)
		var model: SmallModel = SmallModel.create(boards[index], str(best.get("code", "")))
		model.position = _place_of(index, boards.size())
		add_child(model)
		_models.append(model)
	_screen.show_drawer(place, last_board)


## Two rows when there are many, the shorter one in front.
static func _place_of(index: int, count: int) -> Vector3:
	var back: int = RoomScreen.in_back_row(count)
	var row: int = 0 if index < back else 1
	var in_row: int = back if row == 0 else count - back
	var column: int = index - row * back
	var middle: float = (in_row - 1) * 0.5
	return Vector3((column - middle) * COLUMN - 5.0, 0.0, FIRST_ROW + row * ROW)


func _leave() -> void:
	if is_from_airport:
		Session.play_career()
		SceneRouter.go_to_game()
	else:
		SceneRouter.go_to_menu()


func _point_at(index: int) -> void:
	for other: int in _models.size():
		_models[other].lift_up(other == index)


func _play(board: String, solution: String) -> void:
	last_board = board
	Session.play_board(board, solution)
	SceneRouter.go_to_game()
