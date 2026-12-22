class_name AirportLook
extends RefCounted
## What makes one airport unlike the others: content/looks/<airport>.json. It names models,
## colors and values for the shaders. A model "alpine/lamp" is "lamp" in alpine.glb, one without
## a slash stands in every airport.

## Wall modules in the order they follow each other.
var walls: PackedStringArray
## These have something at the height of a gate or a belt.
var walls_with_furniture: PackedStringArray
var leftovers: PackedStringArray
var decor: PackedStringArray
var trees: PackedStringArray

var _data: Dictionary


static func of(airport: String) -> AirportLook:
	var look: AirportLook = AirportLook.new()
	look._data = ContentFiles.parsed("looks/%s.json" % airport)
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


func number(key: String, group: String, otherwise: float) -> float:
	var values: Dictionary = _group(group)
	return Fields.number(values, key) if values.has(key) else otherwise


## A pair of values: at night and at noon.
func night_and_noon(key: String, group: String) -> Vector2:
	var pair: Array = Fields.list(_group(group), key)
	var night: float = pair[0]
	var noon: float = pair[1]
	return Vector2(night, noon)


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


## Furnished pieces of floor, each with its `size` in fields and `things`: `model`, `at` from its
## corner, `turn`, sometimes `size` and `flat` for what one may walk over. See DecorView.
func islands() -> Array:
	return Fields.list(_data, "islands") if _data.has("islands") else []


func _group(key: String) -> Dictionary:
	return _data if key.is_empty() else Fields.group(_data, key)


func _models(key: String) -> PackedStringArray:
	return PackedStringArray(Fields.list(_data, key))
