class_name GateBoardView
extends Node3D
## A lit board over every gate: which flight loads here now or next, by color, symbol and code, and
## how much of it is on board. Pale until the gate opens.

const AT: Vector3 = Vector3(0.5, 4.2, 0.72)
const SIZE: Vector2 = Vector2(2.3, 1.0)
const FRAME: float = 0.12
const SYMBOL: float = 0.84
const CODE: float = 0.62
const BAR: float = 0.12
const LOOK_SECONDS: float = 0.4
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


var _airport: Airport
var _boards: Array[Board] = []
var _until_look: float = 0.0


func set_up(airport: Airport) -> void:
	_airport = airport
	for stand: int in airport.stand_count():
		_boards.append(_new_board(airport.chute_cell(stand)))
	refresh()


func move(delta: float) -> void:
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = LOOK_SECONDS
		refresh()


## Every gate shows the flight that leaves from it first.
func refresh() -> void:
	var next: Dictionary[int, Dictionary] = {}
	for state: Dictionary in _airport.sim.flights():
		if not COMING.has(str(state["phase"])) or not Fields.flag(state, "is_known"):
			continue
		var stand: int = Fields.whole(state, "stand")
		var other: Dictionary = next.get(stand, {})
		if other.is_empty() or Fields.whole(state, "open") < Fields.whole(other, "open"):
			next[stand] = state
	for stand: int in _boards.size():
		var state: Dictionary = next.get(stand, {})
		_show(_boards[stand], state)


func flight_at(stand: int) -> int:
	return _boards[stand].flight


func _show(board: Board, state: Dictionary) -> void:
	board.visible = not state.is_empty()
	if state.is_empty():
		board.flight = -1
		return
	board.flight = Fields.whole(state, "id")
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
	return board


func _quad(board: Board, size: Vector2, at: Vector3, color: Color) -> MeshInstance3D:
	var quad: MeshInstance3D = SignParts.plate(board, 0.0, size, color)
	quad.position = at
	var paint: StandardMaterial3D = quad.material_override
	paint.no_depth_test = false
	paint.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	return quad
