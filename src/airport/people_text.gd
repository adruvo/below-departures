class_name PeopleText
extends RefCounted
## Whoever speaks for an airline, or asks for a slot. An ID is that of an airline or of a guest.

const PICTURES: String = "res://assets/textures/people/%s.png"


## "" when nobody has a name there.
static func title(id: String) -> String:
	var key: String = "PERSON_" + id.to_upper()
	return TranslationServer.translate(key) if StringTable.has(key) else ""


static func says(id: String) -> String:
	return TranslationServer.translate("PERSON_%s_SAYS" % id.to_upper())


## Null without a face.
static func picture(airport: Airport, id: String) -> Texture2D:
	var airline: Dictionary = airport.airlines.get(id, {})
	return face(str(airline.get("person", id)))


## The same by the name of the person.
static func face(person: String) -> Texture2D:
	var path: String = PICTURES % person
	return load(path) if ResourceLoader.exists(path) else null
