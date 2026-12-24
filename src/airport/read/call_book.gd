class_name CallBook
extends RefCounted
## Who waits for an answer right now. There is only one at a time: the next one has to wait.
##
## The words are CALL_ID for what is said and CALL_ID_ANSWER for each answer. A step of a story has
## the name of the story and its own in its ID.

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
	call.words = _tr(key)
	if incident.has("until"):
		call.until = Fields.number(incident, "until") / Airport.TICKS_PER_SECOND
		call.patience = maxf(call.until - _airport.now(), 1.0)
	for choice: Dictionary in Fields.list(incident, "choices"):
		var answer: AnswerNow = AnswerNow.new()
		answer.id = str(choice["id"])
		answer.words = _tr("%s_%s" % [key, answer.id.to_upper()])
		for effect: Dictionary in Fields.list(choice, "effects"):
			if effect["do"] == "money":
				answer.price -= Fields.whole(effect, "amount")
		call.answers.append(answer)
	return call


static func _tr(key: String) -> String:
	return TranslationServer.translate(key)
