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
## So long the picture may be on its way to a place.
const FLIGHT_SECONDS: float = 2.0
const MENDING_DISTANCE: float = 30.0
const CROWDED_DISTANCE: float = 18.0
const PLANNING_DISTANCE: float = 88.0
const FARTHEST: float = 150.0
## Nobody clicks closer to the edge of the screen.
const SCREEN_EDGE: float = 8.0
## Until the drawer with a part is open.
const MOST_PRESSES: int = 4
const Driver: GDScript = preload("res://tools/driver.gd")
const PlanCheck := preload("res://tools/plan_check.gd")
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
	await _clear(Fields.list(plan, "remove"))
	for floor: int in range(_game.airport.floors - 1, -1, -1):
		await _build_floor(
			Fields.list(plan, "place").filter(
				func(part: Dictionary) -> bool: return Floors.of(Fields.cell(part)) == floor
			)
		)
	await _fill_gaps(Fields.list(plan, "place"))
	# With nothing left to close this key would open the pause menu.
	if _game.ui().part.visible:
		await _driver.key(KEY_ESCAPE)
	return (
		PlanCheck.missing(_game.airport.sim, Fields.list(plan, "place"))
		+ PlanCheck.astray(_game.airport.sim, stands)
	)


## Takes away what is not in the plan. What still stands afterwards is looked at closely and
## taken away.
func _clear(cells: Array) -> void:
	for is_second: bool in [false, true]:
		for cell: Array in cells:
			var at: Vector2i = Fields.cell({"cell": cell})
			if _game.airport.sim.part_at(at).is_empty():
				continue
			await _look_at_floor(at)
			if is_second:
				print("still there: %s at %s" % [_game.airport.sim.part_at(at)["kind"], at])
				await _look_at(at, MENDING_DISTANCE)
			await _driver.move(await _reach(at))
			await _driver.key(KEY_DELETE)


## A second look at the plan, as anybody takes one: what is not there yet is put there. Says so,
## because a click that got lost may be the fault of the game.
func _fill_gaps(parts: Array) -> void:
	for part: Dictionary in parts:
		var cell: Vector2i = Fields.cell(part)
		if part["kind"] in [RING, CART, CART_END] or not _game.airport.sim.part_at(cell).is_empty():
			continue
		print("drawn again: %s at %s" % [part["kind"], cell])
		await _look_at_floor(cell)
		await place(part)
		_game.tool.put_away()
		await _set_lead(part)
		await _set_hold(part)
		await _set_rule(part)


## Stops the clock and draws a new belt over the one that smokes. Returns whether it helped.
func mend(cell: Vector2i) -> bool:
	await _driver.key(KEY_SPACE)
	await _look_at_floor(cell)
	_game.view.rig.look_at_cell(Vector2(Floors.flat(cell)), MENDING_DISTANCE, 16.0)
	await _driver.wait(0.9)
	await place(_game.airport.sim.part_at(cell))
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
			await place(part)
	# Stations turn to the belts beside them, so carts are the last.
	for start: Dictionary in carts:
		var goal: Vector2i = Fields.cell({"cell": Fields.group(start, "config")["partner"]})
		var end: Dictionary = ends.filter(_stands_at.bind(goal))[0]
		await _draw_cart(start, end)
	_game.tool.put_away()
	for part: Dictionary in parts:
		await _set_lead(part)
		await _set_hold(part)
		await _set_rule(part)
		if not _has_rule(part):
			var shown: PartNow = _game.ui().part.part
			var place: Vector2i = shown.cell if shown != null else Floors.NOWHERE
			print("%s has no rule yet, the label shows %s" % [Fields.cell(part), place])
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
	var board: PlanBoard = _game.ui().plan
	if board.is_folded():
		await _driver.press(board.fold_button())
		await _driver.frames(3)
	var line: PlanLine = board.line_of(flight)
	if line.flight.gate == stand:
		return
	await _driver.press(line)
	await _driver.frames(3)
	await _driver.press(board.chooser.gate_button(stand))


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
	if not _game.ui().plan.is_folded():
		await _driver.press(_game.ui().plan.fold_button())
	var hint: HintCard = _game.ui().hint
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
	var bar: float = _game.ui().button_of("belt").global_position.y
	return maxf(screen(Vector2i(0, size.y)).y, screen(size).y) > bar


