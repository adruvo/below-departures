class_name PhoneView
extends ViewLayer
## The telephone on the wall beside the first desks. While somebody rings its lamp turns on, the
## handset jumps on its fork, and a sign over it can be seen from everywhere in the hall.

const BODY: String = "telephone/telephone"
const HANDSET: String = "telephone/handset"
const LAMP: String = "telephone/lamp"
## Beside the middle of the opening, over the floor, and out of the middle of its field.
const BESIDE: float = 1.75
const HEIGHT: float = 1.45
const TO_WALL: float = 0.42
const FORK: Vector3 = Vector3(0.2, 0.42, 0.0)
const TOP: Vector3 = Vector3(0.2, 0.61, 0.0)
const SIGN: float = 2.75
const PLATE: Vector2 = Vector2(1.15, 1.15)
const ICON: float = 0.8
## One ring and the rest after it, as long as the sound says them.
const RING: float = 1.1
const PAUSE: float = 2.9
const SHAKES: float = 58.0
const JUMP: float = 0.035
const TILT: float = 0.09
const GLOW: float = 5.0


class RingSign:
	extends FloatingSign

	func _init(at: Vector3) -> void:
		super()
		extent = PLATE
		_home = at


## Written by whoever knows who waits, see ThinkPause.
var is_ringing: bool = false:
	set(value):
		if value != is_ringing:
			is_ringing = value
			_since = 0.0
			_rest()

var _camera: Camera3D
var _handset: MeshInstance3D
var _light: StandardMaterial3D = StandardMaterial3D.new()
var _sign: RingSign
var _spot: Vector2 = Vector2.ZERO
var _since: float = 0.0


func set_up(stage: ViewStage) -> void:
	var airport: Airport = stage.airport
	_camera = stage.rig.camera if stage.rig != null else null
	var out: Vector2 = airport.outwards(0)
	var cell: Vector2i = airport.source_cell(0)
	var root: Node3D = Node3D.new()
	var along: Vector2 = out.orthogonal() * BESIDE
	root.position = (
		Floors.spot(cell, HEIGHT)
		+ Vector3(out.x, 0.0, out.y) * TO_WALL
		+ Vector3(along.x, 0.0, along.y)
	)
	root.rotation.y = -(-out).angle()
	add_child(root)
	_spot = Vector2(root.position.x, root.position.z)
	Prop.single(root, BODY, Vector3.ZERO)
	_handset = Prop.single(root, HANDSET, FORK)
	var lamp: MeshInstance3D = Prop.single(root, LAMP, TOP)
	_light.albedo_color = Tokens.GO
	_light.emission = Tokens.GO
	lamp.material_override = _light
	_sign = RingSign.new(root.position + Vector3.UP * (SIGN - HEIGHT))
	add_child(_sign)
	SignParts.plate(_sign, 0.0, PLATE, Tokens.GO)
	SignParts.picture(_sign, Ui.icon("telephone"), Vector3(0.0, 0.0, 0.02), ICON, Tokens.GO_INK)
	_rest()


## Real time: it rings on while the clock of the airport stands still.
func move(moment: ViewMoment) -> void:
	if not is_ringing:
		return
	var before: float = _since
	_since += moment.delta
	var turn: float = RING + PAUSE
	if before == 0.0 or floori(before / turn) != floori(_since / turn):
		Audio.play(&"telephone", _spot)
	var at: float = fmod(_since, turn)
	var share: float = sin(PI * at / RING) if at < RING else 0.0
	_light.emission_energy_multiplier = 1.0 + GLOW * share
	if not Juice.reduced_motion:
		_handset.position.y = FORK.y + JUMP * absf(sin(at * SHAKES * 0.5)) * share
		_handset.rotation.x = TILT * sin(at * SHAKES) * share
	var away: float = _camera.global_position.distance_to(_sign.global_position)
	_sign.face(_camera, away, moment.delta)


func _rest() -> void:
	_light.emission_enabled = is_ringing
	_handset.position = FORK
	_handset.rotation.x = 0.0
	_sign.make_room(Vector2.ZERO if is_ringing else SignLayout.NO_ROOM)
