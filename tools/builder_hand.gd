extends RefCounted
## Builds what the solver bot planned the way a player would: picks tools, turns parts, clicks
## fields, sets rules in the panel.

const DIRS: PackedStringArray = ["east", "south", "west", "north"]
## Parts that turn to the belt beside them. They come last, when all belts are there.
const SIDED: PackedStringArray = ["diverter", "scanner", "sorter_exit"]
const STEPS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const RING: String = "sorter_track"
const EXIT: String = "sorter_exit"
const CART: String = "cart_start"
const CART_END: String = "cart_end"
const MENDING_DISTANCE: float = 30.0
const PLANNING_DISTANCE: float = 88.0
const FARTHEST: float = 150.0
## Nobody clicks closer to the edge of the screen.
const SCREEN_EDGE: float = 8.0
const Driver: GDScript = preload("res://tools/driver.gd")
const RingDrags := preload("res://tools/ring_drags.gd")

var _driver: Driver
var _game: Game


func _init(driver: Driver, game: Game) -> void:
	_driver = driver
	_game = game
	game.tool.refused.connect(
		func(problem: String) -> void:
			printerr("%s refused at %s: %s" % [game.tool.kind, game.tool.cell, problem])
	)


## Carries out an edit command of the bot by hand. Returns what could not be built.
func build(whole_plan: Dictionary) -> int:
	await _see_everything()
	for parcel: int in Fields.list(whole_plan, "parcels"):
		await _buy(parcel)
	# A gate on new land can be picked only once the land is bought.
	var stands: Array = Fields.list(whole_plan, "stands")
	for pair: Array in stands:
		var flight: int = pair[0]
		var stand: int = pair[1]
		await _send_to_stand(flight, stand)
	if not stands.is_empty():
		await _see_everything()
	var plan: Dictionary = Fields.group(whole_plan, "machine")
	for cell: Array in Fields.list(plan, "remove"):
		var at: Vector2i = Fields.cell({"cell": cell})
		await _look_at_floor(at)
		await _driver.move(await _reach(at))
		await _driver.key(KEY_DELETE)
	for floor: int in range(_game.airport.floors - 1, -1, -1):
		await _build_floor(
			Fields.list(plan, "place").filter(
				func(part: Dictionary) -> bool: return Floors.of(Fields.cell(part)) == floor
			)
		)
	# With nothing left to close this key would open the pause menu.
	if _game.hud().part.visible:
		await _driver.key(KEY_ESCAPE)
	return _missing(Fields.list(plan, "place")) + _astray(stands)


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
		var exits: Array = kinds.get(EXIT, [])
		for ring: Array in RingDrags.groups(_standing_rings(), kinds[RING] + exits):
			for exit: Dictionary in await _draw_ring(ring):
				if not exits.any(_stands_with.bind(exit)):
					exits.append(exit)
					parts.append(exit)
		kinds[EXIT] = exits
		kinds.erase(RING)
	var carts: Array = kinds.get(CART, [])
	var ends: Array = kinds.get(CART_END, [])
	kinds.erase(CART)
	kinds.erase(CART_END)
	var order: Array[String] = kinds.keys()
	order.sort_custom(
		func(one: String, other: String) -> bool: return one not in SIDED and other in SIDED
	)
	for kind: String in order:
		kinds[kind].sort_custom(_turns_before)
		for part: Dictionary in kinds[kind]:
			await _place(part)
	# Stations turn to the belts beside them, so carts are the last.
	for start: Dictionary in carts:
		var goal: Vector2i = Fields.cell({"cell": Fields.group(start, "config")["partner"]})
		var end: Dictionary = ends.filter(_stands_at.bind(goal))[0]
		await _draw_cart(start, end)
	_game.tool.put_away()
	for part: Dictionary in parts:
		await _set_lead(part)
		await _set_rule(part)
		if not _has_rule(part):
			var shown: Dictionary = _game.hud().part.part()
			print("%s has no rule yet, the panel shows %s" % [Fields.cell(part), shown.get("cell")])
			await _driver.wait(0.3)
			await _set_rule(part)


## Parts that look the same way one after the other: that saves turning them.
static func _turns_before(one: Dictionary, other: Dictionary) -> bool:
	return str([one["dir"], one["mirror"]]) < str([other["dir"], other["mirror"]])


## The key for the other floor, and the time the camera takes to get there.
func _look_at_floor(cell: Vector2i) -> void:
	if _game.view.floor != Floors.of(cell):
		await _driver.key(KEY_V)
		await _driver.wait(0.9)


