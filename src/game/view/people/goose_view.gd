class_name GooseView
extends ViewLayer
## Harold on a belt. He sits where he was put, looks at whoever built it, and nothing passes.

const GOOSE: String = "finds/goose"
## So high the rubber of a belt is.
const RUBBER: float = 0.44
const SIZE: float = 1.9

var _airport: Airport
var _figures: Figures
var _goose: Figure


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport
	var size: Vector2i = _airport.size
	_figures = Figures.inside(
		AABB(Vector3.ZERO, Vector3(size.x, Floors.HEIGHT * stage.airport.floors + 1.0, size.y))
	)
	add_child(_figures)
	_figures.add_model(GOOSE, 1)
	# A day that was saved while he sat there.
	for incident: Dictionary in stage.airport.sim.incidents():
		if Fields.flag(incident, "is_person"):
			_sit_again(Fields.list(incident, "effects"))


func handle(event: Dictionary) -> void:
	if event["type"] == "day_ended":
		_leave()
	if event["type"] != "incident" or event["effect"]["do"] != "sit":
		return
	# Whoever searches a belt for his rings is no goose.
	if not Incidents.is_person(_airport, str(event["incident"])):
		return
	if event["stage"] == "begins":
		_sit(Fields.cell(event))
		Audio.play(&"goose", Vector2(Floors.flat(Fields.cell(event))))
	else:
		_leave()


func move(moment: ViewMoment) -> void:
	_figures.pass_time(moment.seconds)


func _sit_again(effects: Array) -> void:
	for effect: Dictionary in effects:
		var is_there: bool = (
			_airport.now() * Airport.TICKS_PER_SECOND < Fields.number(effect, "until")
		)
		if effect["do"] == "sit" and is_there:
			_sit(Fields.cell(effect))


func _sit(cell: Vector2i) -> void:
	_leave()
	_goose = _figures.take(GOOSE)
	_goose.level = Floors.spot(cell, RUBBER).y
	_goose.size = SIZE
	_goose.pose = Figure.Pose.DOG
	_goose.place(Vector2(Floors.flat(cell)) + Vector2(0.5, 0.5), -PI * 0.5, _figures.clock)
	_figures.show_figure(_goose)


func _leave() -> void:
	if _goose != null:
		_figures.give_back(_goose)
		_goose = null
