class_name GooseView
extends ViewLayer
## Harold on a belt. He sits where he was put, looks at whoever built it, and nothing passes.

const GOOSE: String = "finds/goose"
## So high the rubber of a belt is.
const RUBBER: float = 0.44
const SIZE: float = 1.25

var _figures: Figures
var _goose: Figure


func set_up(stage: ViewStage) -> void:
	var size: Vector2i = stage.airport.size
	_figures = Figures.inside(
		AABB(Vector3.ZERO, Vector3(size.x, Floors.HEIGHT * stage.airport.floors + 1.0, size.y))
	)
	add_child(_figures)
	_figures.add_model(GOOSE, 1)
	# A day that was saved while he sat there.
	for effect: Dictionary in Incidents.effects(stage.airport, "sit"):
		if stage.airport.now() * Airport.TICKS_PER_SECOND < Fields.number(effect, "until"):
			_sit(Fields.cell(effect))


func handle(event: Dictionary) -> void:
	if event["type"] == "day_ended":
		_leave()
	if event["type"] != "incident" or event["effect"]["do"] != "sit":
		return
	if event["stage"] == "begins":
		_sit(Fields.cell(event))
		Audio.play(&"goose", Vector2(Floors.flat(Fields.cell(event))))
	else:
		_leave()


func move(moment: ViewMoment) -> void:
	_figures.pass_time(moment.seconds)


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
