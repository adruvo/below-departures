class_name WarmCat
extends ViewLayer
## The cat of the harbour sleeps on a scanner, because scanners are warm. It breathes, no more.

const CAT: String = "finds/cat"
const BREATH: float = 1.7
const DEPTH: float = 0.035
## From the first cell of a scanner to the end with the warm vents. The sign stays free.
const TO_THE_VENTS: float = 2.0
const HEIGHT: float = 1.24

var told: Dictionary = {}

var _airport: Airport
var _cat: MeshInstance3D
var _floor: int = 0
var _time: float = 0.0


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport
	_cat = Prop.single(self, CAT, Vector3.ZERO, 25.0)
	rebuild()


func rebuild() -> void:
	_lie_down()


func is_there() -> bool:
	return _cat.visible


func move(moment: ViewMoment) -> void:
	if moment.floor != _floor:
		_floor = moment.floor
		_lie_down()
	_time += moment.delta
	_cat.scale.y = 1.0 + DEPTH * sin(_time * BREATH)


## On the northernmost scanner of the floor on show, because the walls of the south hide what is
## behind them. Without one the cat is somewhere else.
func _lie_down() -> void:
	var warmest: Dictionary = {}
	for scanner: Dictionary in _airport.sim.parts_of(PartCatalog.index_of("scanner")):
		var cell: Vector2i = Fields.cell(scanner)
		if Floors.of(cell) == _floor:
			if warmest.is_empty() or cell.y < Fields.cell(warmest).y:
				warmest = scanner
	_cat.visible = not warmest.is_empty()
	if not _cat.visible:
		return
	var along: Vector2 = -Airport.OUTWARDS[str(warmest["dir"])] * TO_THE_VENTS
	var spot: Vector3 = Floors.spot(Fields.cell(warmest), HEIGHT)
	_cat.position = spot + Vector3(along.x, 0.0, along.y)
