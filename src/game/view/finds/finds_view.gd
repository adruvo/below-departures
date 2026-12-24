class_name FindsView
extends ViewLayer
## Small things to find, two for each airport: silent, in nobody's way and without points. `finds`
## in the look of an airport says which ones there are and where. Each is a layer of its own.

var _finds: Array[ViewLayer] = []


func set_up(stage: ViewStage) -> void:
	for told: Dictionary in stage.look.finds():
		var find: ViewLayer = _make(str(told["find"]))
		# Some are the business of another layer: companions of the crowd, parcels of the ramp.
		if find == null:
			continue
		add_child(find)
		find.set("told", told)
		find.set_up(stage)
		_finds.append(find)


## When a minute of the clock comes, in seconds of the day.
static func seconds_at(airport: Airport, minutes: float) -> float:
	var clock: Array = Fields.list(airport.map, "clock")
	var first: float = clock[0]
	var last: float = clock[1]
	return inverse_lerp(first, last, minutes) * Fields.number(airport.map, "day_seconds")


static func _make(kind: String) -> ViewLayer:
	match kind:
		"goose":
			return GooseWalk.new()
		"husky":
			return HuskyCrate.new()
		"cat":
			return WarmCat.new()
		"falcon":
			return FalconFlight.new()
		"sledge":
			return SledgeWalk.new()
		"traveller":
			return Traveller.new()
		"orrery":
			return Orrery.new()
	return null


func move(moment: ViewMoment) -> void:
	for find: ViewLayer in _finds:
		find.move(moment)


func handle(event: Dictionary) -> void:
	for find: ViewLayer in _finds:
		find.handle(event)


func refresh_books() -> void:
	for find: ViewLayer in _finds:
		find.refresh_books()


func rebuild() -> void:
	for find: ViewLayer in _finds:
		find.rebuild()
