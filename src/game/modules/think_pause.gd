class_name ThinkPause
extends GameModule
## The clock stands still while somebody thinks about a rule or an answer on the telephone: in the
## first days always, later only for those who want it, and always while somebody on shift is sent
## to a place. A call always ends a run at high speed.

const FIRST_DAYS: int = 3

var _has_paused: bool = false
var _is_ringing: bool = false


func advance(_delta: float) -> void:
	var pace: Pace = game.view.pace
	var is_thinking: bool = game.ui().part.sheet != null and game.ui().part.visible
	is_thinking = _listen(pace) or is_thinking or game.shift.is_busy()
	var is_wanted: bool = _is_wanted() or (game.airport.is_day() and game.shift.is_busy())
	if is_thinking and not _has_paused and not pace.paused and is_wanted:
		_has_paused = true
		pace.paused = true
	elif _has_paused and not pace.paused:
		# The player lets it run while the label is open. That is an answer.
		_has_paused = is_thinking
	elif _has_paused and not is_thinking:
		_has_paused = false
		pace.paused = false


## Somebody rings and waits. Nobody can hear that in time at sixteen times the speed.
func _listen(pace: Pace) -> bool:
	var call: CallNow = game.reader.calls.now
	var is_ringing: bool = call != null and not call.is_page()
	if is_ringing and not _is_ringing:
		pace.level = 0
		pace.is_running_ahead = false
	# A table has no telephone.
	if is_ringing != _is_ringing:
		game.view.phone.is_ringing = is_ringing
	_is_ringing = is_ringing
	return is_ringing


func _is_wanted() -> bool:
	if not game.airport.is_day() or game.guide.is_leading():
		return false
	var is_new_here: bool = Session.is_career() and game.airport.id == Catalog.airports()[0]
	return Settings.data.rule_pause or (is_new_here and game.reader.clock.day <= FIRST_DAYS)
