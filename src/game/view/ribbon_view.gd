class_name RibbonView
extends ViewLayer
## The one bag somebody asks for. It has a ribbon and looks like no other, so it is not among the
## bags of BagView.

const MODELS: Dictionary[String, String] = {
	"trolley": "keepsakes/quill_trolley",
	"instrument": "keepsakes/violin_case",
	"pet_crate": "keepsakes/crate_eleven",
}
const RIBBON: String = "keepsakes/ribbon"
## Share of the way to its place that a bag makes in a second, so that it runs between two beats.
const PULL: float = 24.0
## Fields after which it did not run there but was put there.
const LEAP: float = 1.5

var _airport: Airport
## By flight.
var _bags: Dictionary[int, Node3D] = {}


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport


func move(moment: ViewMoment) -> void:
	var there: Dictionary[int, bool] = {}
	for bag: Dictionary in _airport.sim.ribbons():
		var flight: int = bag["flight"]
		var at: Vector3 = bag["at"]
		var way: Vector3 = bag["dir"]
		there[flight] = true
		var is_new: bool = not _bags.has(flight)
		if is_new:
			_bags[flight] = _make(str(bag["kind"]))
		var node: Node3D = _bags[flight]
		at.y += BagView.BELT_HEIGHT
		if is_new or node.position.distance_to(at) > LEAP:
			node.position = at
		node.position = node.position.lerp(at, minf(moment.delta * PULL, 1.0))
		node.rotation.y = lerp_angle(
			node.rotation.y, -atan2(way.z, way.x), minf(moment.delta * PULL, 1.0)
		)
	for flight: int in _bags.keys():
		if not there.has(flight):
			_bags[flight].queue_free()
			_bags.erase(flight)


## The bags on show, by flight.
func bags() -> Dictionary[int, Node3D]:
	return _bags


func _make(kind: String) -> Node3D:
	var bag: Node3D = Node3D.new()
	add_child(bag)
	var body: MeshInstance3D = Prop.single(bag, MODELS[kind], Vector3.ZERO)
	Prop.single(bag, RIBBON, Vector3(0.0, body.mesh.get_aabb().end.y, 0.0))
	return bag
