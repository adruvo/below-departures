class_name ApronView
extends ViewLayer
## What always stands around the apron: scenery, trees, small plants. What moves there is RampView.

const LEVEL: float = DayLight.LEVEL
## The row of trees at the back starts here and keeps this far from what stands in it.
const TREES: float = -20.0
const TREE_GAP: float = 5.0
## Half the width of the runway and its lights.
const RUNWAY_ROOM: float = 3.6

var _airport: Airport
var _scenery: SceneryView


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport
	_build_scenery(stage.look)


func move(moment: ViewMoment) -> void:
	_scenery.move(moment.seconds)


func _build_scenery(look: AirportLook) -> void:
	_scenery = SceneryView.of(look.scenery(), _airport.size.x)
	add_child(_scenery)
	var standing: Array[float] = []
	for thing: Dictionary in look.things_outside():
		var at: Vector2 = AirportLook.place_of(thing, _airport.size.x)
		if at.y < TREES:
			standing.append(at.x)
	_plant_trees(look, standing)
	_scatter_growth(look)


## A row along the back, with gaps for what stands there, and one down the west side.
func _plant_trees(look: AirportLook, standing: Array[float]) -> void:
	if look.trees.is_empty():
		return
	var kinds: Array[Array] = []
	for model: String in look.trees:
		var none: Array[Transform3D] = []
		kinds.append(none)
	for index: int in int(_airport.size.x / 1.9):
		var at: Vector3 = Vector3(-15.0 + index * 2.1, LEVEL, -23.4 + fposmod(index * 1.7, 2.2))
		if standing.any(func(x: float) -> bool: return absf(at.x - x) < TREE_GAP):
			continue
		var tree: Transform3D = Prop.turned(at, index * 71.0, 0.85 + fposmod(index * 0.37, 0.6))
		kinds[index % kinds.size()].append(tree)
	for index: int in 7:
		kinds[-1].append(Prop.turned(Vector3(-16.6, LEVEL, -20.0 + index * 3.1), index * 50.0, 1.1))
	for kind: int in kinds.size():
		var places: Array[Transform3D] = kinds[kind]
		Prop.many(self, look.trees[kind], places)


## Small plants all over the land, around everything that stands there.
func _scatter_growth(look: AirportLook) -> void:
	var growth: Dictionary = look.growth()
	if growth.is_empty():
		return
	var models: Array = Fields.list(growth, "models")
	var kinds: Array[Array] = []
	for model: String in models:
		var none: Array[Transform3D] = []
		kinds.append(none)
	var w: float = _airport.size.x + look.number("yard", "land", 0.0)
	var north: float = -look.number("depth", "land", GroundView.APRON)
	var land: Rect2 = Rect2(-GroundView.WEST, north, w + GroundView.WEST, TREES - north).grow(-0.8)
	var blocked: Array[Rect2] = _blocked_land(look, land)
	var step: float = sqrt(Fields.number(growth, "fields"))
	for index: int in int(land.get_area() / step / step):
		var share: Vector2 = Vector2(fposmod(index * 0.7549, 1.0), fposmod(index * 0.5698, 1.0))
		var at: Vector2 = land.position + share * land.size
		if blocked.any(func(area: Rect2) -> bool: return area.has_point(at)):
			continue
		var plant: Transform3D = Prop.turned(
			Vector3(at.x, LEVEL, at.y), index * 77.0, 0.7 + fposmod(index * 0.37, 0.7)
		)
		kinds[index % kinds.size()].append(plant)
	for kind: int in kinds.size():
		var places: Array[Transform3D] = kinds[kind]
		Prop.many(self, str(models[kind]), places)


## Where nothing may grow: under the scenery and the landmarks to come, in the water, on the runway.
func _blocked_land(look: AirportLook, land: Rect2) -> Array[Rect2]:
	var blocked: Array[Rect2] = []
	for thing: Dictionary in look.things_outside():
		blocked.append(SceneryView.area_of(thing, _airport.size.x).grow(0.2))
	for pool: Vector4 in look.pools(_airport.size.x, GroundView.MOST_POOLS):
		blocked.append(Rect2(pool.x - pool.z, pool.y - pool.w, pool.z * 2.0, pool.w * 2.0))
	var runway: float = look.number("runway", "land", -1000.0)
	blocked.append(Rect2(land.position.x, runway - RUNWAY_ROOM, land.size.x, RUNWAY_ROOM * 2.0))
	return blocked
