extends RefCounted
## How a loop of any shape is drawn with the tool of the player: first a rectangle, then one more
## rectangle over its edge for every bend. Works backwards: a bend is taken off the loop, its four
## corners remembered, until only a rectangle is left.


## Tracks and exits that touch each other are one ring. When a ring grows the plan has only its new
## end, so what stands already belongs to it as well.
static func groups(standing: Dictionary[Vector2i, Dictionary], tracks: Array) -> Array[Array]:
	var left: Dictionary[Vector2i, Dictionary] = standing.duplicate()
	for track: Dictionary in tracks:
		left[Fields.cell(track)] = track
	var rings: Array[Array] = []
	while not left.is_empty():
		var open: Array[Vector2i] = [left.keys()[0]]
		var ring: Array = []
		while not open.is_empty():
			var cell: Vector2i = open.pop_back()
			if not left.has(cell):
				continue
			ring.append(left[cell])
			left.erase(cell)
			for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				open.append(cell + way)
		if ring.any(
			func(part: Dictionary) -> bool:
				return part["kind"] == "sorter_track" and tracks.has(part)
		):
			rings.append(ring)
	return rings


## `steps` leads from every field of the loop to the next one. Returns the drags in the order in
## which they have to be drawn, each as two opposite corners. Empty when no such order exists.
static func of(steps: Dictionary[Vector2i, Vector2i]) -> Array[Rect2i]:
	var drags: Array[Rect2i] = []
	var corners: Array[Vector2i] = _corners(steps)
	while corners.size() > 4:
		var bend: int = _find_bend(corners)
		if bend < 0:
			return []
		drags.push_front(_take_off(corners, bend))
	if corners.size() < 4:
		return []
	drags.push_front(_between(corners[0], corners[2]))
	return drags


static func _corners(steps: Dictionary[Vector2i, Vector2i]) -> Array[Vector2i]:
	var corners: Array[Vector2i] = []
	var last: Vector2i = steps.keys()[0]
	for count: int in steps.size():
		var here: Vector2i = steps[last]
		if not steps.has(here):
			return []
		if steps[here] - here != here - last:
			corners.append(here)
		last = here
	return corners


## Whether the loop turns to the right on the whole.
static func is_clockwise(steps: Dictionary[Vector2i, Vector2i]) -> bool:
	var area: int = 0
	for cell: Vector2i in steps:
		area += cell.x * steps[cell].y - steps[cell].x * cell.y
	return area > 0


## The first of four corners around a bend whose foot can be closed without touching other track.
static func _find_bend(corners: Array[Vector2i]) -> int:
	var best: int = -1
	var least: int = 0
	for index: int in corners.size():
		var around: Array[Vector2i] = _four(corners, index)
		var out: Vector2i = around[1] - around[0]
		var back: Vector2i = around[3] - around[2]
		var is_bend: bool = Vector2(out).normalized() == -Vector2(back).normalized()
		if not is_bend:
			continue
		var foot: Array[Vector2i] = _foot(around)
		# The deepest bend with the narrowest foot is a tooth, the widest one the loop itself.
		var width: int = _length(foot[1] - foot[0])
		if _is_free(corners, foot) and (best < 0 or width < least):
			best = index
			least = width
	return best


static func _four(corners: Array[Vector2i], index: int) -> Array[Vector2i]:
	var around: Array[Vector2i] = []
	for step: int in 4:
		around.append(corners[(index + step) % corners.size()])
	return around


## Both fields where the bend leaves the rest of the loop: as deep as its shorter arm.
static func _foot(around: Array[Vector2i]) -> Array[Vector2i]:
	var out: Vector2i = around[1] - around[0]
	var back: Vector2i = around[3] - around[2]
	var depth: int = mini(_length(out), _length(back))
	return [around[1] - out.sign() * depth, around[2] + back.sign() * depth]


## The straight way between both fields of the foot meets no other track.
static func _is_free(corners: Array[Vector2i], foot: Array[Vector2i]) -> bool:
	var way: Vector2i = (foot[1] - foot[0]).sign()
	var cell: Vector2i = foot[0] + way
	while cell != foot[1]:
		for index: int in corners.size():
			if _between(corners[index], corners[(index + 1) % corners.size()]).has_point(cell):
				return false
		cell += way
	return true


## Closes the loop at the foot of the bend. Returns the rectangle that draws it again.
static func _take_off(corners: Array[Vector2i], index: int) -> Rect2i:
	var around: Array[Vector2i] = _four(corners, index)
	var foot: Array[Vector2i] = _foot(around)
	var count: int = corners.size()
	corners[(index + 1) % count] = foot[0]
	corners[(index + 2) % count] = foot[1]
	_tidy(corners)
	return _between(foot[0], around[2])


## Leaves out corners that are none any more.
static func _tidy(corners: Array[Vector2i]) -> void:
	var index: int = 0
	while index < corners.size() and corners.size() > 4:
		var here: Vector2i = corners[index]
		var before: Vector2i = here - corners[index - 1]
		var after: Vector2i = corners[(index + 1) % corners.size()] - here
		if before.sign() == after.sign() or before == Vector2i.ZERO or after == Vector2i.ZERO:
			corners.remove_at(index)
			index = 0
		else:
			index += 1


static func _between(one: Vector2i, other: Vector2i) -> Rect2i:
	return Rect2i(one, Vector2i.ZERO).expand(other).grow_individual(0, 0, 1, 1)


static func _length(way: Vector2i) -> int:
	return absi(way.x) + absi(way.y)
