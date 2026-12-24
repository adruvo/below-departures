class_name Companions
extends RefCounted
## Who comes along with those who are early: a child, a dog, and one thing that only this airport
## knows, a `companion` among its `finds`.

## Every so many of those who stand around have a child or a dog with them.
const FAMILY: int = 6
const CHILDREN: int = 3
const DOGS: int = 6
const DOG: String = "people/dog"
const CHILD: String = "people/child_%d"
const SMALL: float = 0.68
const SUITCASE: String = "people/suitcase"
## Families who wait all day in a hall. The child sits on a suitcase, so far from who is with it.
const WAITING: int = 2
const APART: float = 0.3
## Beside the hand of a guest.
const BESIDE: Vector2 = Vector2(0.05, -0.42)

var _figures: Figures
## What is special today, empty for nothing.
var _special: Dictionary = {}
var _families: int = 0


static func of(figures: Figures, look: AirportLook, day: int) -> Companions:
	var companions: Companions = Companions.new()
	companions._figures = figures
	for find: Dictionary in look.finds():
		if str(find["find"]) == "companion" and _comes(find, day):
			companions._special = find
	return companions


## Figures for so many families at once.
func make_room(families: int) -> void:
	for index: int in CHILDREN:
		_figures.add_model(CHILD % index, ceili(families / float(FAMILY)) + WAITING)
	_figures.add_model(DOG, DOGS)
	_figures.add_model(SUITCASE, WAITING)
	if not _special.is_empty():
		_figures.add_model(str(_special["model"]), 1)


## The next guest who came alone. One at a time has the special thing.
func join(guest: Figure) -> void:
	_families += 1
	if _families > 1 and _bring_special(guest):
		return
	if _families % FAMILY == 1:
		guest.friend = _figures.take(DOG)
		_place(guest, Figure.Pose.DOG, 1.0, BESIDE)
	elif _families % FAMILY == 4:
		guest.friend = _figures.take(CHILD % (_families % CHILDREN))
		_place(guest, Figure.Pose.STAND, SMALL, BESIDE)


## Somebody waits with a child, who sits on a suitcase and looks up.
func wait_with_child(place: HallPlace, level: float, parent: Figure) -> void:
	var child: Figure = _figures.take(CHILD % posmod(place.approach.y, CHILDREN))
	if parent == null or child == null:
		return
	var way: Vector2 = place.ahead()
	parent.pose = Figure.Pose.TALK
	child.pose = Figure.Pose.PERCH
	child.has_case = false
	child.size = SMALL
	child.friend = _figures.take(SUITCASE)
	child.friend.size = 1.0 / SMALL
	child.friend_away = Vector2.ZERO
	parent.level = level
	child.level = level
	parent.place(place.at - way * APART, place.angle, _figures.clock)
	child.place(place.at + way * APART, place.angle + PI, _figures.clock)
	_figures.show_figure(parent)
	_figures.show_figure(child)


## `every` so many days, without it always.
static func _comes(find: Dictionary, day: int) -> bool:
	return not find.has("every") or day % Fields.whole(find, "every") == 0


func _bring_special(guest: Figure) -> bool:
	if _special.is_empty():
		return false
	guest.friend = _figures.take(str(_special["model"]))
	var away: Array = Fields.list(_special, "away")
	var ahead: float = away[0]
	var aside: float = away[1]
	var pose: Figure.Pose = Figure.Pose.DOG if _special.has("walks") else Figure.Pose.STAND
	var size: float = Fields.number(_special, "size") if _special.has("size") else 1.0
	_place(guest, pose, size, Vector2(ahead, aside))
	return guest.friend != null


static func _place(guest: Figure, pose: Figure.Pose, size: float, away: Vector2) -> void:
	if guest.friend == null:
		return
	guest.friend.pose = pose
	guest.friend.size = size
	guest.friend_away = away
