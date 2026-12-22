extends RefCounted
## Builds what the solver bot planned the way a player would: picks tools, turns parts, clicks
## fields, sets rules in the panel.

const DIRS: PackedStringArray = ["east", "south", "west", "north"]
const RING: String = "sorter_track"
const Driver: GDScript = preload("res://tools/driver.gd")

var _driver: Driver
var _game: Game


func _init(driver: Driver, game: Game) -> void:
	_driver = driver
	_game = game


## Carries out an edit command of the bot by hand. Returns what could not be built.
func build(whole_plan: Dictionary) -> int:
	for pair: Array in Fields.list(whole_plan, "stands"):
		var flight: int = pair[0]
		var stand: int = pair[1]
		await _send_to_stand(flight, stand)
	await _see_everything()
	for parcel: int in Fields.list(whole_plan, "parcels"):
		await _buy(parcel)
	var plan: Dictionary = Fields.group(whole_plan, "machine")
	for cell: Array in Fields.list(plan, "remove"):
		var at: Vector2i = Fields.cell({"cell": cell})
		await _look_at_floor(at)
		await _driver.move(screen(at))
		await _driver.key(KEY_X)
	for floor: int in range(_game.airport.floors - 1, -1, -1):
		await _build_floor(
			Fields.list(plan, "place").filter(
				func(part: Dictionary) -> bool: return Floors.of(Fields.cell(part)) == floor
			)
		)
	await _driver.key(KEY_ESCAPE)
	return _missing(Fields.list(plan, "place"))


## All parts that stand on one floor, kind by kind, then their rules.
func _build_floor(parts: Array) -> void:
	if parts.is_empty():
		return
	var first: Dictionary = parts[0]
	await _look_at_floor(Fields.cell(first))
	var kinds: Dictionary[String, Array] = {}
	for part: Dictionary in parts:
		var kind: String = part["kind"]
		if not kinds.has(kind):
			kinds[kind] = []
		kinds[kind].append(part)
	if kinds.has(RING):
		await _draw_ring(kinds[RING])
		kinds.erase(RING)
	for kind: String in kinds:
		for part: Dictionary in kinds[kind]:
			await _place(part)
	_game.tool.put_away()
	for part: Dictionary in parts:
		await _set_rule(part)


## The key for the other floor, and the time the camera takes to get there.
func _look_at_floor(cell: Vector2i) -> void:
	if _game.view.floor != Floors.of(cell):
		await _driver.key(KEY_V)
		await _driver.wait(0.9)


## Presses the gate on the board until the flight is where it should be.
func _send_to_stand(flight: int, stand: int) -> void:
	var board: DeparturesBoard = _game.hud().board
	if board.is_folded():
		await _driver.press(board.fold_button())
		await _driver.frames(3)
	var button: Button = board.stand_button(flight)
	for step: int in _game.airport.stand_count():
		if button.text == str(stand + 1):
			return
		await _driver.press(button)


func _buy(parcel: int) -> void:
	var land: Dictionary = Fields.list(_game.airport.map, "parcels")[parcel]
	var middle: Vector2i = Vector2i(Fields.area(Fields.list(land, "area")).get_center())
	await _look_at_floor(middle)
	await _driver.click(screen(middle))
	await _driver.wait(0.5)
	var dialog: ConfirmDialog = _game.find_child("ConfirmDialog", true, false)
	await _driver.press(dialog.confirm_button())
	await _driver.wait(0.5)


func _see_everything() -> void:
	if not _game.hud().board.is_folded():
		await _driver.press(_game.hud().board.fold_button())
	var rig: CameraRig = _game.view.rig
	rig.look_at_cell(Vector2(_game.airport.size) * 0.5 + Vector2(0.0, -1.0), 88.0, 20.0)
	await _driver.wait(0.9)


## Where a field is on the screen.
func screen(cell: Vector2i) -> Vector2:
	var middle: Vector3 = Floors.spot(cell, BagView.BELT_HEIGHT * 0.5)
	return _game.view.rig.camera.unproject_position(middle)


func _place(part: Dictionary) -> void:
	var tool: BuildTool = _game.tool
	var kind: String = part["kind"]
	if tool.kind != kind:
		await _driver.press(_game.hud().bar.button_of(kind))
	while tool.dir != DIRS.find(str(part["dir"])):
		await _driver.key(KEY_R)
	if tool.mirror != Fields.flag(part, "mirror"):
		await _driver.key(KEY_F)
	await _driver.click(screen(Fields.cell(part)))


## The sorter is one drag from corner to corner. Its exits come later, on top of it.
func _draw_ring(tracks: Array) -> void:
	var area: Rect2i = BuildTool.bounds_of(tracks)
	var clockwise: bool = true
	for part: Dictionary in tracks:
		if Fields.cell(part).y == area.position.y and part["dir"] in ["east", "west"]:
			clockwise = part["dir"] == "east"
	await _driver.press(_game.hud().bar.button_of(RING))
	if _game.tool.mirror == clockwise:
		await _driver.key(KEY_F)
	var from: Vector2 = screen(area.position)
	var to: Vector2 = screen(area.end - Vector2i.ONE)
	await _driver.drag(PackedVector2Array([from, from.lerp(to, 0.5), to]))


func _set_rule(part: Dictionary) -> void:
	var rule: Dictionary = RuleText.rule_of(part)
	if rule.is_empty():
		return
	await _driver.click(screen(Fields.cell(part)))
	if rule["by"] == "flight":
		for flight: int in Fields.list(rule, "flights"):
			var answer: Control = (await _editor()).button_of_flight(flight)
			await _driver.press(answer)
	elif rule["by"] in ["status", "kind"]:
		var way: String = rule["by"]
		await _driver.press((await _editor()).button_of_way(way))
		await _driver.press((await _editor()).button_of_answer(str(rule[way])))
	await _driver.frames(2)


## The panel with the rule, after its buttons found their places.
func _editor() -> RuleEditor:
	await _driver.frames(3)
	return _game.hud().part.rule_editor()


## Compares the floor with the plan.
func _missing(parts: Array) -> int:
	var missing: int = 0
	for part: Dictionary in parts:
		var there: Dictionary = _game.airport.sim.part_at(Fields.cell(part))
		var is_same: bool = there.get("mirror", false) == part.get("mirror", false)
		for field: String in ["kind", "dir"]:
			is_same = is_same and there.get(field) == part[field]
		if not is_same:
			missing += 1
			printerr("not as planned at %s: %s" % [Fields.cell(part), part["kind"]])
		elif str(RuleText.rule_of(there)) != str(RuleText.rule_of(part)):
			missing += 1
			printerr("rule at %s: %s" % [Fields.cell(part), RuleText.rule_of(there)])
	return missing
