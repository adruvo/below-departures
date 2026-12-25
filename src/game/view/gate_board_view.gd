class_name GateBoardView
extends ViewLayer
## A lit board over every gate: which flight loads here now or next, by color, symbol and code, and
## how much of it is on board. Pale until the gate opens. At night a second plate says how many bags
## a minute have to get there tomorrow. A gate on land that is not bought says that it is closed.

const AT: Vector3 = Vector3(0.5, 4.2, 0.72)
## The same on a table, where gates are on every side: a small one that turns with the camera.
const ON_TABLE: Vector3 = Vector3(0.5, 3.7, 0.5)
const SIZE_ON_TABLE: float = 0.72
const SIZE: Vector2 = Vector2(2.3, 1.0)
const FRAME: float = 0.12
const SYMBOL: float = 0.84
const CODE: float = 0.62
const BAR: float = 0.12
const LINE: float = 0.5
const LOAD: float = 0.4
const CLOSED: float = 0.44
## How much of its color a board keeps before the gate opens.
const PALE: float = 0.6
const COMING: PackedStringArray = ["expected", "arrived", "open"]


class Board:
	extends Node3D
	var flight: int = -1
	var plate: StandardMaterial3D
	var symbol: Sprite3D
	var code: Label3D
	var bar: MeshInstance3D
	var below: MeshInstance3D
	var words: Label3D
	var closed: Label3D
	## What it says: flight, phase, bags on board, colour, night, closed. The same is not
	## written again, that would cost time.
	var said: Array = []


var _airport: Airport
var _boards: Array[Board] = []
## Only on a table.
var _camera: Camera3D
var _turn: Turn = Turn.take()
## 1 where the land below a gate is still for sale. Empty when it has to be looked up again.
var _closed: PackedByteArray = PackedByteArray()


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport
	for stand: int in _airport.stand_count():
		_boards.append(_new_board(_airport.chute_cell(stand)))
	if stage.look.is_table():
		_camera = stage.rig.camera
		for board: Board in _boards:
			board.position += ON_TABLE - AT
			board.scale = Vector3.ONE * SIZE_ON_TABLE
	refresh()


func move(moment: ViewMoment) -> void:
	if _camera != null:
		for board: Board in _boards:
			board.rotation.y = _camera.global_rotation.y
	if _turn.is_due(moment.delta):
		refresh()


## Every gate shows the flight that leaves from it first.
func refresh() -> void:
	var next: Dictionary[int, Dictionary] = {}
	for state: Dictionary in _airport.flights():
		if not COMING.has(str(state["phase"])) or not Fields.flag(state, "is_known"):
			continue
		var stand: int = Fields.whole(state, "stand")
		var other: Dictionary = next.get(stand, {})
		if other.is_empty() or Fields.whole(state, "open") < Fields.whole(other, "open"):
			next[stand] = state
	if _closed.is_empty():
		_look_for_land()
	var is_night: bool = not _airport.is_day()
	var loads: Array = Fields.list(_airport.sim.forecast(), "gates") if is_night else []
	for stand: int in _boards.size():
		var state: Dictionary = next.get(stand, {})
		var paint: Color = Color.BLACK
		if not state.is_empty():
			paint = _airport.flight_color(Fields.whole(state, "id"))
		var news: Array = [state.get("id"), state.get("phase"), state.get("loaded"), paint]
		news.append_array([is_night, _closed[stand]])
		if news == _boards[stand].said and not is_night:
			continue
		_boards[stand].said = news
		_show(_boards[stand], state)
		var load: Dictionary = loads[stand] if is_night else {}
		_show_load(_boards[stand], load)
		if _closed[stand] == 1:
			_show_closed(_boards[stand])


func flight_at(stand: int) -> int:
	return _boards[stand].flight


func _show(board: Board, state: Dictionary) -> void:
	board.visible = not state.is_empty()
	if state.is_empty():
		board.flight = -1
		return
	board.flight = Fields.whole(state, "id")
	board.closed.visible = false
	board.symbol.visible = true
	board.code.visible = true
	var color: Color = _airport.flight_color(board.flight)
	var ink: Color = FlightColors.ink_on(color)
	if state["phase"] != "open":
		color = Palette.BACKGROUND.lerp(color, PALE)
		ink = Palette.TEXT
	board.plate.albedo_color = color
	board.symbol.texture = Symbols.of(_airport.flight_symbol(board.flight))
	board.symbol.modulate = ink
	board.code.text = str(_airport.flight_defs[board.flight]["code"])
	board.code.modulate = ink
	var share: float = Fields.number(state, "loaded") / maxf(Fields.number(state, "planned"), 1.0)
	board.bar.scale.x = maxf(SIZE.x * share, 0.001)
	board.bar.position.x = (board.bar.scale.x - SIZE.x) * 0.5


func _show_load(board: Board, load: Dictionary) -> void:
	var text: String = RateText.of_load(load) if not load.is_empty() else ""
	board.below.visible = not text.is_empty()
	board.words.visible = board.below.visible
	board.words.text = text
	Prop.fit(board.words, LOAD, SIZE.x * HallPlateView.INSIDE)


## Land may have been bought.
func refresh_books() -> void:
	_closed.clear()


func _look_for_land() -> void:
	for stand: int in _boards.size():
		var below: Vector2i = _airport.chute_cell(stand) + Vector2i.DOWN
		_closed.append(int(Land.for_sale(_airport, below) >= 0))


func _show_closed(board: Board) -> void:
	board.visible = true
	if board.flight < 0:
		board.plate.albedo_color = Palette.BACKGROUND
		board.bar.scale.x = 0.001
	for part: Node3D in [board.symbol, board.code]:
		part.visible = board.flight >= 0
	board.closed.visible = board.flight < 0


func _new_board(gate: Vector2i) -> Board:
	var board: Board = Board.new()
	board.position = Vector3(gate.x, 0.0, gate.y) + AT
	add_child(board)
	_quad(board, SIZE + Vector2.ONE * FRAME * 2.0, Vector3.ZERO, Palette.BACKGROUND_DEEP)
	var plate: MeshInstance3D = _quad(board, SIZE, Vector3(0.0, 0.0, 0.02), Palette.SURFACE)
	board.plate = plate.material_override
	board.symbol = SignParts.picture(
		board, Symbols.of(1), Vector3(-0.55, 0.04, 0.04), SYMBOL, Palette.TEXT
	)
	board.symbol.no_depth_test = false
	board.code = Prop.text(board, "", Vector3(0.5, 0.0, 0.04), CODE)
	var foot: Vector3 = Vector3(0.0, -SIZE.y * 0.5 + BAR * 0.5, 0.05)
	board.bar = _quad(board, Vector2(SIZE.x, BAR), foot, Palette.TEXT)
	var down: float = -(SIZE.y + LINE) * 0.5 - FRAME
	board.below = _quad(board, Vector2(SIZE.x, LINE), Vector3(0.0, down, 0.02), Palette.SURFACE)
	board.words = Prop.text(board, "", Vector3(0.0, down, 0.04), LOAD)
	var middle: Vector3 = Vector3(0.0, 0.0, 0.04)
	board.closed = Prop.words(board, "GATE_CLOSED", middle, CLOSED, Palette.TEXT_DIM)
	return board


func _quad(board: Board, size: Vector2, at: Vector3, color: Color) -> MeshInstance3D:
	var quad: MeshInstance3D = SignParts.plate(board, 0.0, size, color)
	quad.position = at
	var paint: StandardMaterial3D = quad.material_override
	paint.no_depth_test = false
	paint.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	return quad
