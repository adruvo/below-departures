class_name FalconFlight
extends ViewLayer
## A falcon sits on a mast over the apron, and now and then it glides in a circle to the next one.

const SITS: float = 40.0
const GLIDES: float = 9.0
## Beside the lamps, on top of the arm.
const MAST: Vector3 = Vector3(3.0, 0.0, -0.3)
const WIDE: float = 7.0
const LEAN: float = 0.45

var told: Dictionary = {}

var _airport: Airport
var _masts: PackedVector3Array = PackedVector3Array()
var _sitting: MeshInstance3D
var _flying: MeshInstance3D


func set_up(stage: ViewStage) -> void:
	var top: float = ModelLibrary.building("mast").get_aabb().end.y
	for stand: int in mini(stage.airport.stand_count(), 5):
		var column: float = RampPlaces.column(stage.airport.chute_cell(stand))
		var x: float = minf(column + MAST.x, stage.airport.size.x - 0.7)
		_masts.append(Vector3(x, RampPlaces.LEVEL + top, MAST.z))
	_sitting = Prop.single(self, "finds/falcon_sits", _masts[0], 60.0)
	_flying = Prop.single(self, "finds/falcon_flies", _masts[0])
	_airport = stage.airport


func move(_moment: ViewMoment) -> void:
	var now: float = _airport.now()
	var turn: int = int(now / (SITS + GLIDES))
	var since: float = now - turn * (SITS + GLIDES)
	var from: Vector3 = _masts[turn % _masts.size()]
	var to: Vector3 = _masts[(turn + 1) % _masts.size()]
	var is_sitting: bool = since < SITS
	_sitting.visible = is_sitting
	_flying.visible = not is_sitting
	if is_sitting:
		# It looks one way for a while, then the other.
		var glance: float = sin(now * 0.4)
		_sitting.position = from
		_sitting.rotation.y = 1.0 + 0.7 * signf(glance) * smoothstep(0.6, 0.9, absf(glance))
		return
	var share: float = (since - SITS) / GLIDES
	var here: Vector3 = _on_way(from, to, share)
	var next: Vector3 = _on_way(from, to, share + 0.01)
	var way: Vector3 = next - here
	_flying.position = here
	_flying.basis = (
		Basis(Vector3.UP, atan2(-way.z, way.x)) * Basis(Vector3.RIGHT, -LEAN * sin(share * PI))
	)


## Out over the planes and back in a bow. High enough for every tail.
static func _on_way(from: Vector3, to: Vector3, share: float) -> Vector3:
	var smooth: float = smoothstep(0.0, 1.0, share)
	var at: Vector3 = from.lerp(to, smooth)
	at.z -= WIDE * sin(PI * smooth)
	at.y += 2.6 * sin(PI * smooth)
	return at
