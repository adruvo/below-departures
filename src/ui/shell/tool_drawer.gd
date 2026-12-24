class_name ToolDrawer
extends PanelContainer
## The parts of one group with their prices, over its tile in the case.

signal picked(part: PartForSale, group: PartGroup)
signal pointed(tile: ToolTile)

var group: PartGroup

var _row: HBoxContainer


func _init() -> void:
	theme_type_variation = &"CaseBar"
	_row = Ui.row(self, Tokens.GAP_SMALL)
	visible = false


## `keys` for each part, "" for none.
func open(new_group: PartGroup, keys: PackedStringArray, chosen: String) -> void:
	group = new_group
	Ui.clear(_row)
	for index: int in group.parts.size():
		var part: PartForSale = group.parts[index]
		var tile: ToolTile = ToolTile.in_drawer(group, part)
		tile.key = keys[index]
		tile.pressed.connect(picked.emit.bind(part, group))
		tile.mouse_entered.connect(pointed.emit.bind(tile))
		tile.mouse_exited.connect(pointed.emit.bind(null))
		_row.add_child(tile)
	_fit()
	choose(chosen)
	reset_size()
	var is_new: bool = not visible
	visible = true
	if is_new:
		Audio.play(&"ui_click")
		if not Juice.reduced_motion:
			Juice.fade_in(self, Tokens.DRAWER_TIME)


func close() -> void:
	if visible:
		visible = false
		pointed.emit(null)


## Which of the tiles is in the hand.
func choose(kind: String) -> void:
	for tile: ToolTile in _row.get_children():
		tile.set_pressed_no_signal(tile.part.kind == kind)
		tile.queue_redraw()


## Money or prices are others now.
func refresh() -> void:
	for tile: ToolTile in _row.get_children():
		tile.show_part(tile.part)
	_fit()


func _fit() -> void:
	var height: float = 0.0
	for tile: ToolTile in _row.get_children():
		height = maxf(height, tile.name_height())
	for tile: ToolTile in _row.get_children():
		tile.make_room_for(height)


func tile_of(kind: String) -> ToolTile:
	for tile: ToolTile in _row.get_children():
		if tile.part.kind == kind:
			return tile
	return null
