class_name FirstLook
extends RefCounted
## Where the camera stands when an airport opens.

## What it shows beside the machine: apron above the gates, and floor to build on.
const GATES_ABOVE: float = 1.0
const SMALLEST_VIEW: Vector2 = Vector2(20.0, 11.0)
## On the first day it shows no more than this of a machine, from the first opening on.
const FIRST_VIEW: Vector2 = Vector2(38.0, 22.0)
## From the south, or from the east when the machine lies along the west wall.
const SOUTH: float = 15.0
const EAST: float = 64.0
## No airport opens further away: from here the symbols on the bags can still be told apart.
const FARTHEST: float = 90.0
## Of the table around a board, in fields.
const AROUND: float = 1.6
## The slip of a board lies at the left: the board moves to the right of it and a little away.
const EYE: Vector2 = Vector2(0.6, 0.5)
const BESIDE: float = 1.12


## The machine with its gates and halls, or where nothing is built yet the way that the first belt
## will take. On a table it is the whole board.
static func at(airport: Airport, rig: CameraRig, is_table: bool) -> void:
	if is_table:
		var board: Rect2 = Rect2(Vector2.ZERO, airport.size)
		rig.frame(board.grow(AROUND), [SOUTH])
		rig.look_at_cell(board.get_center(), rig.distance * BESIDE, SOUTH, EYE)
		return
	var way: FirstWay = FirstWay.of(airport)
	var area: Rect2 = Rect2(airport.sim.machine_area())
	if not area.has_area():
		area = way.area()
	# The gates and the noses of the planes above them.
	area = Rect2(0.0, -GATES_ABOVE, 1.0, 1.0).merge(area).expand(SMALLEST_VIEW)
	if Fields.whole(airport.sim.books(), "day") <= 1:
		# On the first day the eye belongs to one belt, not to the whole hall.
		var corner: Vector2 = Vector2(0.0, -GATES_ABOVE)
		area = area.intersection(Rect2(corner, FIRST_VIEW).merge(way.area()))
	rig.frame(area.grow(1.0), [SOUTH, EAST])
	rig.come_closer(FARTHEST)