## Where a field is on the screen, after a look at it if a panel or the sign of another part lies
## over it.
func _reach(cell: Vector2i) -> Vector2:
	# While the picture flies to a place, a field is somewhere else a moment later.
	await _driver.until(_game.view.rig.is_at_rest, FLIGHT_SECONDS)
	if _is_covered(screen(cell)):
		await _look_at(cell, PLANNING_DISTANCE)
	var sign: FloatingSign = _game.view.signs.sign_at(screen(cell))
	var is_far: bool = _game.view.rig.distance > MENDING_DISTANCE
	var looks: bool = _game.tool.mode == BuildTool.Mode.SELECT
	if is_far and looks and sign != null and sign.stands_for != cell:
		await _look_at(cell, MENDING_DISTANCE)
	return screen(cell)


func _look_at(cell: Vector2i, distance: float) -> void:
	_game.view.rig.look_at_cell(Vector2(Floors.flat(cell)), distance, 20.0)
	_game.view.rig.cut()
	await _driver.frames(2)


func _is_covered(at: Vector2) -> bool:
	var hud: Shell = _game.ui()
	if not hud.get_global_rect().grow(-SCREEN_EDGE).has_point(at):
		return true
	return hud.covered().any(func(panel: Rect2) -> bool: return panel.has_point(at))


## Where a field is on the screen.
func screen(cell: Vector2i) -> Vector2:
	var middle: Vector3 = Floors.spot(cell, BagView.BELT_HEIGHT * 0.5)
	return _game.view.rig.camera.unproject_position(middle)


## Takes a part from the bar, if need be with a second press and its drawer.
func take_part(kind: String) -> void:
	await _driver.press(_game.ui().button_of(kind))
	var shell: Shell = _game.ui()
	if _game.tool.kind == kind:
		return
	for turn: int in MOST_PRESSES:
		# The drawer finds its place first.
		await _driver.frames(3)
		var tile: ToolTile = shell.case.drawer.tile_of(kind)
		if tile != null and shell.case.drawer.visible:
			await _driver.press(tile)
			return
		await _driver.press(shell.button_of(kind))
	print("no drawer has %s, the hand holds %s" % [kind, _game.tool.kind])


## Puts down one part.
func place(part: Dictionary) -> void:
	var tool: BuildTool = _game.tool
	var kind: String = part["kind"]
	if tool.kind != kind:
		await take_part(kind)
	while tool.dir != DIRS.find(str(part["dir"])):
		await _driver.key(KEY_R)
	if tool.mirror != Fields.flag(part, "mirror"):
		await _driver.key(KEY_T)
	var cell: Vector2i = Fields.cell(part)
	var floor: Rect2i = Rect2i(Vector2i.ZERO, _game.airport.size)
	var before: String = str(_game.airport.sim.parts_in(floor))
	await _driver.click(await _reach(cell))
	var stands: Dictionary = _game.airport.sim.part_at(cell)
	var is_kind: bool = stands.get("kind") == kind
	if is_kind and not _is_other_side(stands, part):
		return
	# A hand that slipped takes it back and looks closer.
	if str(_game.airport.sim.parts_in(floor)) != before:
		await _driver.key(KEY_Z, true)
	await _look_at(cell, MENDING_DISTANCE)
	await _driver.move(screen(cell))
	await _driver.frames(2)
	# The tool looks for a side by itself.
	for turn: int in 2:
		var plan: Dictionary = {} if tool.plan.is_empty() else tool.plan[0]
		if not plan.is_empty() and _is_other_side(plan, part):
			await _driver.key(KEY_T)
	await _driver.click(screen(cell))


