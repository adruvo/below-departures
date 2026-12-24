class_name RulePause
extends GameModule
## The clock stands still while somebody thinks about a rule: in the first days always, later only
## for those who want it.

const FIRST_DAYS: int = 3

var _has_paused: bool = false


func advance(_delta: float) -> void:
	var pace: Pace = game.view.pace
	var is_thinking: bool = game.ui().part.sheet != null and game.ui().part.visible
	if is_thinking and not _has_paused and not pace.paused and _is_wanted():
		_has_paused = true
		pace.paused = true
	elif _has_paused and not pace.paused:
		# The player lets it run while the label is open. That is an answer.
		_has_paused = is_thinking
	elif _has_paused and not is_thinking:
		_has_paused = false
		pace.paused = false


func _is_wanted() -> bool:
	if not game.airport.is_day() or game.guide.is_leading():
		return false
	var is_new_here: bool = Session.is_career() and game.airport.id == GameConfig.AIRPORTS[0]
	return Settings.data.rule_pause or (is_new_here and game.reader.clock.day <= FIRST_DAYS)
