extends RefCounted
## Builds what the solver bot planned the way a player would: picks tools, turns parts, clicks
## fields, sets rules in the panel.

const DIRS: PackedStringArray = ["east", "south", "west", "north"]
## Parts that turn to the belt beside them. They come last, when all belts are there.
const SIDED: PackedStringArray = ["diverter", "scanner", "sorter_exit"]
const RING: String = "sorter_track"
const MENDING_DISTANCE: float = 30.0
const PLANNING_DISTANCE: float = 88.0
const FARTHEST: float = 150.0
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


## Stops the clock and draws a new belt over the one that smokes. Returns whether it helped.
func mend(cell: Vector2i) -> bool:
	await _driver.key(KEY_SPACE)
	await _look_at_floor(cell)
	_game.view.rig.look_at_cell(Vector2(Floors.flat(cell)), MENDING_DISTANCE, 16.0)
	await _driver.wait(0.9)
	await _place(_game.airport.sim.part_at(cell))
	await _driver.key(KEY_ESCAPE)
	await _driver.key(KEY_SPACE)
	return _game.airport.sim.failing().is_empty()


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
	var order: Array[String] = kinds.keys()
	order.sort_custom(
		func(one: String, other: String) -> bool: return one not in SIDED and other in SIDED
	)
	for kind: String in order:
		kinds[kind].sort_custom(_turns_before)
		for part: Dictionary in kinds[kind]:
			await _place(part)
	_game.tool.put_away()
	for part: Dictionary in parts:
		await _set_rule(part)


## Parts that look the same way one after the other: that saves turning them.
static func _turns_before(one: Dictionary, other: Dictionary) -> bool:
	return str([one["dir"], one["mirror"]]) < str([other["dir"], other["mirror"]])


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
	var hint: HintCard = _game.hud().hint
	if hint.visible and hint.done_button().visible:
		await _driver.press(hint.done_button())
	var rig: CameraRig = _game.view.rig
	var distance: float = PLANNING_DISTANCE
	_look_down(rig, distance)
	while _is_under_the_bar() and distance < FARTHEST:
		distance += 4.0
		_look_down(rig, distance)
	await _driver.wait(0.9)


func _look_down(rig: CameraRig, distance: float) -> void:
	rig.look_at_cell(Vector2(_game.airport.size) * 0.5 + Vector2(0.0, -1.0), distance, 20.0)
	rig.cut()


## Whether the last row of the hall lies behind the tools at the bottom of the screen.
func _is_under_the_bar() -> bool:
	var size: Vector2i = _game.airport.size
	var bar: float = _game.hud().bar.global_position.y
	return maxf(screen(Vector2i(0, size.y)).y, screen(size).y) > bar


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
	var at: Vector2 = screen(Fields.cell(part))
	var panel: PartPanel = _game.hud().part
	if panel.visible and panel.get_global_rect().has_point(at):
		await _driver.key(KEY_ESCAPE)
	await _driver.click(at)
	var way: String = rule["by"]
	if way != "flight":
		await _driver.press((await _editor()).button_of_way(way))
	# Flights and gates are lists, the others have one answer.
	if way in ["flight", "gate"]:
		for number: int in Fields.list(rule, way + "s"):
			await _driver.press((await _editor()).button_of_answer(number))
	else:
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
			printerr("not as planned at %s: %s, not %s" % [Fields.cell(part), there, part])
		elif str(RuleText.rule_of(there)) != str(RuleText.rule_of(part)):
			missing += 1
			printerr("rule at %s: %s" % [Fields.cell(part), RuleText.rule_of(there)])
	return missing
