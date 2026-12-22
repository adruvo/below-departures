class_name BlueprintPanel
extends PanelContainer
## Machines the player saved to build again. The newest copy waits on top to be kept.

signal taken(parts: Array)

const WIDTH: float = 420.0
const MOST: int = 12

var _list: VBoxContainer
var _fresh: Array = []


func _init() -> void:
	theme_type_variation = &"BoardPanel"
	_list = Ui.column(self, 8)
	visible = false


## Remembers what was copied last, so that it can be kept.
func offer(parts: Array) -> void:
	_fresh = parts
	if visible:
		_rebuild()


func toggle() -> void:
	visible = not visible
	if visible:
		_rebuild()
		Juice.fade_in(self, 0.12)
		var first: Button = _list.find_children("*", "Button", true, false)[0]
		if InputHints.device == InputGlyphs.Device.GAMEPAD:
			UiOverlay.focus(first)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		toggle()


func _rebuild() -> void:
	Ui.clear(_list)
	var head: HBoxContainer = Ui.row(_list)
	Ui.label(head, "BLUEPRINTS_TITLE", &"PanelTitle").size_flags_horizontal = SIZE_EXPAND_FILL
	var close: Button = Ui.button(head, "", &"ToolButton", toggle)
	close.icon = Ui.icon("close")
	close.expand_icon = true
	close.custom_minimum_size = Vector2(44.0, 44.0)
	var saved: Array[Dictionary] = SaveProfile.blueprints(Save.data)
	if saved.is_empty() and _fresh.is_empty():
		Ui.paragraph(_list, "BLUEPRINTS_EMPTY", &"DimLabel", WIDTH)
	if not _fresh.is_empty() and saved.size() < MOST:
		Ui.button(_list, "BLUEPRINTS_KEEP", &"PrimaryButton", _keep)
	for index: int in saved.size():
		_add_line(saved[index], index)


func _add_line(blueprint: Dictionary, index: int) -> void:
	var row: HBoxContainer = Ui.row(_list, 8)
	var parts: Array = Fields.list(blueprint, "parts")
	var take: Button = Ui.button(row, "", &"ChipButton", func() -> void: _take(parts))
	take.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	take.custom_minimum_size = Vector2(0.0, 84.0)
	take.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	take.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	take.text = tr("BLUEPRINTS_LINE").format(
		{"number": index + 1, "parts": parts.size(), "cost": Ui.money(_cost_of(parts))}
	)
	var plan: PlanPicture = PlanPicture.create(parts, Vector2(110.0, 68.0))
	plan.position = Vector2(10.0, 8.0)
	take.add_child(plan)
	var drop: Button = Ui.button(row, "", &"ToolButton", _drop.bind(index))
	drop.icon = Ui.icon("erase")
	drop.expand_icon = true
	drop.custom_minimum_size = Vector2(52.0, 52.0)
	drop.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _take(parts: Array) -> void:
	toggle()
	taken.emit(parts)


func _keep() -> void:
	var saved: Array[Dictionary] = SaveProfile.blueprints(Save.data)
	saved.append({"parts": _fresh})
	_fresh = []
	_store(saved)


func _drop(index: int) -> void:
	var saved: Array[Dictionary] = SaveProfile.blueprints(Save.data)
	saved.remove_at(index)
	_store(saved)


func _store(saved: Array[Dictionary]) -> void:
	SaveProfile.store_blueprints(Save.data, saved)
	Save.save_game()
	_rebuild()


static func _cost_of(parts: Array) -> int:
	var cost: int = 0
	for part: Dictionary in parts:
		cost += PartCatalog.cost(str(part["kind"]))
	return cost
