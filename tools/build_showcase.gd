extends SceneTree
## Plays the first airport with the solver bot into a busy day and saves that moment as
## content/showcase.json, the airport behind the main menu.
## Run: tools\build_showcase.cmd

const TARGET: String = "res://content/showcase.json"
const SEED: int = 11
const DAY: int = 12
const SECONDS: float = 150.0
const STEPS: int = 200


func _init() -> void:
	var airport: Airport = Airport.open("puddleton", SEED)
	for day: int in DAY:
		airport.sim.let_bot_prepare()
		var problem: String = airport.order({"do": "open_day"})
		if not problem.is_empty():
			printerr("day %d does not open: %s" % [day + 1, problem])
			quit(1)
			return
		while airport.is_day() and (day < DAY - 1 or airport.now() < SECONDS):
			airport.run(STEPS)
	var file: FileAccess = FileAccess.open(TARGET, FileAccess.WRITE)
	file.store_string(airport.sim.save_text())
	file.close()
	print("day %d with %d bags in %s" % [DAY, airport.sim.bag_count(), TARGET])
	quit()
