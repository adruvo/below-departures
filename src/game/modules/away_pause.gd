class_name AwayPause
extends GameModule
## Nobody looks after the airport while the window is left or the pad is gone: the day waits.


func join(new_game: Game) -> void:
	super(new_game)
	Input.joy_connection_changed.connect(_on_pad_changed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not DevTools.is_automated():
		wait()


func wait() -> void:
	if game == null or game.airport == null or not Settings.data.play.pause_away:
		return
	if game.airport.is_day() and not game.is_closing:
		game.pages.open_pause()


func _on_pad_changed(_pad: int, is_there: bool) -> void:
	if not is_there and InputHints.device == InputGlyphs.Device.GAMEPAD:
		wait()
