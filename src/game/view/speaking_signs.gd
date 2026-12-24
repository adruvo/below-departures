class_name SpeakingSigns
extends ViewLayer
## Everything that floats over the machine and speaks about it: queues, mishaps, mistakes and rules.
## They share the picture, so one place decides where each of them goes. Queues choose first, rules
## last.

## Off in the menu, where nobody mends anything or reads rules.
var is_wanted: bool = true:
	set(value):
		is_wanted = value
		rules.is_wanted = value
		faults.is_wanted = value
## Panels of the interface that no sign may lie under.
var panels: Array[Rect2]:
	set(value):
		_places.panels = value
	get:
		return _places.panels
var jams: JamView = JamView.new()
var mishaps: MishapView = MishapView.new()
var faults: FaultView = FaultView.new()
var rules: SignView = SignView.new()

var _places: FloatingSigns = FloatingSigns.new()
var _rig: CameraRig
var _floor: int = 0


func set_up(stage: ViewStage) -> void:
	_rig = stage.rig
	for view: Node3D in [jams, mishaps, faults, rules]:
		add_child(view)
	jams.set_up(stage.airport)
	faults.set_up(stage.airport)
	rules.set_up(stage.airport)


func move(moment: ViewMoment) -> void:
	rules.follow(moment.distance, moment.delta)
	mishaps.age(moment.delta)
	jams.follow(moment.delta)
	faults.follow(moment.delta)
	_places.follow(_rig.camera, moment.distance, _groups(moment.distance), moment.delta)


func handle(event: Dictionary) -> void:
	mishaps.handle(event)


func rebuild() -> void:
	rules.rebuild()
	faults.refresh()


func show_floor(floor: int) -> void:
	_floor = floor
	rules.floor = floor


## The sign at a point of the screen that speaks about a machine, null where there is none.
func sign_at(at: Vector2) -> FloatingSign:
	var distance: float = _rig.current_distance()
	return _places.sign_at(at, _rig.camera, distance, _groups(distance))


func _groups(distance: float) -> Array[Array]:
	return [jams.shown(_floor, distance), mishaps.shown(), faults.shown(_floor), rules.shown()]
