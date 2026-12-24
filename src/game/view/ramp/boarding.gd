class_name Boarding
extends RefCounted
## The people of one flight between the hall and their plane. First those come down who arrived
## with it, then the others line up. As many of them are on board as bags are, and the rest hurry
## when the gate closes. All of them are one line on one path, moved by a single number, so a
## shader can place every one of them (see ramp_people.gdshader).

## Between two people in a line.
const GAP: float = 0.46
const WALK: float = 1.35
const HURRY: float = 1.9
const ARRIVING: int = 8
const FEWEST: int = 8
const MOST: int = 26
const BAGS_A_HEAD: float = 9.0
## Seconds after the plane stands until the first one leaves it.
const DOORS: float = 1.8

var course: PlaneCourse
var people: int
## Way from the door of the hall to the foot of the stairs, and to the door of the plane.
var to_stairs: float
var to_door: float
## How far the first one of the line is. The line of those who arrive runs the other way.
var front: float = 0.0
## Share of the bags that are on board.
var share: float = 0.0


static func create(of_course: PlaneCourse, bags: int, stairs: float, door: float) -> Boarding:
	var boarding: Boarding = Boarding.new()
	boarding.course = of_course
	boarding.people = clampi(roundi(bags / BAGS_A_HEAD), FEWEST, MOST)
	boarding.to_stairs = stairs
	boarding.to_door = door
	return boarding


## When the last one who came with the plane has gone in.
func is_empty_from() -> float:
	return course.parked_from() + DOORS + (to_door + ARRIVING * GAP) / WALK


## How far the first of those who arrive has come, from the door of the plane.
func arrived(now: float) -> float:
	return clampf((now - course.parked_from() - DOORS) * WALK, 0.0, to_door + ARRIVING * GAP)


func is_arriving(now: float) -> bool:
	return now < is_empty_from()


## Where the front of the line wants to be.
func goal(now: float) -> float:
	if now < is_empty_from():
		return 0.0
	var all: float = to_door + (people + 1) * GAP
	if now >= course.close:
		return all
	return minf(to_stairs + share * (all - to_stairs), all)


func step(now: float, seconds: float) -> void:
	var speed: float = HURRY if now >= course.close else WALK
	front = move_toward(front, maxf(goal(now), front), speed * seconds)


## For a loaded game: as if one had watched all the time.
func settle(now: float) -> void:
	front = goal(now)


func is_done() -> bool:
	return front >= to_door + people * GAP
