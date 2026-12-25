class_name ShelfBook
extends RefCounted
## What lies in the lost and found. Texts are KEEPSAKE_ID, and with _LABEL what stands on it, with
## _HINT what has to be done for it, with _OWNER who has it back.

const PICTURE: String = "res://assets/textures/finds/%s.png"

var _airport: Airport


func _init(airport: Airport) -> void:
	_airport = airport


## Whether there is a shelf at all: something can be found here, or was found before.
func is_there() -> bool:
	return _airport.sim.keepsakes().any(
		func(thing: Dictionary) -> bool:
			return thing["airport"] == _airport.id or Fields.flag(thing, "is_found")
	)


## Everything that belongs to this airport, and what came along from others.
func things() -> Array[KeepsakeNow]:
	var here: Array[KeepsakeNow] = []
	var brought: Array[KeepsakeNow] = []
	for fields: Dictionary in _airport.sim.keepsakes():
		if fields["airport"] == _airport.id:
			here.append(_read(fields))
		elif Fields.flag(fields, "is_found"):
			brought.append(_read(fields))
	return here + brought


## The things somebody has heard of and nobody has found yet.
func heard() -> Array[KeepsakeNow]:
	return things().filter(
		func(thing: KeepsakeNow) -> bool: return thing.state == KeepsakeNow.State.HEARD
	)


func thing(id: String) -> KeepsakeNow:
	for fields: Dictionary in _airport.sim.keepsakes():
		if fields["id"] == id:
			return _read(fields)
	return null


func _read(fields: Dictionary) -> KeepsakeNow:
	var made: KeepsakeNow = KeepsakeNow.new()
	made.id = fields["id"]
	made.can_go = Fields.flag(fields, "can_go")
	made.picture = load(PICTURE % made.id)
	var key: String = "KEEPSAKE_" + made.id.to_upper()
	if Fields.flag(fields, "is_returned"):
		made.state = KeepsakeNow.State.RETURNED
		made.words = _tr(key + "_OWNER")
	elif Fields.flag(fields, "is_found"):
		made.state = KeepsakeNow.State.FOUND
		made.words = _tr(key + "_LABEL")
	elif Fields.flag(fields, "is_heard"):
		made.state = KeepsakeNow.State.HEARD
		made.words = _tr(key + "_HINT")
	if made.state >= KeepsakeNow.State.FOUND:
		made.title = _tr(key)
	return made


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