## Opens the list of gates from the board and picks the one the flight should leave from.
func _send_to_stand(flight: int, stand: int) -> void:
	var board: DeparturesBoard = _game.hud().board
	if board.is_folded():
		await _driver.press(board.fold_button())
		await _driver.frames(3)
	var button: Button = board.stand_button(flight)
	if button.text == str(stand + 1):
		return
	await _driver.press(button)
	await _driver.frames(3)
	await _driver.press(_game.hud().gates.gate_button(stand))


func _buy(parcel: int) -> void:
	var land: Dictionary = Fields.list(_game.airport.map, "parcels")[parcel]
	var middle: Vector2i = Vector2i(Fields.area(Fields.list(land, "area")).get_center())
	await _look_at_floor(middle)
	await _driver.click(await _reach(middle))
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
	var middle: Vector2 = Vector2(_game.airport.size) * 0.5 + Vector2(0.0, -1.0)
	_look_down(rig, middle, distance)
	while _is_under_the_bar() and distance < FARTHEST:
		distance += 4.0
		_look_down(rig, middle, distance)
	await _driver.wait(0.9)


static func _look_down(rig: CameraRig, middle: Vector2, distance: float) -> void:
	rig.look_at_cell(middle, distance, 20.0)
	rig.cut()


## Whether the last row of the hall lies behind the tools at the bottom of the screen.
func _is_under_the_bar() -> bool:
	var size: Vector2i = _game.airport.size
	var bar: float = _game.hud().bar.global_position.y
	return maxf(screen(Vector2i(0, size.y)).y, screen(size).y) > bar


## Where a field is on the screen, after a look at it if a panel or the sign of another part lies
## over it.
func _reach(cell: Vector2i) -> Vector2:
	if _is_covered(screen(cell)):
		await _look_at(cell, PLANNING_DISTANCE)
	var sign: Vector2i = _game.view.cell_of_sign(screen(cell))
	if _game.tool.mode == BuildTool.Mode.SELECT and sign not in [FloatingSign.NOTHING, cell]:
		await _look_at(cell, MENDING_DISTANCE)
	return screen(cell)


func _look_at(cell: Vector2i, distance: float) -> void:
	_game.view.rig.look_at_cell(Vector2(Floors.flat(cell)), distance, 20.0)
	_game.view.rig.cut()
	await _driver.frames(2)


func _is_covered(at: Vector2) -> bool:
	var hud: Hud = _game.hud()
	if not hud.get_global_rect().grow(-SCREEN_EDGE).has_point(at):
		return true
	return hud.covered().any(func(panel: Rect2) -> bool: return panel.has_point(at))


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
	await _driver.click(await _reach(Fields.cell(part)))


static func _stands_with(one: Dictionary, other: Dictionary) -> bool:
	return Fields.cell(one) == Fields.cell(other)


static func _stands_at(part: Dictionary, cell: Vector2i) -> bool:
	return Fields.cell(part) == cell


func _standing_rings() -> Dictionary[Vector2i, Dictionary]:
	var there: Dictionary[Vector2i, Dictionary] = {}
	var floor: Rect2i = Rect2i(Vector2i.ZERO, _game.airport.size)
	for part: Dictionary in _game.airport.sim.parts_in(floor):
		if part["kind"] in [RING, EXIT]:
			there[Fields.cell(part)] = part
	return there


## A loop is drawn anew: what stands of it goes first, then come a rectangle and a drag for every
## bend. Its exits come later, on top of it. Returns those that stood there before.
func _draw_ring(tracks: Array) -> Array:
	var before: Dictionary[Vector2i, Dictionary] = _standing_rings()
	var steps: Dictionary[Vector2i, Vector2i] = {}
	var exits: Array = []
	for part: Dictionary in tracks:
		var cell: Vector2i = Fields.cell(part)
		steps[cell] = cell + STEPS[DIRS.find(str(part["dir"]))]
		if not before.has(cell):
			continue
		if part["kind"] == EXIT:
			exits.append(part)
		await _driver.move(await _reach(cell))
		await _driver.key(KEY_DELETE)
	var drags: Array[Rect2i] = RingDrags.of(steps)
	if drags.is_empty():
		printerr("nobody can draw this loop: %s" % steps)
	# The button of the tool in the hand would put it away.
	if _game.tool.kind != RING:
		await _driver.press(_game.hud().bar.button_of(RING))
	if _game.tool.mirror == RingDrags.is_clockwise(steps):
		await _driver.key(KEY_F)
	for area: Rect2i in drags:
		var last: Vector2i = area.end - Vector2i.ONE
		await _see(area)
		var from: Vector2 = screen(area.position)
		await _driver.drag(PackedVector2Array([from, from.lerp(screen(last), 0.5), screen(last)]))
	return exits


