class_name RefusalText
extends RefCounted
## Why something cannot be built, said so that one sees what to do about it.


## `parts` are those that were to be built, `blocked_at` is the field with something in the way.
static func of(airport: Airport, problem: String, parts: Array, blocked_at: Vector2i) -> String:
	match problem:
		"in_the_way":
			var other: Dictionary = airport.sim.part_at(blocked_at)
			if not other.is_empty():
				var words: Dictionary = {"part": _tr(PartCatalog.title(str(other["kind"])))}
				return _tr("BUILD_IN_THE_WAY").format(words)
		"no_ground":
			return _of_ground(airport, parts)
	return _tr("ERROR_" + problem.to_upper())


## Whether every one of these parts stands there already, the same way round. A part that smokes
## does not count: the new one brings a motor.
static func stand_there(airport: Airport, parts: Array) -> bool:
	var smoking: Array = airport.sim.failing().map(Fields.cell)
	if parts.any(func(spec: Dictionary) -> bool: return Fields.cell(spec) in smoking):
		return false
	return parts.all(
		func(spec: Dictionary) -> bool:
			var part: Dictionary = airport.sim.part_at(Fields.cell(spec))
			return ["kind", "cell", "dir", "mirror"].all(
				func(key: String) -> bool: return part.get(key) == spec.get(key)
			)
	)


## The fields of these parts where the player cannot build.
static func bad_fields(airport: Airport, parts: Array) -> Array[Vector2i]:
	var bad: Array[Vector2i] = []
	for cell: Vector2i in _fields(airport, parts):
		if not _is_inside(cell, airport) or Land.for_sale(airport, cell) >= 0:
			bad.append(cell)
	return bad


static func _of_ground(airport: Airport, parts: Array) -> String:
	var fields: Array[Vector2i] = _fields(airport, parts)
	for cell: Vector2i in fields:
		var parcel: int = Land.for_sale(airport, cell)
		if parcel >= 0:
			var land: Dictionary = Fields.list(airport.map, "parcels")[parcel]
			var price: String = Amounts.money(Fields.whole(land, "cost"))
			return _tr("BUILD_LAND").format({"cost": price})
	if not fields.all(_is_inside.bind(airport)) and parts.size() == 1:
		var longest: int = _length(fields)
		if longest > 1:
			return Counted.text("BUILD_TOO_LONG", longest).format({"count": longest})
	return _tr("BUILD_WALL" if not fields.all(_is_inside.bind(airport)) else "BUILD_OTHER_FLOOR")


static func _is_inside(cell: Vector2i, airport: Airport) -> bool:
	return Rect2i(Vector2i.ZERO, airport.size).has_point(Floors.flat(cell))


static func _length(fields: Array[Vector2i]) -> int:
	var area: Rect2i = Rect2i(Floors.flat(fields[0]), Vector2i.ONE)
	for cell: Vector2i in fields:
		area = area.merge(Rect2i(Floors.flat(cell), Vector2i.ONE))
	return maxi(area.size.x, area.size.y)


static func _fields(airport: Airport, parts: Array) -> Array[Vector2i]:
	var numbers: PackedInt32Array = airport.sim.cells_of(parts)
	var fields: Array[Vector2i] = []
	for index: int in range(0, numbers.size(), 2):
		fields.append(Vector2i(numbers[index], numbers[index + 1]))
	return fields


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
