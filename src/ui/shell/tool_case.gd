class_name ToolCase
extends PanelContainer
## The bar at the bottom: a tile for each group of parts. A press takes the part of the group that
## was used last. A second press, or a longer one, opens its drawer. On the keyboard the number of
## the group takes it and opens the drawer for a moment: the same number again takes the next part
## of the group, another one the part in that place. `1` is a belt, `1` `3` an express belt.

signal pointed(tile: ToolTile)
## The drawer was opened or closed.
signal drawer_moved

## So long after a key the drawer waits for the next one.
const WAIT_SECONDS: float = 1.8
const SHIFT: String = "\u21e7"
const KEYS: String = "1234567890"
## The setting has keys for so many parts, plain and with Shift. For those after them the player
## finds an action among the keys, see `later_parts`.
const WITH_KEY: int = 20
const LATER: String = "part_%d"
const MOST_PARTS: int = 24

var drawer: ToolDrawer = ToolDrawer.new()

var _is_aside: bool = false
var _port: Port
var _row: HBoxContainer
## The trigger that opens the wheel, for a pad.
var _wheel_key: KeyMark
var _tiles: Dictionary[StringName, ToolTile] = {}
## Seconds until a drawer that a key has opened closes by itself, 0 for one that stays.
var _closes_in: float = 0.0


func set_up(port: Port) -> void:
	_port = port
	theme_type_variation = &"CaseBar"
	var line: HBoxContainer = Ui.row(self, Tokens.GAP_SMALL)
	_wheel_key = KeyMark.create(&"build_menu", false, 40.0)
	line.add_child(_wheel_key)
	_row = Ui.row(line, Tokens.GAP_SMALL)
	drawer.picked.connect(_on_picked)
	drawer.pointed.connect(pointed.emit)
	port.read.changed.connect(_on_changed)
	port.hand.changed.connect(_show_hand)
	Events.input_device_changed.connect(func(_device: int) -> void: _show_keys())
	Events.setting_changed.connect(func(_key: StringName) -> void: _show_keys())
	_on_changed(AirportReader.SHOP)


## On a small screen the tiles stand closer, so that more of the hall is seen.
func set_tight(is_tight: bool) -> void:
	var gap: int = Tokens.GAP_SMALL / 2 if is_tight else Tokens.GAP_SMALL
	_row.add_theme_constant_override("separation", gap)


func tile_of(group: StringName) -> ToolTile:
	return _tiles.get(group)


## Where a part is to be had, null while it is locked.
func tile_with(kind: String) -> ToolTile:
	var group: PartGroup = _port.read.shop.group_of(kind)
	return null if group == null else tile_of(group.id)


func close_drawer() -> void:
	if drawer.visible:
		drawer.close()
		drawer_moved.emit()


## The wheel shows the same parts: meanwhile the case makes room.
func set_aside(is_aside: bool) -> void:
	_is_aside = is_aside
	_show_if_wanted()


func _show_if_wanted() -> void:
	visible = not _is_aside and not _port.read.shop.groups.is_empty()


func _process(delta: float) -> void:
	if _closes_in > 0.0:
		_closes_in -= delta
		if _closes_in <= 0.0:
			close_drawer()


## A press on the hall means the hall.
func _unhandled_input(event: InputEvent) -> void:
	for number: int in range(WITH_KEY + 1, MOST_PARTS + 1):
		if event.is_action_pressed(LATER % number) and _take_by_key(number):
			get_viewport().set_input_as_handled()
			return
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		close_drawer()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event
	if not key.pressed or key.echo or key.is_command_or_control_pressed():
		return
	if key.physical_keycode < KEY_0 or key.physical_keycode > KEY_9:
		return
	var number: int = KEYS.find(String.chr(key.physical_keycode)) + 1
	var is_known: bool
	if Settings.data.part_keys:
		is_known = _take_by_key(number + (KEYS.length() if key.shift_pressed else 0))
	else:
		is_known = _take_by_number(number)
	if is_known:
		get_viewport().set_input_as_handled()


func _take_by_number(number: int) -> bool:
	var is_other: bool = drawer.visible and number != drawer.group.number
	if is_other and number <= drawer.group.parts.size():
		_on_picked(drawer.group.parts[number - 1], drawer.group)
		return true
	var group: PartGroup = _port.read.shop.group_number(number)
	if group == null:
		return false
	var place: int = group.parts.find(group.part_of(_port.hand.kind))
	if place < 0:
		_port.hand.take(_port.hand.part_of(group), group)
	else:
		_port.hand.take(group.parts[(place + 1) % group.parts.size()], group)
	if group.parts.size() > 1:
		_open(group)
		_closes_in = WAIT_SECONDS
	else:
		close_drawer()
	return true


