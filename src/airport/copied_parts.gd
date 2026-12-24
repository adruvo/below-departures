class_name CopiedParts
extends RefCounted
## Where parts that were copied stand together.


## The fields around some parts, seen from above.
static func bounds_of(parts: Array) -> Rect2i:
	var first: Dictionary = parts[0]
	var bounds: Rect2i = Rect2i(Floors.flat(Fields.cell(first)), Vector2i.ONE)
	for part: Dictionary in parts:
		var cell: Vector2i = Floors.flat(Fields.cell(part))
		bounds = bounds.expand(cell).expand(cell + Vector2i.ONE)
	return bounds


## The floor that copied parts were on: of the first one that stands on one floor only.
static func home_floor(parts: Array) -> int:
	for part: Dictionary in parts:
		if not PartCatalog.has_trait(str(part["kind"]), PartCatalog.JOINS_FLOORS):
			return Floors.of(Fields.cell(part))
	var first: Dictionary = parts[0]
	return Floors.of(Fields.cell(first))
