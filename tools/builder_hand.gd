extends RefCounted
## Builds what the solver bot planned the way a player would: picks tools, turns parts, clicks
## fields, sets rules in the panel.

const DIRS: PackedStringArray = ["east", "south", "west", "north"]
const Driver: GDScript = preload("res://tools/driver.gd")

var _driver: Driver
var _game: Game


func _init(driver: Driver, game: Game) -> void:
	_driver = driver
	_game = game


## Carries out an edit command of the bot by hand. Returns what could not be built.
func build(plan: Dictionary) -> int:
	await _see_everything()
	for cell: Array in Fields.list(plan, "remove"):
		await _driver.move(_screen(Fields.cell({"cell": cell})))
		await _driver.key(KEY_X)
	var kinds: Dictionary[String, Array] = {}
	for part: Dictionary in Fields.list(plan, "place"):
		var kind: String = part["kind"]
		if not kinds.has(kind):
			kinds[kind] = []
		kinds[kind].append(part)
	for kind: String in kinds:
		for part: Dictionary in kinds[kind]:
			await _place(part)
	_game.tool.put_away()
	for part: Dictionary in Fields.list(plan, "place"):
		await _set_rule(part)
	await _driver.key(KEY_ESCAPE)
	return _missing(Fields.list(plan, "place"))


func _see_everything() -> void:
	var rig: CameraRig = _game.view.rig
	rig.look_at_cell(Vector2(_game.airport.size) * 0.5 + Vector2(0.0, -1.0), 88.0, 20.0)
	await _driver.wait(0.9)


func _screen(cell: Vector2i) -> Vector2:
	var point: Vector3 = Vector3(cell.x + 0.5, BagView.BELT_HEIGHT * 0.5, cell.y + 0.5)
	return _game.view.rig.camera.unproject_position(point)


func _place(part: Dictionary) -> void:
	var tool: BuildTool = _game.tool
	var kind: String = part["kind"]
	if tool.kind != kind:
		await _driver.press(_game.hud().bar.button_of(kind))
	while tool.dir != DIRS.find(str(part["dir"])):
		await _driver.key(KEY_R)
	if tool.mirror != Fields.flag(part, "mirror"):
		await _driver.key(KEY_F)
	await _driver.click(_screen(Fields.cell(part)))


func _set_rule(part: Dictionary) -> void:
	var rule: Dictionary = RuleText.rule_of(part)
	if rule.is_empty():
		return
	await _driver.click(_screen(Fields.cell(part)))
	var editor: RuleEditor = _game.hud().part.rule_editor()
	if editor == null:
		return
	if rule["by"] == "flight":
		for flight: int in Fields.list(rule, "flights"):
			await _driver.press(editor.button_of_flight(flight))
	elif rule["by"] == "status":
		await _driver.press(editor.button_of_way("status"))
		await _driver.press(editor.button_of_answer(str(rule["status"])))
	await _driver.frames(2)


## Compares the floor with the plan.
func _missing(parts: Array) -> int:
	var missing: int = 0
	for part: Dictionary in parts:
		var there: Dictionary = _game.airport.sim.part_at(Fields.cell(part))
		if there.get("kind") != part["kind"] or there.get("dir") != part["dir"]:
			missing += 1
			printerr("not as planned at %s: %s" % [Fields.cell(part), part["kind"]])
		elif str(RuleText.rule_of(there)) != str(RuleText.rule_of(part)):
			missing += 1
			printerr("rule at %s: %s" % [Fields.cell(part), RuleText.rule_of(there)])
	return missing