## Moves the camera so that a whole area is in the picture, clear of the panels.
func _see(area: Rect2i) -> void:
	var last: Vector2i = area.end - Vector2i.ONE
	var distance: float = PLANNING_DISTANCE
	_look_down(_game.view.rig, Vector2(area.get_center()), distance)
	while distance < FARTHEST and (_is_covered(screen(area.position)) or _is_covered(screen(last))):
		distance += 4.0
		_look_down(_game.view.rig, Vector2(area.get_center()), distance)
	await _driver.frames(2)


## One drag from where bags get on to where they get off. The key turns the second station.
func _draw_cart(start: Dictionary, end: Dictionary) -> void:
	var from: Vector2i = Fields.cell(start)
	var to: Vector2i = Fields.cell(end)
	if _game.tool.kind != CART:
		await _driver.press(_game.hud().bar.button_of(CART))
	await _see(Rect2i(from, Vector2i.ZERO).expand(to).grow_individual(0, 0, 1, 1))
	await _driver.move(screen(from))
	await _driver.button(true)
	await _driver.move(screen(to))
	for turn: int in DIRS.size():
		if _game.tool.plan.size() < 2 or _game.tool.plan[1]["dir"] == end["dir"]:
			break
		await _driver.key(KEY_R)
	await _driver.button(false)


static func _lead_of(part: Dictionary) -> int:
	var config: Variant = part.get("config")
	return Fields.group(part, "config").get("lead", 0) if config is Dictionary else 0


## Opens the panel of a part. When the sign of its neighbour lies over it, the first click means the
## neighbour and the second one the part.
func _select(cell: Vector2i) -> void:
	for click: int in 2:
		await _driver.click(await _reach(cell))
		await _driver.frames(2)
		var shown: Dictionary = _game.hud().part.part()
		if not shown.is_empty() and Fields.cell(shown) == cell:
			return


## How many seconds before the gate a store lets its bags go.
func _set_lead(part: Dictionary) -> void:
	var lead: int = _lead_of(part)
	if lead == _lead_of(_game.airport.sim.part_at(Fields.cell(part))):
		return
	await _select(Fields.cell(part))
	await _driver.frames(3)
	await _driver.press(_game.hud().part.lead_button(lead))
	await _driver.frames(2)


func _has_rule(part: Dictionary) -> bool:
	var there: Dictionary = _game.airport.sim.part_at(Fields.cell(part))
	return str(RuleText.rule_of(there)) == str(RuleText.rule_of(part))


func _set_rule(part: Dictionary) -> void:
	var rule: Dictionary = RuleText.rule_of(part)
	if rule.is_empty() or _has_rule(part):
		return
	var now: Dictionary = RuleText.rule_of(_game.airport.sim.part_at(Fields.cell(part)))
	await _select(Fields.cell(part))
	var way: String = rule["by"]
	if way != "flight":
		await _driver.press((await _editor()).button_of_way(way))
	# Flights and gates are lists, the others have one answer.
	if way in ["flight", "gate"]:
		var had: Array = Fields.list(now, way + "s") if now.get("by") == way else []
		for number: int in Fields.list(rule, way + "s"):
			if number not in had:
				await _driver.press((await _editor()).button_of_answer(number))
		for number: int in had:
			if number not in Fields.list(rule, way + "s"):
				await _driver.press((await _editor()).button_of_answer(number))
	else:
		await _driver.press((await _editor()).button_of_answer(str(rule[way])))
	await _driver.frames(2)
	var stands: Dictionary = RuleText.rule_of(_game.airport.sim.part_at(Fields.cell(part)))
	if Fields.flag(stands, "except") != Fields.flag(rule, "except"):
		await _driver.press((await _editor()).except_switch())
		await _driver.frames(2)


## The panel with the rule, after its buttons found their places.
func _editor() -> RuleEditor:
	await _driver.frames(3)
	return _game.hud().part.rule_editor()


## How many flights did not get the gate of the plan.
func _astray(stands: Array) -> int:
	var gates: Dictionary[int, int] = {}
	for state: Dictionary in _game.airport.sim.flights():
		gates[Fields.whole(state, "id")] = Fields.whole(state, "stand")
	var astray: int = 0
	for pair: Array in stands:
		var flight: int = pair[0]
		var stand: int = pair[1]
		if gates.get(flight) != stand:
			astray += 1
			printerr("flight %d is not at gate %d" % [flight, stand + 1])
	return astray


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
		elif _lead_of(there) != _lead_of(part):
			missing += 1
			printerr(
				"%s lets go %d s early, not %d" % [part["cell"], _lead_of(there), _lead_of(part)]
			)
	return missing
