class_name AirportLook
extends RefCounted
## What makes one airport unlike the others: content/looks/<airport>.json. It names models,
## colors and values for the shaders. A model "alpine/lamp" is "lamp" in alpine.glb, one without
## a slash stands in every airport.

## Rails and machines before anybody paints them.
const BARE: Color = WorkCatalog.BARE
## The look of every board of the Model Room.
const TABLE: String = "model_room"

## Wall modules in the order they follow each other.
var walls: PackedStringArray
## These have something at the height of a gate or a belt.
var walls_with_furniture: PackedStringArray
var leftovers: PackedStringArray
var decor: PackedStringArray
var trees: PackedStringArray

var _data: Dictionary


## The machine is a model on a table, not a hall.
func is_table() -> bool:
	return _data.has("table")


static func of(airport: String) -> AirportLook:
	var look: AirportLook = AirportLook.new()
	# A board of the Model Room has none of its own.
	var is_board: bool = RoomCatalog.number_of(airport) > 0
	look._data = ContentFiles.parsed("looks/%s.json" % (TABLE if is_board else airport))
	look.walls = look._models("walls")
	look.walls_with_furniture = look._models("walls_with_furniture")
	look.leftovers = look._models("leftovers")
	look.decor = look._models("decor")
	look.trees = look._models("trees")
	return look


## Name of a model or a word. Empty when this airport has no such thing.
func word(key: String) -> String:
	return str(_data[key])


func color(key: String, group: String = "") -> Color:
	return Color(str(_group(group)[key]))


func color_or(key: String, group: String, otherwise: Color) -> Color:
	return color(key, group) if _group(group).has(key) else otherwise


func number(key: String, group: String, otherwise: float) -> float:
	var values: Dictionary = _group(group)
	return Fields.number(values, key) if values.has(key) else otherwise


## A pair of values: at night and at noon.
func night_and_noon(key: String, group: String) -> Vector2:
	var pair: Array = Fields.list(_group(group), key)
	var night: float = pair[0]
	var noon: float = pair[1]
	return Vector2(night, noon)


## Rows of up to four numbers, as a shader wants them. None when the look has nothing of this name.
func rows(key: String, group: String) -> PackedVector4Array:
	var found: PackedVector4Array = PackedVector4Array()
	var values: Dictionary = _group(group)
	for row: Array in Fields.list(values, key) if values.has(key) else []:
		var four: Vector4 = Vector4.ZERO
		for index: int in row.size():
			four[index] = float(str(row[index]))
		found.append(four)
	return found


## Hands all values of a group to a shader that has uniforms of the same names.
func dress(material: ShaderMaterial, group: String) -> void:
	var values: Dictionary = _group(group)
	for key: String in values:
		var value: Variant = values[key]
		if value is String:
			material.set_shader_parameter(key, color(key, group))
		else:
			material.set_shader_parameter(key, value)


## Single things outside, each with `model`, `from`, `at`, `turn` and sometimes `paint`.
func scenery() -> Array:
	return Fields.list(_data, "scenery")


## What stands in the yard from the first day. `court` colors its ground.
func things_in_court() -> Array:
	return Fields.list(_data, "court_things") if _data.has("court_things") else []


## Ids of the landmarks one can buy here, in the order they are built.
func works() -> Array:
	return Fields.group(_data, "works").keys() if _data.has("works") else []


## The things of a landmark, like those in the scenery. Some have `glow`, a lamp for the night as
## strong as this. One with `instead_of` takes the place of the work with that id.
func work(id: String) -> Array:
	return Fields.list(Fields.group(_data, "works"), id)


## Everything that stands outside or will stand there one day.
func things_outside() -> Array:
	var things: Array = scenery().duplicate()
	for id: String in works():
		things.append_array(work(id))
	return things


## Where a thing with `from` and `at` is, in fields. "west" and "court" count from the corner of the
## pit, "east" from its other end, "yard" too but at the level of the pit.
static func place_of(thing: Dictionary, width: float) -> Vector2:
	var pair: Array = Fields.list(thing, "at")
	var x: float = pair[0]
	var z: float = pair[1]
	return Vector2(x if str(thing["from"]) in ["west", "court"] else width + x, z)


## Water in the land, as the shader of the ground wants it: middle, half the width, half the depth.
func pools(width: float, most: int) -> PackedVector4Array:
	var pools_of_it: PackedVector4Array = PackedVector4Array()
	if _data.has("pools"):
		for pool: Dictionary in Fields.list(_data, "pools"):
			var at: Vector2 = place_of(pool, width)
			var reach: Array = Fields.list(pool, "size")
			var wide: float = reach[0]
			var deep: float = reach[1]
			pools_of_it.append(Vector4(at.x, at.y, wide, deep))
	pools_of_it.resize(most)
	return pools_of_it


## What grows all over the land: `models`, and one of them for so many `fields`. Empty for nothing.
func growth() -> Dictionary:
	return Fields.group(_data, "growth") if _data.has("growth") else {}


## Furnished pieces of floor, each with its `size` in fields and `things`: `model`, `at` from its
## corner, `turn`, sometimes `size` and `flat` for what one may walk over. `at` of the island itself
## is where it stands on the first day. See DecorView.
func islands() -> Array:
	return Fields.list(_data, "islands") if _data.has("islands") else []


## Colour of the house that can be painted at this airport.
func livery(index: int) -> Color:
	return Color(str(Fields.list(_data, "liveries")[index]))


## What stands in the departures hall upstairs: `model`, `at` in fields from the north west corner
## of the pit (so x is negative), `turn`, sometimes `size` and `flat`.
func hall() -> Array:
	return Fields.list(_data, "hall") if _data.has("hall") else []


## Small things to find, see FindsView.
func finds() -> Array:
	return Fields.list(_data, "finds") if _data.has("finds") else []


## Fields painted for machines that will stand there, see FloorMarksView.
func zones() -> Array[Rect2i]:
	var zones_of_it: Array[Rect2i] = []
	if not has_group("marks"):
		return zones_of_it
	for zone: Dictionary in Fields.list(group("marks"), "zones"):
		var area: Rect2 = Fields.area(Fields.list(zone, "area"))
		var from: Vector2i = Vector2i(area.position.floor())
		zones_of_it.append(Rect2i(from, Vector2i(area.end.ceil()) - from))
	return zones_of_it


func has_group(key: String) -> bool:
	return _data.has(key)


func group(key: String) -> Dictionary:
	return Fields.group(_data, key)


func _group(key: String) -> Dictionary:
	return _data if key.is_empty() else Fields.group(_data, key)


func _models(key: String) -> PackedStringArray:
	return PackedStringArray(Fields.list(_data, key))
