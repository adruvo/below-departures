class_name CupView
extends ViewLayer
## The cups for the medals of this airport, on their pedestals in the departures hall. An empty
## pedestal says that there is something left to win.

const AT: Vector2 = Vector2(-7.4, 1.6)
const GAP: float = 1.5
const COUNT: int = 3
## Nothing, bronze, silver, gold.
const LEVELS: Array[Color] = [Color("3a3f49"), Color("c98a55"), Color("c9d2dc"), Color("ffc72c")]

var _airport: Airport
var _cups: Array[MeshInstance3D] = []


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport
	for index: int in COUNT:
		var at: Vector3 = Vector3(AT.x + index * GAP, DayLight.LEVEL, AT.y)
		Prop.single(self, "pedestal", at, -90.0)
		_cups.append(Prop.single(self, "cup", at, -90.0))
	_show_medals()


func handle(event: Dictionary) -> void:
	if event["type"] == "day_ended":
		_show_medals()


## The best levels so far, see sim::campaign::Books.
func _show_medals() -> void:
	var medals: Array = Fields.list(_airport.sim.books(), "medals")
	for index: int in _cups.size():
		var level: float = medals[index]
		_cups[index].visible = level > 0.0
		Prop.paint(_cups[index], LEVELS[int(level)])
