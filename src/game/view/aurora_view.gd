class_name AuroraView
extends Node3D
## Northern lights over the apron: curtains that wander through the night, and lights below them
## that give the planes their colour. The ground gets its part in apron.gdshader.

## Curtains hang this far beyond both ends of the apron.
const BEYOND: float = 26.0
const CURTAINS: int = 3
## Bends of a curtain per tile.
const FINENESS: float = 1.2
## One light for so many tiles, high over the planes.
const LIGHT_EVERY: float = 15.0
const LIGHT_AT: Vector3 = Vector3(0.0, 9.5, -11.0)
const LIGHT_RANGE: float = 21.0
const LIGHT_POWER: float = 10.0

var _low: Color
var _high: Color
var _strength: float
var _night: float = 0.0
var _time: float = 0.0
var _lights: Array[OmniLight3D] = []


func set_up(width: float, look: AirportLook) -> void:
	_low = look.color("aurora_low", "land")
	_high = look.color("aurora_high", "land")
	_strength = look.number("aurora", "land", 1.0)
	position.y = DayLight.LEVEL
	var from: float = -GroundView.WEST - BEYOND
	var length: float = width + BEYOND - from
	for curtain: int in CURTAINS:
		_hang(curtain, from, length)
	var count: int = ceili(width / LIGHT_EVERY)
	for index: int in count:
		var light: OmniLight3D = OmniLight3D.new()
		light.omni_range = LIGHT_RANGE
		light.light_specular = 0.3
		light.position = LIGHT_AT + Vector3.RIGHT * (index + 0.5) * width / count
		add_child(light)
		_lights.append(light)


## `day` is 1 at noon and 0 at night.
func show_day(day: float) -> void:
	_night = 1.0 - day
	visible = _night > 0.01


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	for index: int in _lights.size():
		var light: OmniLight3D = _lights[index]
		var share: float = 0.5 + 0.5 * sin(_time * 0.23 + index * 2.1)
		light.light_color = _low.lerp(_high, share * 0.75)
		var pulse: float = 0.75 + 0.25 * sin(_time * 0.41 + index * 1.3)
		light.light_energy = LIGHT_POWER * _strength * _night * pulse
		light.position.z = LIGHT_AT.z + 4.0 * sin(_time * 0.12 + index * 1.7)


func _hang(curtain: int, from: float, length: float) -> void:
	var strip: PlaneMesh = PlaneMesh.new()
	strip.orientation = PlaneMesh.FACE_Z
	strip.size = Vector2(length, 1.0)
	strip.subdivide_width = int(length * FINENESS)
	strip.subdivide_depth = 5
	var light: ShaderMaterial = Materials.fresh("aurora")
	light.set_shader_parameter("curtain", curtain)
	light.set_shader_parameter("aurora_low", _low)
	light.set_shader_parameter("aurora_high", _high)
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = strip
	node.material_override = light
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position.x = from + length * 0.5
	# The shader moves the strip far away from where the mesh lies.
	node.custom_aabb = AABB(Vector3(-length * 0.5, 0.0, -48.0), Vector3(length, 30.0, 50.0))
	add_child(node)
