class_name SaveKeeper
extends GameModule
## Writes the airport into the save: now and then, before anything big, and when the window closes.

const EVERY: float = 45.0

var _left: float = EVERY


func advance(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		store()


func store(is_morning: bool = false) -> void:
	_left = EVERY
	if game.is_closing:
		return
	Session.keep(game.airport, is_morning)
	Save.save_game()


func _notification(what: int) -> void:
	if game == null:
		return
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		store()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and not DevTools.is_automated():
		if game.airport.is_day() and not get_tree().paused and not game.is_closing:
			game.pages.open_pause()
