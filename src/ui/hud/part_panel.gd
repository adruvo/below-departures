class_name PartPanel
extends PanelContainer
## Everything about the part the player pointed at: what it does, its rule or its preferred
## side, and the ways to turn or remove it.

signal closed

## Sides a merge or splitter can prefer: name in the simulation and text.
const MERGE_SIDES: Dictionary[String, String] = {
	"": "SIDE_TURNS", "back": "SIDE_BACK", "left": "SIDE_LEFT", "right": "SIDE_RIGHT"
}
const SPLIT_SIDES: Dictionary[String, String] = {
	"": "SIDE_TURNS", "front": "SIDE_FRONT", "left": "SIDE_LEFT", "right": "SIDE_RIGHT"
}
const WITH_LEAD: PackedStringArray = ["store", "tower"]
## Seconds before its gate opens that a store may let a bag go.
const LEADS: PackedInt32Array = [0, 4, 8, 12, 20, 30, 45, 60]
const LOOK_SECONDS: float = 0.5
const WITH_SIDES: PackedStringArray = ["belt", "fast_belt", "express_belt"]

var _airport: Airport
var _tool: BuildTool
var _part: Dictionary = {}
var _content: VBoxContainer
var _editor: RuleEditor
## What is wrong with the part as it stands, empty when nothing is.
var _fault_lines: VBoxContainer
var _mirror: Button
## What it takes and what it did today.
var _numbers: Label
var _until_look: float = 0.0


func set_up(airport: Airport, tool: BuildTool) -> void:
	_airport = airport
	_tool = tool
	theme_type_variation = &"BoardPanel"
	_content = Ui.column(self, 12)
	visible = false
	tool.selected.connect(show_part)
	airport.machine_changed.connect(_on_machine_changed)


## Opens for a part as SimWorld.part_at describes it, closes for {}.
func show_part(part: Dictionary) -> void:
	var was_open: bool = visible
	_part = part
	_editor = null
	_mirror = null
	Ui.clear(_content)
	visible = not part.is_empty()
	if not visible:
		if was_open:
			closed.emit()
		return
	_build(str(part["kind"]))
	if not was_open:
		Juice.fade_in(self, 0.12)
	if InputHints.device == InputGlyphs.Device.GAMEPAD:
		_focus_first()


func rule_editor() -> RuleEditor:
	return _editor


func part() -> Dictionary:
	return _part


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()


func _build(kind: String) -> void:
	var head: HBoxContainer = Ui.row(_content, 14)
	var sold_as: String = PartCatalog.sold_as(kind)
	if not sold_as.is_empty():
		Ui.picture(head, PartCatalog.thumbnail(sold_as), 64.0)
	var title: Label = Ui.label(head, PartCatalog.title(kind), &"PanelTitle")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close: Button = Ui.button(head, "", &"ToolButton", _close)
	close.icon = Ui.icon("close")
	close.custom_minimum_size = Vector2(44.0, 44.0)
	close.expand_icon = true
	close.focus_mode = Control.FOCUS_NONE
	_numbers = Ui.paragraph(_content, "", &"TinyLabel", RuleEditor.WIDTH)
	_numbers.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_show_numbers(_part)
	_fault_lines = Ui.column(_content, 0)
	if PartCatalog.has_trait(kind, PartCatalog.RULE):
		_editor = RuleEditor.new()
		_content.add_child(_editor)
		_editor.set_up(_airport, RuleText.rule_of(_part))
		_editor.changed.connect(_on_rule_changed)
	else:
		Ui.paragraph(_content, PartCatalog.explanation(kind), &"DimLabel", RuleEditor.WIDTH)
	if PartCatalog.has_trait(kind, PartCatalog.MERGES) and _entry_count() > 1:
		_add_sides("SIDE_MERGE_TITLE", MERGE_SIDES)
	elif kind == "splitter":
		_add_sides("SIDE_SPLIT_TITLE", SPLIT_SIDES)
	elif PartCatalog.has_trait(kind, PartCatalog.LEAD):
		_add_leads()
	if not sold_as.is_empty():
		_add_actions(kind)
	_show_fault()


func _process(delta: float) -> void:
	_until_look -= delta
	if visible and _until_look <= 0.0:
		_until_look = LOOK_SECONDS
		_show_numbers(_airport.sim.part_at(Fields.cell(_part)))


func _show_numbers(part: Dictionary) -> void:
	var lines: PackedStringArray = PackedStringArray()
	if not part.is_empty():
		lines = RateText.of_part(part)
	_numbers.text = "\n".join(lines)
	_numbers.visible = not lines.is_empty()


