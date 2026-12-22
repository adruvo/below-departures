class_name FlowOverlay
extends Node
## Pictures over the airport that answer one question each: where do bags stand, and which bags
## miss their plane? The world turns grey, only the answer keeps its color.

signal changed(mode: Mode)

enum Mode { NONE, HEAT, LATE }

const REFRESH_SECONDS: float = 1.0
const SAMPLES_PER_SECOND: float = 2.0
## Standing this share of the day is as bad as it gets.
const WORST: float = 0.6
## A day that has just begun has seen too little to judge.
const LEAST_SECONDS: float = 30.0
const FADE: float = 4.0

var mode: Mode = Mode.NONE

var _airport: Airport
var _share: float = 0.0
var _heat: float = 0.0
var _until_refresh: float = 0.0


func set_up(airport: Airport) -> void:
	_airport = airport
	RenderingServer.global_shader_parameter_set(&"floor_size", Vector2(airport.size))
	_write()


func _exit_tree() -> void:
	_share = 0.0
	_heat = 0.0
	_write()


func toggle(wanted: Mode) -> void:
	show_mode(Mode.NONE if mode == wanted else wanted)


func show_mode(wanted: Mode) -> void:
	mode = wanted
	if mode == Mode.HEAT:
		_refresh_heat()
	changed.emit(mode)


## Late bags on the belts right now.
func late_count() -> int:
	return _airport.sim.late_count()


func _process(delta: float) -> void:
	var share: float = 0.0 if mode == Mode.NONE else 1.0
	var heat: float = 1.0 if mode == Mode.HEAT else 0.0
	if _share != share or _heat != heat:
		_share = move_toward(_share, share, delta * FADE)
		_heat = move_toward(_heat, heat, delta * FADE)
		_write()
	_until_refresh -= delta
	if mode == Mode.HEAT and _until_refresh <= 0.0:
		_refresh_heat()


func _write() -> void:
	RenderingServer.global_shader_parameter_set(&"overlay_share", _share)
	RenderingServer.global_shader_parameter_set(&"heat_share", _heat)


func _refresh_heat() -> void:
	_until_refresh = REFRESH_SECONDS
	var seconds: float = _airport.now()
	if not _airport.is_day():
		seconds = Fields.number(_airport.map, "day_seconds")
	var most: float = maxf(seconds, LEAST_SECONDS) * SAMPLES_PER_SECOND * WORST
	var bytes: PackedByteArray = PackedByteArray()
	for samples: int in _airport.sim.heat():
		bytes.append(int(255.0 * minf(samples / most, 1.0)))
	var picture: Image = Image.create_from_data(
		_airport.size.x, _airport.size.y * _airport.floors, false, Image.FORMAT_R8, bytes
	)
	RenderingServer.global_shader_parameter_set(
		&"heat_map", ImageTexture.create_from_image(picture)
	)