static func _is_other_side(one: Dictionary, other: Dictionary) -> bool:
	return Fields.flag(one, "mirror") != Fields.flag(other, "mirror")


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
		await take_part(RING)
	if _game.tool.mirror == RingDrags.is_clockwise(steps):
		await _driver.key(KEY_T)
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
		await take_part(CART)
	await _see(Rect2i(from, Vector2i.ZERO).expand(to).grow_individual(0, 0, 1, 1))
	await _driver.move(screen(from))
	await _driver.button(true)
	await _driver.move(screen(to))
	for turn: int in DIRS.size():
		if _game.tool.plan.size() < 2 or _game.tool.plan[1]["dir"] == end["dir"]:
			break
		await _driver.key(KEY_R)
	await _driver.button(false)


## Opens the panel of a part. When the sign of its neighbour lies over it, the first click means the
## neighbour and the second one the part. Where signs crowd it takes a closer look. Returns whether
## the panel shows the part.
func _select(cell: Vector2i) -> bool:
	for distance: float in [0.0, 0.0, CROWDED_DISTANCE, CROWDED_DISTANCE]:
		if distance > 0.0:
			await _look_at(cell, distance)
		await _driver.click(await _reach(cell))
		await _driver.frames(2)
		var shown: PartNow = _game.ui().part.part
		if shown != null and shown.cell == cell:
			return true
	return false


## How many seconds before the gate a store lets its bags go.
func _set_lead(part: Dictionary) -> void:
	var lead: int = PlanCheck.lead_of(part)
	if lead == PlanCheck.lead_of(_game.airport.sim.part_at(Fields.cell(part))):
		return
	if not await _select(Fields.cell(part)):
		return
	await _driver.frames(3)
	await _driver.press(_game.ui().part.settings.lead_button(lead))
	await _driver.frames(2)


## What a bar waits for: first the kind, then how much of it.
func _set_hold(part: Dictionary) -> void:
	var cell: Vector2i = Fields.cell(part)
	if PlanCheck.has_hold(_game.airport.sim.part_at(cell), part) or not await _select(cell):
		return
	for amount: bool in [false, true]:
		await _driver.frames(3)
		await _driver.press(_game.ui().part.settings.hold_button(HoldNow.read(part), amount))
	await _driver.frames(2)


func _has_rule(part: Dictionary) -> bool:
	var there: Dictionary = _game.airport.sim.part_at(Fields.cell(part))
	return PlanCheck.has_rule(_game.airport.sim, there, part)


func _set_rule(part: Dictionary) -> void:
	var rule: Dictionary = RuleText.rule_of(part)
	if rule.is_empty() or _has_rule(part):
		return
	var now: Dictionary = RuleText.rule_of(_game.airport.sim.part_at(Fields.cell(part)))
	if not await _select(Fields.cell(part)):
		return
	var way: String = rule["by"]
	# Its label opens at what it asks now.
	if way != "flight" or str(now.get("by", "none")) not in ["none", "flight"]:
		await _editor()
		await _driver.press(_game.ui().part.tabs().tab_of(StringName(way)))
	# Flights and gates are lists, the others have one answer.
	if way in ["flight", "gate"]:
		var had: Array = Fields.list(now, way + "s") if now.get("by") == way else []
		for number: int in Fields.list(rule, way + "s"):
			if number not in had:
				await _answer(way, number)
		for number: int in had:
			if number not in Fields.list(rule, way + "s"):
				await _answer(way, number)
	else:
		await _driver.press((await _editor()).answer_named(str(rule[way])))
	await _driver.frames(2)
	var stands: Dictionary = RuleText.rule_of(_game.airport.sim.part_at(Fields.cell(part)))
	if Fields.flag(stands, "except") != Fields.flag(rule, "except"):
		await _driver.press((await _editor()).except_switch())
		await _driver.frames(2)


## A flight that stays away tomorrow is not among the answers.
func _answer(way: String, number: int) -> void:
	var answer: AnswerButton = _answer_to(await _editor(), way, number)
	if answer != null:
		await _driver.press(answer)


static func _answer_to(sheet: RuleSheet, way: String, number: int) -> AnswerButton:
	return sheet.answer_of_flight(number) if way == "flight" else sheet.answer_of_gate(number)


## The label with the rule, after its buttons found their places.
func _editor() -> RuleSheet:
	await _driver.frames(3)
	return _game.ui().part.sheet
