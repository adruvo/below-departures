class_name Fields
extends RefCounted
## Typed reading of dictionaries that come from JSON (where every number is a float) or from
## the simulation.


static func whole(from: Dictionary, key: String) -> int:
	var value: float = from[key]
	return int(value)


static func number(from: Dictionary, key: String) -> float:
	var value: float = from[key]
	return value


## False when the key is missing.
static func flag(from: Dictionary, key: String) -> bool:
	return is_same(from.get(key), true)


static func list(from: Dictionary, key: String) -> Array:
	var value: Array = from[key]
	return value


static func group(from: Dictionary, key: String) -> Dictionary:
	var value: Dictionary = from[key]
	return value


static func cell(from: Dictionary, key: String = "cell") -> Vector2i:
	var pair: Array = from[key]
	var x: float = pair[0]
	var y: float = pair[1]
	return Vector2i(int(x), int(y))


static func area(numbers: Array) -> Rect2:
	var x: float = numbers[0]
	var y: float = numbers[1]
	var w: float = numbers[2]
	var h: float = numbers[3]
	return Rect2(x, y, w, h)
