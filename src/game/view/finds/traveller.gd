class_name Traveller
extends ViewLayer
## The golden traveller in the hall of Meridian has another case in the hand every day.

const HAND: Vector3 = Vector3(0.04, 1.08, -0.36)
const CASES: int = 5

var told: Dictionary = {}

var _airport: Airport
var _place: Transform3D
var _case: MeshInstance3D


func set_up(stage: ViewStage) -> void:
	_airport = stage.airport
	# The statue itself belongs to the furniture of the hall.
	_place = SceneryView.place_of(told.merged({"model": "finds/traveller"}), _airport.size.x)
	refresh_books()


func refresh_books() -> void:
	if _case != null:
		_case.queue_free()
	var day: int = Fields.whole(_airport.sim.books(), "day")
	_case = Prop.single(self, "finds/day_case_%d" % (day % CASES), _place * HAND)
	_case.rotation.y = _place.basis.get_euler().y


func rebuild() -> void:
	refresh_books()
