class_name TroubleView
extends ViewLayer
## Makes the trouble of the day visible where it is: a sign at the gate that moved, smoke over a
## tired motor or what lies on the belt instead, pickets in front of closed desks. Fog and football
## teams are up to the light and the crowd.

const PICKETS: int = 6
const PICKET_LOOKS: int = 3
const PICKET_AWAY: float = 1.75
const PICKET_GAP: float = 0.8
const PICKET_BEAT: float = 5.0
const SIGN_HEIGHT: float = 2.7
## What lies on a belt instead of the smoke of its motor, by incident.
const OBSTACLES: Dictionary[String, String] = {"flamingo": "finds/flamingo_ring"}

var _airport: Airport
var _gate_sign: Node3D = Node3D.new()
var _smokes: Array[MotorSmoke] = []
var _pickets: Array[MultiMesh] = []
var _picket_hall: Node3D = Node3D.new()
## The desks that are closed right now, empty when all are open.
var _closed: Dictionary = {}
var _time: float = 0.0


func _init() -> void:
	add_child(_gate_sign)
	add_child(_picket_hall)


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport
	for look: int in PICKET_LOOKS:
		var places: Array[Transform3D] = []
		places.resize(int(PICKETS / float(PICKET_LOOKS)))
		_pickets.append(Prop.many(_picket_hall, "picket_%d" % look, places))
	# One is ready from the start: making it takes longer than a frame has.
	_add_smoke()
	rebuild()


## Reads again what is wrong. Called when the day or the machine changed.
func rebuild() -> void:
	for old: Node in _gate_sign.get_children():
		old.queue_free()
	for change: Dictionary in Incidents.effects(_airport, "other_gate"):
		_hang_gate_sign(change)
	var failing: Array = _airport.sim.failing()
	while _smokes.size() < failing.size():
		_add_smoke()
	for index: int in _smokes.size():
		if index < failing.size():
			var belt: Dictionary = failing[index]
			var obstacle: String = OBSTACLES.get(belt["by"], "")
			_smokes[index].put_on(Fields.cell(belt), obstacle)
			_smokes[index].stops_at = Fields.number(belt, "at") / Airport.TICKS_PER_SECOND
		else:
			_smokes[index].put_out()
	_closed = closed_desks(_airport)
	_picket_hall.visible = not _closed.is_empty()


func _add_smoke() -> void:
	_smokes.append(MotorSmoke.new())
	add_child(_smokes[-1])


func handle(event: Dictionary) -> void:
	if event["type"] == "incident" or event["type"] == "answered":
		rebuild()


func move(moment: ViewMoment) -> void:
	_time += moment.seconds
	for smoke: MotorSmoke in _smokes:
		smoke.move(moment, _time, _airport.now())
	if _picket_hall.visible:
		_walk_pickets()


## The strike that goes on right now, empty when everybody works.
static func closed_desks(airport: Airport) -> Dictionary:
	for closed: Dictionary in Incidents.effects(airport, "close_desks"):
		if Incidents.is_now(airport, closed):
			return closed
	return {}


func _walk_pickets() -> void:
	var hall: int = Fields.whole(_closed, "hall")
	var out: Vector2 = _airport.outwards(hall)
	var opening: Vector2 = Vector2(Floors.flat(_airport.source_cell(hall))) + Vector2(0.5, 0.5)
	var level: float = DayLight.LEVEL if out == Vector2.LEFT else 0.0
	for index: int in PICKETS:
		var beat: float = _time * PICKET_BEAT + index * 1.7
		var away: float = PICKET_AWAY + (index % 2) * 0.5
		var along: float = (index - (PICKETS - 1) * 0.5) * PICKET_GAP
		var spot: Vector2 = opening + out * (0.5 + away) + out.orthogonal() * along
		var at: Vector3 = Vector3(spot.x, level + absf(sin(beat)) * 0.09, spot.y)
		var place: Transform3D = Prop.turned(at, rad_to_deg(-out.angle()) + 14.0 * sin(beat * 0.5))
		_pickets[index % PICKET_LOOKS].set_instance_transform(
			int(index / float(PICKET_LOOKS)), place
		)


## Hangs over the gate where the plane does not stand: its flight, an arrow, the new number.
func _hang_gate_sign(change: Dictionary) -> void:
	var flight: int = Fields.whole(change, "flight")
	var code: String = str(_airport.flight_defs[flight]["code"])
	var gate: String = Doors.short(_airport, Fields.whole(change, "to"))
	var cell: Vector2i = _airport.chute_cell(Fields.whole(change, "from"))
	var board: MeshInstance3D = Prop.single(
		_gate_sign, "gate_notice", Vector3(cell.x + 0.5, SIGN_HEIGHT, cell.y + 0.9)
	)
	Prop.paint(board, _airport.flight_color(flight))
	var words: Label3D = Prop.text(
		board, "%s > %d" % [code, gate], Vector3(0.0, 0.0, 0.07), 0.5, Palette.TEXT
	)
	words.outline_size = 24
	words.outline_modulate = Color(0.05, 0.04, 0.03)
