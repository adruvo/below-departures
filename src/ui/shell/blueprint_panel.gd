class_name BlueprintPanel
extends PanelContainer
## Machines the player saved to build again. The newest copy waits on top to be kept.

signal taken(parts: Array)
## A page that has to lie above everything.
signal code_wanted(dialog: CodePage)

const WIDTH: float = 420.0
const MOST: int = 12

var _plans: PlanBook
var _list: VBoxContainer
var _fresh: Array = []


func set_up(plans: PlanBook) -> void:
	_plans = plans


func _init() -> void:
	theme_type_variation = &"PaperPanel"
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
		Juice.fade_in(self, Tokens.CALM_TIME if Juice.reduced_motion else Tokens.PAPER_TIME)
		var first: Button = _list.find_children("*", "Button", true, false)[0]
		if InputHints.device == InputGlyphs.Device.GAMEPAD:
			UiOverlay.focus(first)


## Before the keys of the game, which would open the menu.
func _shortcut_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel") and not UiOverlay.covers(self):
		get_viewport().set_input_as_handled()
		toggle()


func _rebuild() -> void:
	Ui.clear(_list)
	var head: HBoxContainer = Ui.row(_list)
	Ui.label(head, "BLUEPRINTS_TITLE", &"PaperHeading").size_flags_horizontal = SIZE_EXPAND_FILL
	Ui.tool(head, "close", "HINT_BACK", toggle)
	var saved: Array[Dictionary] = SaveProfile.blueprints(Save.data)
	if saved.is_empty() and _fresh.is_empty():
		Ui.paragraph(_list, "BLUEPRINTS_EMPTY", &"PaperBody", WIDTH)
	if not _fresh.is_empty() and saved.size() < MOST:
		Ui.button(_list, "BLUEPRINTS_KEEP", &"GoButton", _keep)
	var screening: Array = _plans.screening()
	if not screening.is_empty():
		var block: Button = _add_plan(_list, screening, "BLUEPRINTS_SCREENING")
		block.pressed.connect(_lay.bind(screening))
	for index: int in saved.size():
		_add_line(str(saved[index]["code"]), index)
	if saved.size() < MOST:
		Ui.button(_list, "BLUEPRINTS_PASTE", &"PlainButton", _ask_for_code)


func _add_line(code: String, index: int) -> void:
	var row: HBoxContainer = Ui.row(_list, 8)
	var parts: Array = PlanBook.parts_of(code)
	var take: Button = _add_plan(row, parts, "BLUEPRINTS_LINE")
	take.pressed.connect(_take.bind(code))
	Ui.tool(row, "share", "BLUEPRINTS_SHARE", _share.bind(code), 52.0)
	Ui.tool(row, "erase", "BLUEPRINTS_DROP", _drop.bind(index), 52.0)


## A button with the picture of a machine, how many parts it has and what they cost.
func _add_plan(home: Control, parts: Array, words: String) -> Button:
	var take: Button = Ui.button(home, "", &"PlainButton")
	take.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	take.custom_minimum_size = Vector2(0.0, 84.0)
	take.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	take.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	take.text = tr(words).format(
		{"parts": parts.size(), "cost": Amounts.money(PlanBook.cost_of(parts))}
	)
	var plan: PlanPicture = PlanPicture.create(parts, Vector2(110.0, 68.0))
	plan.position = Vector2(10.0, 8.0)
	take.add_child(plan)
	return take


func _lay(parts: Array) -> void:
	toggle()
	taken.emit(parts)


func _take(code: String) -> void:
	toggle()
	taken.emit(_plans.for_here(code))


func _share(code: String) -> void:
	DisplayServer.clipboard_set(code)
	Events.toast_requested.emit("CODE_COPIED")


func _ask_for_code() -> void:
	toggle()
	var dialog: CodePage = CodePage.create("blueprint")
	dialog.accepted.connect(_on_code)
	code_wanted.emit(dialog)


func _on_code(code: String, _content: Dictionary) -> void:
	_add(code)
	toggle()


func _keep() -> void:
	var code: String = _plans.code_of(_fresh)
	_fresh = []
	_add(code)


func _add(code: String) -> void:
	var saved: Array[Dictionary] = SaveProfile.blueprints(Save.data)
	saved.append({"code": code})
	_store(saved)


func _drop(index: int) -> void:
	var saved: Array[Dictionary] = SaveProfile.blueprints(Save.data)
	saved.remove_at(index)
	_store(saved)


func _store(saved: Array[Dictionary]) -> void:
	SaveProfile.store_blueprints(Save.data, saved)
	Save.save_game()
	_rebuild()
