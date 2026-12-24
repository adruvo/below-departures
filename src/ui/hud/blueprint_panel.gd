class_name BlueprintPanel
extends PanelContainer
## Machines the player saved to build again. The newest copy waits on top to be kept.

signal taken(parts: Array)
## A page that has to lie above everything.
signal code_wanted(dialog: CodeDialog)

const WIDTH: float = 420.0
const MOST: int = 12

var _airport: Airport
var _list: VBoxContainer
var _fresh: Array = []


func set_up(airport: Airport) -> void:
	_airport = airport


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
	if saved.size() < MOST:
		Ui.button(_list, "BLUEPRINTS_PASTE", &"SmallButton", _ask_for_code)


func _add_line(blueprint: Dictionary, index: int) -> void:
	var row: HBoxContainer = Ui.row(_list, 8)
	var parts: Array = Fields.list(blueprint, "parts")
	var take: Button = Ui.button(row, "", &"ChipButton", _take.bind(blueprint))
	take.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	take.custom_minimum_size = Vector2(0.0, 84.0)
	take.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	take.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	take.text = tr("BLUEPRINTS_LINE").format(
		{"number": index + 1, "parts": parts.size(), "cost": Amounts.money(_cost_of(parts))}
	)
	var plan: PlanPicture = PlanPicture.create(parts, Vector2(110.0, 68.0))
	plan.position = Vector2(10.0, 8.0)
	take.add_child(plan)
	var share: Button = _tool_button(row, "share", _share.bind(blueprint))
	share.tooltip_text = "BLUEPRINTS_SHARE"
	var drop: Button = _tool_button(row, "erase", _drop.bind(index))
	drop.tooltip_text = "BLUEPRINTS_DROP"


func _tool_button(row: Control, icon: String, pressed: Callable) -> Button:
	var button: Button = Ui.button(row, "", &"ToolButton", pressed)
	button.icon = Ui.icon(icon)
	button.expand_icon = true
	button.custom_minimum_size = Vector2(52.0, 52.0)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return button


## Rules about flights and gates of another airport mean nothing here and stay behind.
func _take(blueprint: Dictionary) -> void:
	toggle()
	taken.emit(_airport.sim.fit_parts(_home_of(blueprint), Fields.list(blueprint, "parts")))


func _share(blueprint: Dictionary) -> void:
	var code: String = ShareCode.of_blueprint(_home_of(blueprint), Fields.list(blueprint, "parts"))
	DisplayServer.clipboard_set(code)
	Events.toast_requested.emit("CODE_COPIED")


## Where a blueprint was copied. Those of the first version do not say it.
func _home_of(blueprint: Dictionary) -> String:
	return str(blueprint.get("airport", _airport.id))


func _ask_for_code() -> void:
	toggle()
	var dialog: CodeDialog = CodeDialog.create("blueprint")
	dialog.accepted.connect(_on_code)
	code_wanted.emit(dialog)


func _on_code(_code: String, content: Dictionary) -> void:
	var saved: Array[Dictionary] = SaveProfile.blueprints(Save.data)
	saved.append({"airport": content["airport"], "parts": content["parts"]})
	_store(saved)
	toggle()


func _keep() -> void:
	var saved: Array[Dictionary] = SaveProfile.blueprints(Save.data)
	saved.append({"airport": _airport.id, "parts": _fresh})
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
