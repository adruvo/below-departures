class_name HallPlateView
extends ViewLayer
## A plate over every opening that bags come out of: which hall it is, and at night how many bags a
## minute it will send tomorrow. Red when the belt behind it takes less than that. The board and
## the contracts name the same halls.

const HEIGHT: float = 2.75
## On a table nothing is in front of the housing of a hall but the sign above it.
const HEIGHT_ON_TABLE: float = 4.1
const SIZE: Vector2 = Vector2(2.3, 0.72)
const LINE: float = 0.5
const NAME: float = 0.5
const LOAD: float = 0.4
const STALLS: float = 0.34
## Share of a plate that letters may take.
const INSIDE: float = 0.9
## The plate turns with the camera and must not cut into the wall behind it.
const FROM_WALL: float = 1.3
## A little more than the belt takes is no trouble, the queue is gone in a minute.
const TOLERANCE: float = 1.1


class Plate:
	extends Node3D
	var cell: Vector2i
	var below: MeshInstance3D
	var words: Label3D
	## What stands upstairs in front of the desks, where something can.
	var stalls: Label3D
	var strip: MeshInstance3D
	var title: Label3D


## Off in the menu, where nobody plans anything.
var is_wanted: bool = true

var _airport: Airport
var _book: HallBook
## So far in front of its opening each of them hangs.
var _away: float = FROM_WALL
var _height: float = HEIGHT
var _camera: Camera3D
var _plates: Array[Plate] = []
var _turn: Turn = Turn.take()
var _floor: int = 0
## The names are written in this one.
var _language: String = ""


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport
	_book = HallBook.new(_airport, null)
	# On a table no wall is behind them.
	if stage.look.is_table():
		_away = 0.0
		_height = HEIGHT_ON_TABLE
	_camera = stage.rig.camera if stage.rig != null else null
	for hall: int in _airport.source_count():
		_plates.append(_new_plate(hall))
	if not _plates.is_empty():
		_plates[0].add_to_group(PicturePreview.SPOT)
	refresh()


func show_floor(floor: int) -> void:
	_floor = floor
	refresh()


func move(moment: ViewMoment) -> void:
	visible = is_wanted
	if _turn.is_due(moment.delta):
		refresh()
	var yaw: float = _camera.global_rotation.y
	for plate: Plate in _plates:
		plate.rotation.y = yaw
		_hide_when_cut(plate)


func refresh() -> void:
	var is_new: bool = _language != TranslationServer.get_locale()
	_language = TranslationServer.get_locale()
	var is_night: bool = not _airport.is_day()
	var loads: Array = Fields.list(_airport.sim.forecast(), "halls") if is_night else []
	for hall: int in _plates.size():
		var plate: Plate = _plates[hall]
		if is_new:
			plate.title.text = Halls.title(_airport, hall).to_upper()
			Prop.fit(plate.title, NAME, SIZE.x * INSIDE)
		plate.visible = Floors.of(plate.cell) == _floor
		var load: Dictionary = loads[hall] if is_night else {}
		_show_load(plate, hall, load)
		plate.stalls.text = _book.words(hall) if is_night else ""
		plate.stalls.visible = not plate.stalls.text.is_empty()
		plate.strip.visible = plate.stalls.visible
		Prop.fit(plate.stalls, STALLS, SIZE.x * INSIDE)


## Half a name says nothing.
func _hide_when_cut(plate: Plate) -> void:
	var view: Rect2 = get_viewport().get_visible_rect().grow(1.0)
	var side: Vector3 = plate.global_basis.x * SIZE.x * 0.5
	var is_there: bool = not _camera.is_position_behind(plate.global_position)
	for edge: Vector3 in [-side, side]:
		var at: Vector2 = _camera.unproject_position(plate.global_position + edge)
		is_there = is_there and view.has_point(at)
	plate.visible = is_there and Floors.of(plate.cell) == _floor


## The hall whose plate is at a place of the picture, or -1.
func hall_at(at: Vector2) -> int:
	for hall: int in _plates.size():
		var plate: Plate = _plates[hall]
		if plate.is_visible_in_tree() and _box_of(plate).has_point(at):
			return hall
	return -1


## Where the plates are in the picture: no other sign lies on them.
func boxes() -> Array[Rect2]:
	var there: Array[Rect2] = []
	for plate: Plate in _plates:
		if plate.is_visible_in_tree() and not _camera.is_position_behind(plate.global_position):
			there.append(_box_of(plate))
	return there


func _box_of(plate: Plate) -> Rect2:
	var top: Vector3 = plate.global_basis * Vector3(SIZE.x, SIZE.y, 0.0) * 0.5
	var low: float = SIZE.y * 0.5 + (2.0 * LINE if not plate.stalls.text.is_empty() else 0.0)
	var bottom: Vector3 = plate.global_basis * Vector3(-SIZE.x * 0.5, -low, 0.0)
	var from: Vector2 = _camera.unproject_position(plate.global_position + bottom)
	return Rect2(from, Vector2.ZERO).expand(_camera.unproject_position(plate.global_position + top))


func words_of(hall: int) -> String:
	return _plates[hall].words.text if _plates[hall].below.visible else ""


func _show_load(plate: Plate, hall: int, load: Dictionary) -> void:
	var text: String = RateText.of_load(load) if not load.is_empty() else ""
	plate.below.visible = not text.is_empty()
	plate.words.visible = plate.below.visible
	plate.words.text = text
	Prop.fit(plate.words, LOAD, SIZE.x * INSIDE)
	if text.is_empty():
		return
	var takes: float = _rate_behind(hall)
	var is_short: bool = takes > 0.0 and Fields.number(load, "peak") > takes * TOLERANCE
	plate.words.modulate = Palette.negative() if is_short else Palette.TEXT


## Bags a minute that the first belt behind an opening takes, 0 when there is none.
func _rate_behind(hall: int) -> float:
	var way: Vector2i = Vector2i(-_airport.outwards(hall))
	var part: Dictionary = _airport.sim.part_at(_airport.source_cell(hall) + way)
	return Fields.number(part, "rate") if part.get("rate") != null else 0.0


func _new_plate(hall: int) -> Plate:
	var plate: Plate = Plate.new()
	plate.cell = _airport.source_cell(hall)
	var into_hall: Vector2 = -_airport.outwards(hall) * _away
	plate.position = Floors.spot(plate.cell, _height) + Vector3(into_hall.x, 0.0, into_hall.y)
	add_child(plate)
	_solid(SignParts.plate(plate, 0.0, SIZE, Palette.BACKGROUND_DEEP))
	plate.title = Prop.text(plate, "", Vector3(0.0, 0.0, 0.03), NAME)
	plate.below = _solid(SignParts.plate(plate, 0.0, Vector2(SIZE.x, LINE), Palette.SURFACE))
	var down: float = -(SIZE.y + LINE) * 0.5
	plate.below.position.y = down
	plate.words = Prop.text(plate, "", Vector3(0.0, down, 0.03), LOAD)
	# A strip is a stretched mesh. Letters below it would be stretched as well.
	plate.strip = _solid(SignParts.plate(plate, 0.0, Vector2(SIZE.x, LINE), Tokens.KRAFT))
	plate.strip.position.y = down - LINE
	plate.stalls = Prop.text(plate, "", Vector3(0.0, down - LINE, 0.03), STALLS)
	plate.stalls.modulate = Tokens.INK
	return plate


## Things of the hall may stand in front of it, unlike the signs that float over the machine.
static func _solid(plate: MeshInstance3D) -> MeshInstance3D:
	var paint: StandardMaterial3D = plate.material_override
	paint.no_depth_test = false
	paint.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	return plate
