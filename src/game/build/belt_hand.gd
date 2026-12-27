class_name BeltHand
extends RefCounted
## A belt that is being drawn: every field the pointer was on since the press, and where the belt before it
## ended. Whoever begins there draws the same belt on.

const NOWHERE: Vector2i = Vector2i(-1000, -1000)

var trail: Array[Vector2i] = []
var end: Vector2i = NOWHERE
## The last bend goes the other way round.
var is_turned: bool = false


func begin(cell: Vector2i) -> void:
	trail = [cell]
	is_turned = false


## `rests_on` is the field under a hand that draws nothing, NOWHERE for one that does.
func plan(sim: SimWorld, kind: int, rests_on: Vector2i, dir: int) -> Dictionary:
	if rests_on != NOWHERE:
		trail = [rests_on]
		is_turned = false
	var fields: Array[Vector2i] = trail
	if trail.size() == 1:
		fields = [_meant(sim, trail[0])]
	return sim.plan_drag(kind, fields, is_turned, dir, end)


## Whether a belt that is drawn like this begins with a diverter on another one.
static func branches_off(kind: String, parts: Array) -> bool:
	return parts.size() > 1 and kind.ends_with("belt") and parts[0]["kind"] == "diverter"


## Smoke and flamingos are larger than a field: whoever clicks a belt beside the one that stands still
## means that one.
static func _meant(sim: SimWorld, cell: Vector2i) -> Vector2i:
	var still: Array = sim.failing().map(Fields.cell)
	if still.has(cell) or sim.part_at(cell).is_empty():
		return cell
	for other: Vector2i in still:
		if maxi(absi(other.x - cell.x), absi(other.y - cell.y)) <= 1:
			return other
	return cell


## `parts` were built along `drawn`. A belt that ended on something else has nowhere to go on from.
func built(parts: Array, drawn: Array[Vector2i]) -> void:
	end = NOWHERE
	if drawn.size() < 2 or parts.is_empty():
		return
	var last: Dictionary = parts[-1]
	if Fields.cell(last) == drawn[-1]:
		end = drawn[-1]
