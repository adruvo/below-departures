class_name AdviceDesk
extends GameModule
## Has the day that is over played again with whatever could have helped, while the player reads the
## report. Only what brought more bags gets into the advice.

var _adviser: Adviser = Adviser.new()


func begin() -> void:
	game.airport.happened.connect(_on_event)


func advance(_delta: float) -> void:
	if not _adviser.is_thinking() or not _adviser.is_done(game.airport.sim):
		return
	game.reader.reports.is_thinking = false
	game.reader.changed.emit(AirportReader.ADVICE)


func _on_event(event: Dictionary) -> void:
	if event["type"] == "day_ended":
		game.reader.reports.is_thinking = true
		_adviser.think(game.airport.sim)
