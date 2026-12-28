class_name CallBook
extends RefCounted
## Who waits for an answer right now. There is only one at a time: the next one has to wait.
##
## The words are CALL_ID for what is said and CALL_ID_ANSWER for each answer. A step of a story has
## the name of the story and its own in its ID. {flight} and {hall} are those that a call is about.

## By the first of these parts that stands in the hall.
const REMARKS: Dictionary[String, String] = {
	"sorter_track": "REMARK_RING",
	"store": "REMARK_STORE",
	"splitter": "REMARK_SPLITTER",
	"fast_belt": "REMARK_FAST",
}

## Who speaks in which story.
const FACES: Dictionary[String, String] = {
	"quill": "albert_quill",
	"yusuf": "yusuf_haddad",
	"bride": "the_bride",
	"early": "rashid_zafar",
	"violin": "tobias",
	"class": "miss_okoro",
	"harold": "harold",
	"grey": "ms_grey",
	"gustav": "gustav_rehn",
	"bo": "bo_larkin",
	"ines": "ines_vidal",
	"mrs": "mrs_pell",
	"sigrid": "sigrid_aas",
	"seals": "runa_berg",
	"late": "sunniva_dahl",
	"space": "friends_of_the_dark",
}

## Null while nobody asks anything.
var now: CallNow

var _airport: Airport


func _init(airport: Airport) -> void:
	_airport = airport


## Whether it is another one than before, or an answer can be paid that could not be.
func look(money: int) -> bool:
	var found: Dictionary = {}
	for incident: Dictionary in _airport.sim.incidents():
		if incident.has("choices"):
			found = incident
			break
	if found.is_empty():
		var was_there: bool = now != null
		now = null
		return was_there
	var is_new: bool = now == null or now.id != str(found["id"])
	if is_new:
		now = _call(found)
	return _can_pay(money) or is_new


## Whether that is different now for one of the answers.
func _can_pay(money: int) -> bool:
	var is_other: bool = false
	for answer: AnswerNow in now.answers:
		var is_affordable: bool = answer.price <= maxi(money, 0)
		is_other = is_other or is_affordable != answer.is_affordable
		answer.is_affordable = is_affordable
	return is_other


func _call(incident: Dictionary) -> CallNow:
	var call: CallNow = CallNow.new()
	call.id = str(incident["id"])
	var key: String = "CALL_" + call.id.to_upper()
	var about: Dictionary = _about(incident)
	call.words = _tr(key).format(about)
	var story: String = call.id.get_slice("_", 0)
	call.face = PeopleText.face(FACES[story]) if FACES.has(story) else null
	if incident.has("until"):
		call.until = Fields.number(incident, "until") / Airport.TICKS_PER_SECOND
		call.patience = maxf(call.until - _airport.now(), 1.0)
	for choice: Dictionary in Fields.list(incident, "choices"):
		var answer: AnswerNow = AnswerNow.new()
		answer.id = str(choice["id"])
		var effects: Array = Fields.list(choice, "effects")
		var words: Dictionary = TroubleText.of_road(_airport, effects)
		words.merge(about, true)
		answer.words = _tr("%s_%s" % [key, answer.id.to_upper()]).format(words)
		for effect: Dictionary in effects:
			if effect["do"] == "money":
				answer.price -= Fields.whole(effect, "amount")
		call.answers.append(answer)
	return call


## What the words of a call may name.
func _about(incident: Dictionary) -> Dictionary:
	var about: Dictionary = {"remark": _tr(_remark())}
	# Not every call is about a plane.
	var whom: Dictionary = incident.get("on", {})
	if whom.has("flight"):
		about["flight"] = str(_airport.flight_defs[Fields.whole(whom, "flight")]["code"])
	if whom.has("hall"):
		about["hall"] = Halls.title(_airport, Fields.whole(whom, "hall"))
	return about


## Somebody who knows cellars says something true about this one.
func _remark() -> String:
	var kinds: Dictionary[String, bool] = {}
	for part: Dictionary in _airport.sim.parts_in(Rect2i(Vector2i.ZERO, _airport.size)):
		kinds[str(part["kind"])] = true
	for kind: String in REMARKS:
		if kinds.has(kind):
			return REMARKS[kind]
	return "REMARK_PLAIN"


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
