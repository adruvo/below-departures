extends GdUnitTestSessionHook
## After the last test every sound ends before the engine does, as when a player quits the game.


func _init() -> void:
	super("QuietEnd", "Ends all sounds before the engine goes down")


func startup(_session: GdUnitTestSession) -> GdUnitResult:
	return GdUnitResult.success()


func shutdown(_session: GdUnitTestSession) -> GdUnitResult:
	await Audio.hush()
	return GdUnitResult.success()