## Every part has a key of its own, the second ten with Shift. The same key puts it away.
func _take_by_key(number: int) -> bool:
	var kinds: PackedStringArray = PartCatalog.kinds()
	if number > kinds.size():
		return false
	var kind: String = kinds[number - 1]
	var group: PartGroup = _port.read.shop.group_of(kind)
	if group == null:
		return false
	if _port.hand.kind == kind:
		_port.hand.put_away()
	else:
		_port.hand.take(group.part_of(kind), group)
	return true


## The actions of the parts that came after the first twenty, with the title of each.
static func later_parts(kinds: PackedStringArray) -> Dictionary[StringName, String]:
	var found: Dictionary[StringName, String] = {}
	for number: int in range(WITH_KEY + 1, mini(kinds.size(), MOST_PARTS) + 1):
		found[StringName(LATER % number)] = PartCatalog.title(kinds[number - 1])
	return found


## "3", or an arrow and "3" for a part of the second ten.
static func key_of(kind: String) -> String:
	var number: int = PartCatalog.kinds().find(kind)
	if number >= WITH_KEY:
		return InputGlyphs.action_text(LATER % (number + 1), InputGlyphs.Device.KEYBOARD)
	var key: String = KEYS[number % KEYS.length()]
	return key if number < KEYS.length() else SHIFT + key


func _on_changed(what: StringName) -> void:
	if what != AirportReader.SHOP:
		return
	var groups: Array[PartGroup] = _port.read.shop.groups
	var is_same: bool = groups.size() == _tiles.size()
	for group: PartGroup in groups:
		is_same = is_same and _tiles.has(group.id) and _tiles[group.id].group == group
	if not is_same:
		_fill(groups)
	if drawer.visible:
		drawer.refresh()


func _fill(groups: Array[PartGroup]) -> void:
	close_drawer()
	Ui.clear(_row)
	_tiles.clear()
	for group: PartGroup in groups:
		var tile: ToolTile = ToolTile.in_bar(group)
		tile.pressed.connect(_on_pressed.bind(tile))
		tile.held.connect(_on_held.bind(group))
		tile.mouse_entered.connect(pointed.emit.bind(tile))
		tile.mouse_exited.connect(pointed.emit.bind(null))
		_row.add_child(tile)
		_tiles[group.id] = tile
	_show_if_wanted()
	_show_keys()
	_show_hand()


func _show_keys() -> void:
	var is_keyboard: bool = InputHints.device == InputGlyphs.Device.KEYBOARD
	for group: StringName in _tiles:
		var has_key: bool = is_keyboard and not Settings.data.part_keys
		_tiles[group].key = str(_tiles[group].group.number) if has_key else ""


func _show_hand() -> void:
	var hand: Hand = _port.hand
	for group: StringName in _tiles:
		var tile: ToolTile = _tiles[group]
		var is_mine: bool = tile.group.part_of(hand.kind) != null
		tile.show_part(hand.part_of(tile.group))
		tile.set_pressed_no_signal(is_mine)
	drawer.choose(hand.kind)
	if hand.tool != Hand.PART:
		close_drawer()


func _on_pressed(tile: ToolTile) -> void:
	var group: PartGroup = tile.group
	tile.set_pressed_no_signal(group.part_of(_port.hand.kind) != null)
	if tile.was_held():
		return
	_closes_in = 0.0
	if group.part_of(_port.hand.kind) == null:
		_port.hand.take(_port.hand.part_of(group), group)
		if drawer.visible:
			_open_or_close(group)
	elif group.parts.size() == 1:
		_port.hand.put_away()
	elif drawer.visible and drawer.group == group:
		close_drawer()
	else:
		_open(group)


## Whoever has a drawer open and changes the group sees the drawer of that one.
func _open_or_close(group: PartGroup) -> void:
	if group.parts.size() > 1:
		_open(group)
	else:
		close_drawer()


func _on_held(group: PartGroup) -> void:
	_closes_in = 0.0
	if group.part_of(_port.hand.kind) == null:
		_port.hand.take(_port.hand.part_of(group), group)
	if group.parts.size() > 1:
		_open(group)


func _on_picked(part: PartForSale, group: PartGroup) -> void:
	_port.hand.take(part, group)
	close_drawer()


func _open(group: PartGroup) -> void:
	var keys: PackedStringArray = PackedStringArray()
	for index: int in group.parts.size():
		if InputHints.device != InputGlyphs.Device.KEYBOARD:
			keys.append("")
		elif Settings.data.part_keys:
			keys.append(key_of(group.parts[index].kind))
		else:
			keys.append(str(index + 1))
	drawer.open(group, keys, _port.hand.kind)
	drawer_moved.emit()
