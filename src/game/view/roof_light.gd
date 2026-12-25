class_name RoofLight
extends ViewLayer
## The hall lies below: by day it gets only a part of the open light, and through the windows of a
## roof that the picture leaves out falls the sun. The windows are a picture that repeats, drawn by
## art/light/roofs.py; `roof` in the look of an airport names it and says how strong both are.
## The shaders work out the rest, see roof_light.gdshaderinc.

const PICTURES: String = "res://assets/textures/roofs/%s.png"
## A low sun would push the light of a window out of the hall. It leans no further than this, in
## fields for every field it falls.
const LEAN: float = 1.3
## Of the light through the windows this much is left while the sun is low.
const LOW: float = 0.6
## Of the light of the lamps this much is back by then.
const AT_DUSK: float = 0.9
## Bags get this much more light at night, so that dark coats stand out from dark belts.
const BAGS_AT_NIGHT: float = 1.5
## The size of a hall that no place is in.
const NO_HALL: Vector2 = Vector2(-9.0, -9.0)
const NORTH: float = 5.0
## This much of the night sky reaches the floor of the hall. The lamps do the rest.
const NIGHT: Vector3 = Vector3(0.5, 0.55, 0.7)
## Codes of SimWorld.ground: the floor of the hall that belongs to the player.
const USABLE: int = 2

var _airport: Airport
var _shade: Vector3
var _window: Vector3
## What northern lights send through the windows at night.
var _north: Vector3 = Vector3.ZERO
var _bags: Vector2
## What is left of the lamps by day, on everything but the bags.
var _lamps: float
var _size: Vector2
var _hall: Image
var _texture: ImageTexture


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport
	var look: AirportLook = stage.look
	var roof: Dictionary = look.group("roof")
	_shade = _light_of(look.color("shade", "roof"), look.number("dim", "roof", 1.0))
	_window = _light_of(look.color("window", "roof"), look.number("sun", "roof", 1.0))
	_bags = Vector2(look.number("bags", "roof", 1.0), look.number("bags_in_sun", "roof", 0.1))
	if look.number("aurora", "land", 0.0) > 0.0:
		_north = _light_of(look.color("aurora_low", "land"), NORTH)
	_lamps = look.number("lamps", "roof", 1.0)
	_size = Vector2(_pair(roof, "size"))
	RenderingServer.global_shader_parameter_set(
		&"roof_windows", load(PICTURES % str(roof["windows"]))
	)
	RenderingServer.global_shader_parameter_set(&"contact", look.number("contact", "roof", 0.5))
	_read_hall()


func rebuild() -> void:
	_read_hall()


func refresh_land() -> void:
	_read_hall()


func move(moment: ViewMoment) -> void:
	var day: float = moment.day
	var sun: float = day * lerpf(1.0, LOW, moment.dusk)
	RenderingServer.global_shader_parameter_set(&"below_shade", NIGHT.lerp(_shade, day))
	var windows: Vector3 = _window * sun + _north * (1.0 - day)
	RenderingServer.global_shader_parameter_set(&"below_window", windows)
	RenderingServer.global_shader_parameter_set(
		&"below_bag", Vector2(lerpf(BAGS_AT_NIGHT, _bags.x, day), _bags.y * sun)
	)
	var lamps: float = lerpf(_lamps, AT_DUSK, moment.dusk)
	RenderingServer.global_shader_parameter_set(&"below_lamps", lerpf(1.0, lamps, day))
	var lean: Vector2 = moment.sun_way.limit_length(LEAN)
	RenderingServer.global_shader_parameter_set(
		&"roof_way", Vector4(1.0 / _size.x, 1.0 / _size.y, lean.x, lean.y)
	)


## No hall anywhere: the same light falls on everything, as on the table of the Model Room.
func open_all() -> void:
	_hall.fill(Color(0.0, 0.0, 0.0, 0.0))
	_texture.update(_hall)
	RenderingServer.global_shader_parameter_set(&"floor_size", NO_HALL)


func _read_hall() -> void:
	_hall = hall_of(_airport)
	if _texture == null:
		_texture = ImageTexture.create_from_image(_hall)
		RenderingServer.global_shader_parameter_set(&"hall_map", _texture)
	else:
		_texture.update(_hall)


## For every field of the hall: whether a machine or a pillar stands on it, which leaves a dark rim
## on the floor around it, and whether there is a roof over it at all.
static func hall_of(airport: Airport) -> Image:
	var size: Vector2i = airport.size
	var free: PackedByteArray = airport.sim.free_ground()
	var ground: PackedByteArray = airport.sim.ground()
	var court: Rect2 = airport.court()
	var fields: PackedByteArray = PackedByteArray()
	fields.resize(size.x * size.y * 2)
	for index: int in size.x * size.y:
		var is_open: bool = court.has_point(Vector2(index % size.x, int(index / float(size.x))))
		fields[index * 2] = 255 if free[index] == 0 and ground[index] == USABLE else 0
		fields[index * 2 + 1] = 0 if is_open else 255
	var hall: Image = Image.create_from_data(size.x, size.y, false, Image.FORMAT_RG8, fields)
	# The coarser pictures are what a wide, soft shade is read from.
	hall.generate_mipmaps()
	return hall


static func _light_of(color: Color, strength: float) -> Vector3:
	return Vector3(color.r, color.g, color.b) * strength


static func _pair(values: Dictionary, key: String) -> Vector2:
	var pair: Array = Fields.list(values, key)
	var x: float = pair[0]
	var y: float = pair[1]
	return Vector2(x, y)