## What is wrong with this part comes first, and what to do about it.
func _show_fault() -> void:
	Ui.clear(_fault_lines)
	var fault: Dictionary = _airport.fault_at(Fields.cell(_part))
	_fault_lines.visible = not fault.is_empty()
	if _mirror != null:
		var helps: bool = fault.get("cause") == "wrong_way"
		_mirror.theme_type_variation = &"PrimaryButton" if helps else &"ChipButton"
	if fault.is_empty():
		return
	var sign_panel: PanelContainer = Ui.panel(_fault_lines, &"SignPanel")
	var words: VBoxContainer = Ui.column(sign_panel, 2)
	for text: String in [CauseText.title(_airport, fault), CauseText.repair(_airport, fault)]:
		var line: Label = Ui.paragraph(words, text, &"SignLabel", RuleEditor.WIDTH - 40.0)
		line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		line.add_theme_font_size_override("font_size", 24 if words.get_child_count() == 1 else 20)


func _add_sides(title: String, sides: Dictionary[String, String]) -> void:
	Ui.label(_content, title, &"SectionLabel")
	var row: HFlowContainer = Ui.flow(_content)
	row.custom_minimum_size.x = RuleEditor.WIDTH
	var config: Variant = _part.get("config")
	var now: String = ""
	if config is Dictionary:
		var fields: Dictionary = config
		now = str(fields["first"]) if fields.get("first") != null else ""
	for side: String in sides:
		var button: Button = Ui.button(row, sides[side], &"ChipButton", _on_side.bind(side))
		button.toggle_mode = true
		button.set_pressed_no_signal(side == now)


func _add_leads() -> void:
	Ui.label(_content, "LEAD_TITLE", &"SectionLabel")
	Ui.paragraph(_content, "LEAD_TEXT", &"DimLabel", RuleEditor.WIDTH)
	var row: HFlowContainer = Ui.flow(_content)
	row.custom_minimum_size.x = RuleEditor.WIDTH
	var config: Variant = _part.get("config")
	var now: int = 0
	if config is Dictionary:
		var fields: Dictionary = config
		now = Fields.whole(fields, "lead")
	for seconds: int in LEADS:
		var button: Button = Ui.button(row, "%d s" % seconds, &"ChipButton", _on_lead.bind(seconds))
		button.toggle_mode = true
		button.set_pressed_no_signal(seconds == now)


## The shortest head start to pick that is at least so long.
static func lead_for(seconds: int) -> int:
	for lead: int in LEADS:
		if lead >= seconds:
			return lead
	return LEADS[-1]


## The button that lets bags go so many seconds early, null when the part has none.
func lead_button(seconds: int) -> Button:
	for button: Button in _content.find_children("*", "Button", true, false):
		if button.text == "%d s" % seconds:
			return button
	return null


func _add_actions(kind: String) -> void:
	var row: HBoxContainer = Ui.row(_content, 10)
	if PartCatalog.has_trait(kind, PartCatalog.MIRROR) and kind != "sorter_track":
		_mirror = Ui.button(row, "PANEL_MIRROR", &"ChipButton", _on_mirror)
	Ui.button(row, "PANEL_REMOVE", &"ChipButton", _on_remove)


## Sides from which belts lead into this one.
func _entry_count() -> int:
	return Fields.whole(_part, "entries")


func _focus_first() -> void:
	if _editor != null:
		UiOverlay.focus(_editor.first_answer())
		return
	var buttons: Array[Node] = _content.find_children("*", "Button", true, false)
	for node: Node in buttons:
		var button: Button = node
		if button.focus_mode == Control.FOCUS_ALL:
			UiOverlay.focus(button)
			return


func _on_rule_changed(rule: Dictionary) -> void:
	if _tool.configure(Fields.cell(_part), {"rule": rule}):
		Audio.play(&"rule")


func _on_side(side: String) -> void:
	var first: Variant = null if side.is_empty() else side
	if _tool.configure(Fields.cell(_part), {"first": first}):
		_reload()


func _on_lead(seconds: int) -> void:
	if _tool.configure(Fields.cell(_part), {"lead": seconds}):
		_reload()


func _on_mirror() -> void:
	var turned: Dictionary = {}
	for field: String in ["kind", "cell", "dir", "config"]:
		turned[field] = _part[field]
	turned["mirror"] = not Fields.flag(_part, "mirror")
	_airport.order({"do": "edit", "place": [turned]})
	_reload()


func _on_remove() -> void:
	_tool.cell = Fields.cell(_part)
	_tool.erase_here()
	_close()


func _reload() -> void:
	show_part(_airport.sim.part_at(Fields.cell(_part)))


## Undo may have taken the part away, and what was wrong may be mended.
func _on_machine_changed() -> void:
	if not visible:
		return
	if _airport.sim.part_at(Fields.cell(_part)).is_empty():
		_close()
	else:
		_show_fault()


func _close() -> void:
	_tool.selected.emit({})
