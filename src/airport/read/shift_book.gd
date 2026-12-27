class_name ShiftBook
extends RefCounted
## The people on shift. Two or three stand in the hall by day, chosen at night, and each does one
## thing once a day. The words are PERSON_ID, with _JOB for what they do, _SAYS for what they say,
## _POINT for what is to be pointed at and _DOES for what would come of it.

## Whoever is not in here is sent to a belt.
const ABOUT: Dictionary[String, ColleagueNow.About] = {
	"ines_vidal": ColleagueNow.About.GATE,
	"mrs_pell": ColleagueNow.About.HALL,
}

var _airport: Airport


func _init(airport: Airport) -> void:
	_airport = airport


## Whether anybody works here yet.
func is_there() -> bool:
	return not _airport.sim.colleagues().is_empty()


func is_day() -> bool:
	return _airport.is_day()


func seats() -> int:
	return _airport.sim.shift_seats()


## At night everybody who works here, by day those who are in the hall.
func people() -> Array[ColleagueNow]:
	var on: PackedStringArray = _airport.sim.on_shift()
	var found: Array[ColleagueNow] = []
	for id: String in on if _airport.is_day() else _airport.sim.colleagues():
		found.append(_read(id, on.has(id)))
	return found


## How many of them can still be called today.
func waiting() -> int:
	var count: int = 0
	for id: String in _airport.sim.on_shift():
		count += int(_airport.sim.is_waiting(id))
	return count


## Null when nobody of that name works here.
func person(id: String) -> ColleagueNow:
	for one: ColleagueNow in people():
		if one.id == id:
			return one
	return null


## What would come of it if somebody were sent to a field, in words. "" when nothing would.
func outlook(id: String, cell: Vector2i) -> String:
	var pointed: Dictionary = _airport.sim.pointed(id, cell)
	if pointed.is_empty():
		return ""
	var flight: String = ""
	if pointed.get("helps") != null:
		flight = str(_airport.flight_defs[Fields.whole(pointed, "helps")]["code"])
	var hall: String = ""
	if pointed.get("hall") != null:
		hall = Halls.title(_airport, Fields.whole(pointed, "hall"))
	var words: String = TranslationServer.translate("PERSON_%s_DOES" % id.to_upper())
	return words.format({"bags": pointed["bags"], "flight": flight, "hall": hall})


func _read(id: String, is_on: bool) -> ColleagueNow:
	var made: ColleagueNow = ColleagueNow.new()
	made.id = id
	made.title = PeopleText.title(id)
	made.says = PeopleText.says(id)
	made.job = TranslationServer.translate("PERSON_%s_JOB" % id.to_upper())
	made.face = PeopleText.face(id)
	made.about = ABOUT.get(id, ColleagueNow.About.BELT)
	made.is_on = is_on
	made.is_waiting = _airport.sim.is_waiting(id)
	return made
