class_name Floors
extends RefCounted
## Where a cell lies in the world. The simulation counts the cells of the upper floor ROW rows
## further south; nobody else needs to know that.

## The same numbers as UPSTAIRS in sim::grid and STOREY in sim::geometry.
const ROW: int = 1000
const HEIGHT: float = 2.6
const NOWHERE: Vector2i = Vector2i(-1, -1)


## 0 for the lower floor, 1 for the upper one.
static func of(cell: Vector2i) -> int:
	return 1 if cell.y >= ROW else 0


## The cell as seen from above, whatever floor it is on.
static func flat(cell: Vector2i) -> Vector2i:
	return cell - Vector2i(0, ROW * of(cell))


## The cell on a floor that lies at this place seen from above.
static func on(floor: int, flat_cell: Vector2i) -> Vector2i:
	return flat_cell + Vector2i(0, ROW * floor)


## Height of the ground a cell lies on.
static func level(cell: Vector2i) -> float:
	return HEIGHT * of(cell)


## The middle of a cell, `height` above its ground.
static func spot(cell: Vector2i, height: float = 0.0) -> Vector3:
	var below: Vector2i = flat(cell)
	return Vector3(below.x + 0.5, level(cell) + height, below.y + 0.5)


## A rectangle of cells as seen from above.
static func flat_area(area: Rect2) -> Rect2:
	return Rect2(area.position - Vector2(0.0, ROW * of(Vector2i(area.position))), area.size)
