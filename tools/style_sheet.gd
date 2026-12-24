extends Control
## Every material and style of the interface on one page, for judging the look and for finding what
## a change of the theme broke. Run, once for each size of the interface:
##   godot --path . --resolution 1920x1080 -- --styles=C:/shots/styles scale=1.5
## Without a file name the page stays open.

const WORDS: String = "Gate 6 stands still"

## Path and first part of the name of the picture, from --styles=PATH.
var argument: String = ""


func _ready() -> void:
	var scale_of: String = "1.0"
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("scale="):
			scale_of = word.get_slice("=", 1)
	get_tree().root.content_scale_factor = scale_of.to_float()
	get_tree().current_scene.queue_free()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var floor_color: ColorRect = ColorRect.new()
	floor_color.color = Color("39496b")
	floor_color.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(floor_color)
	var columns: HBoxContainer = Ui.row(FitBox.page(self), 24)
	_paper(Ui.column(columns, 16))
	_cases(Ui.column(columns, 16))
	_buttons(Ui.column(columns, 16))
	_icons(Ui.column(columns, 16))
	if argument == "1":
		return
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s_%s.png" % [argument, scale_of])
	get_tree().quit()


func _paper(parent: Control) -> void:
	var sheet: VBoxContainer = Ui.column(Ui.panel(parent, &"PaperPanel"), 8)
	for look: String in MaterialStyles.LABELS:
		if look.begins_with("Paper"):
			var line: HBoxContainer = Ui.row(sheet, 14)
			Ui.label(line, WORDS if look != "PaperHuge" else "Tomorrow", StringName(look), false)
			Ui.label(line, look, &"PaperTiny", false)
	var inset: HBoxContainer = Ui.row(Ui.panel(sheet, &"PaperInset"), 14)
	Ui.label(inset, "+$1 240", &"PaperNumber", false).modulate = Color.WHITE
	for color: Color in [Tokens.good(), Tokens.bad()]:
		var word: Label = Ui.label(inset, "+12", &"PaperStrong", false)
		word.add_theme_color_override("font_color", color)
	inset.add_child(KeyMark.create(&"rotate_part", true))
	sheet.add_child(StampMark.create("SIGNED", Tokens.STAMP_BLUE))


func _cases(parent: Control) -> void:
	var case: VBoxContainer = Ui.column(Ui.panel(parent, &"CasePanel"), 8)
	for look: String in MaterialStyles.LABELS:
		if look.begins_with("Case"):
			Ui.label(case, "%s  %s" % [WORDS, look], StringName(look), false)
	case.add_child(KeyMark.create(&"rotate_part", false))
	for height: float in [58.0, 40.0, 28.0]:
		var flaps: FlapText = FlapText.create(int(420.0 / height / 0.7), height)
		case.add_child(flaps)
		flaps.show_text("12:00 ŽILINA")
	var note: HBoxContainer = Ui.row(Ui.panel(parent, &"TroubleNote"), 14)
	Ui.picture(note, Ui.icon("jam"), 36.0).modulate = Tokens.ALARM
	var lines: VBoxContainer = Ui.column(note, 0)
	Ui.label(lines, WORDS, &"PaperStrong", false)
	Ui.label(lines, "23 bags wait", &"PaperSmall", false)
	Ui.label(Ui.panel(parent, &"PinPanel"), WORDS, &"PinText", false)
	Ui.label(Ui.panel(parent, &"CaseTip"), "Belt x 14", &"CaseStrong", false)
	Ui.panel(parent, &"RailPanel").custom_minimum_size = Vector2(420.0, 7.0)
	var wood: PanelContainer = Ui.panel(parent, &"WoodPanel")
	Ui.label(Ui.panel(wood, &"PaperPanel"), "On the clipboard", &"PaperHeading", false)


func _buttons(parent: Control) -> void:
	var sheet: VBoxContainer = Ui.column(Ui.panel(parent, &"PaperPanel"), 14)
	for look: StringName in [
		&"GoButton", &"PlainButton", &"PlainSmall", &"RowButton", &"TabButton"
	]:
		_states(sheet, look, String(look))
	var case: VBoxContainer = Ui.column(Ui.panel(parent, &"CaseBar"), 14)
	_states(case, &"CaseButton", "2x")
	_states(case, &"RoundButton", "")
	_states(case, &"CardButton", "1")


## Still, with the focus, chosen, and not to be had.
func _states(parent: Control, look: StringName, text: String) -> void:
	var line: HBoxContainer = Ui.row(parent, 22)
	for state: int in 4:
		var button: Button = Ui.button(line, text, look)
		if text.is_empty():
			button.icon = Ui.icon("undo")
			button.expand_icon = true
			button.custom_minimum_size = Vector2(46.0, 46.0)
		if look == &"CardButton":
			button.custom_minimum_size = Vector2(86.0, 76.0)
		button.disabled = state == 3
		button.toggle_mode = state == 2
		button.button_pressed = state == 2
		if state == 1:
			var ring: Panel = Panel.new()
			ring.add_theme_stylebox_override("panel", get_theme_stylebox(&"focus", look))
			ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			button.add_child(ring)


func _icons(parent: Control) -> void:
	for look: StringName in [&"PaperPanel", &"CasePanel"]:
		var grid: GridContainer = GridContainer.new()
		grid.columns = 7
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 12)
		Ui.panel(parent, look).add_child(grid)
		for file: String in ResourceLoader.list_directory("res://assets/icons"):
			if file.ends_with(".svg"):
				var icon: TextureRect = Ui.picture(grid, Ui.icon(file.get_basename()), 32.0)
				icon.modulate = Tokens.INK if look == &"PaperPanel" else Tokens.CREAM
