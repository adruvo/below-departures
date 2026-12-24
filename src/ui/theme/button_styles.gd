class_name ButtonStyles
extends RefCounted
## Adds the looks of all buttons to the theme. GoButton is the yellow one, at most one on a page;
## Plain... stands on paper, Case... in the dark case, Card... holds the picture of a part.


static func add_to(theme: Theme) -> void:
	_go(theme)
	_on_paper(theme)
	_choices(theme)
	_in_the_case(theme)
	_tabs(theme)
	_tiles(theme)


static func _go(theme: Theme) -> void:
	# The yellow one: at most one of them on a page.
	var strong: Font = MaterialStyles.font(MaterialStyles.OVERPASS, 800)
	_button(theme, "GoButton", strong, Tokens.TEXT_BIG, Tokens.GO_INK)
	var go: Dictionary[String, Color] = {
		"normal": Tokens.GO, "hover": Tokens.GO_HIGH, "pressed": Tokens.GO
	}
	for state: String in go:
		var is_down: bool = state == "pressed"
		var face: StyleBoxFlat = MaterialStyles.box(go[state], Tokens.RADIUS_TAG)
		face.border_color = Tokens.GO_EDGE
		face.border_width_bottom = 0 if is_down else 4
		face.shadow_color = Tokens.SHADOW
		face.shadow_size = 3 if is_down else 6
		face.shadow_offset = Vector2(0.0, 2.0)
		MaterialStyles.margins(face, Vector2(24.0, 11.0))
		face.content_margin_top = 13.0 if is_down else 11.0
		face.content_margin_bottom = 11.0 if is_down else 13.0
		theme.set_stylebox(state, "GoButton", face)
	var idle: StyleBoxFlat = MaterialStyles.box(Tokens.PAPER_LOW, Tokens.RADIUS_TAG)
	MaterialStyles.margins(idle, Vector2(24.0, 12.0))
	theme.set_stylebox("disabled", "GoButton", idle)
	theme.set_color("font_disabled_color", "GoButton", Tokens.INK_SOFT)


static func _on_paper(theme: Theme) -> void:
	# Takes something away: red letters in a red line.
	_button(
		theme,
		"RiskButton",
		MaterialStyles.font(MaterialStyles.OVERPASS, 700),
		Tokens.TEXT,
		Color("b3261a")
	)
	_line_button(theme, "RiskButton", Vector2(18.0, 9.0))
	for state: String in ["normal", "hover"]:
		var line: StyleBoxFlat = theme.get_stylebox(state, "RiskButton")
		line.border_color = Color("b3261a")
	# On paper: a line around it.
	# The loose one lies on the hall, not on paper, and brings its own.
	for name: String in ["PlainButton", "LooseButton"]:
		var face: FontVariation = MaterialStyles.font(MaterialStyles.OVERPASS, 700)
		_button(theme, name, face, Tokens.TEXT, Tokens.INK)
		_line_button(theme, name, Vector2(18.0, 9.0))
	var loose: StyleBoxFlat = theme.get_stylebox("normal", "LooseButton")
	loose.bg_color = Tokens.PAPER
	_button(
		theme,
		"PlainSmall",
		MaterialStyles.font(MaterialStyles.OVERPASS, 700),
		Tokens.TEXT_SMALL,
		Tokens.INK
	)
	_line_button(theme, "PlainSmall", Vector2(12.0, 6.0))
	# Only a picture, in ink.
	_button(
		theme,
		"PaperTool",
		MaterialStyles.font(MaterialStyles.OVERPASS, 700),
		Tokens.TEXT,
		Tokens.INK
	)
	_line_button(theme, "PaperTool", Vector2(9.0, 9.0))
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		theme.set_color("icon_%s_color" % state, "PaperTool", Tokens.INK)
	theme.set_color("icon_disabled_color", "PaperTool", Tokens.PAPER_LINE)
	# A line of a list on paper.
	_button(
		theme,
		"RowButton",
		MaterialStyles.font(MaterialStyles.OVERPASS, 600),
		Tokens.TEXT,
		Tokens.INK
	)
	var still: StyleBoxFlat = MaterialStyles.box(Color(Tokens.PAPER, 0.0), 4)
	still.border_width_bottom = 2
	still.border_color = Tokens.PAPER_LINE
	MaterialStyles.margins(still, Vector2(10.0, 6.0))
	var lit: StyleBoxFlat = still.duplicate()
	lit.bg_color = Tokens.CHOSEN_ROW
	_states(theme, "RowButton", [still, lit, lit, still])


static func _choices(theme: Theme) -> void:
	# One of several things on paper: pale, and framed when it is chosen.
	_button(
		theme,
		"ChoiceButton",
		MaterialStyles.font(MaterialStyles.OVERPASS, 700),
		Tokens.TEXT,
		Tokens.INK
	)
	var pale: StyleBoxFlat = MaterialStyles.box(Tokens.PAPER_LOW, Tokens.RADIUS_TAG)
	pale.set_border_width_all(4)
	pale.border_color = Tokens.PAPER_LOW
	var warmer: StyleBoxFlat = pale.duplicate()
	warmer.bg_color = Tokens.CHOSEN_ROW
	warmer.border_color = Tokens.PAPER_LINE
	var framed: StyleBoxFlat = pale.duplicate()
	framed.bg_color = Tokens.CHOSEN_ROW
	framed.border_color = Tokens.GO
	_states(theme, "ChoiceButton", [pale, warmer, framed, pale])
	_button(
		theme,
		"PatchButton",
		MaterialStyles.font(MaterialStyles.OVERPASS, 700),
		Tokens.TEXT_SMALL,
		Tokens.INK
	)
	_line_button(theme, "PatchButton", Vector2(14.0, 9.0))
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		theme.get_stylebox(state, "PatchButton").content_margin_left = 50.0
	# A whole boarding card.
	theme.set_type_variation("PassButton", "Button")
	var card: StyleBoxFlat = MaterialStyles.box(Tokens.PAPER, Tokens.RADIUS_CASE)
	card.set_border_width_all(5)
	card.border_color = Tokens.PAPER
	MaterialStyles.shade(card, 10)
	var card_lit: StyleBoxFlat = card.duplicate()
	card_lit.border_color = Tokens.CHOSEN_ROW
	var card_on: StyleBoxFlat = card.duplicate()
	card_on.border_color = Tokens.GO
	_states(theme, "PassButton", [card, card_lit, card_on, card])
	theme.set_stylebox("focus", "PassButton", FocusRing.create(Tokens.RADIUS_CASE))
	# A switch draws itself, the words keep clear of it.
	for name: String in ["SwitchButton", "SwitchRight"]:
		var face: FontVariation = MaterialStyles.font(MaterialStyles.OVERPASS, 600)
		_button(theme, name, face, Tokens.TEXT, Tokens.INK)
		var clear: StyleBoxEmpty = StyleBoxEmpty.new()
		MaterialStyles.margins(clear, Vector2(4.0, 6.0))
		clear.set_content_margin(SIDE_LEFT if name == "SwitchButton" else SIDE_RIGHT, 68.0)
		_states(theme, name, [clear, clear, clear, clear])


static func _in_the_case(theme: Theme) -> void:
	# In the case: speeds, the menu.
	_button(
		theme,
		"CaseButton",
		MaterialStyles.font(MaterialStyles.OVERPASS, 700),
		Tokens.TEXT,
		Tokens.CREAM
	)
	theme.set_color("font_pressed_color", "CaseButton", Tokens.GO_INK)
	theme.set_color("font_hover_pressed_color", "CaseButton", Tokens.GO_INK)
	theme.set_color("font_disabled_color", "CaseButton", Tokens.CREAM_DIM)
	var flat: StyleBoxFlat = MaterialStyles.box(Color(Tokens.CASE_RAISED, 0.0), 8)
	var raised: StyleBoxFlat = MaterialStyles.box(Tokens.CASE_EDGE, 8)
	var chosen: StyleBoxFlat = MaterialStyles.box(Tokens.GO, 8)
	for face: StyleBoxFlat in [flat, raised, chosen]:
		MaterialStyles.margins(face, Vector2(7.0, 5.0))
	_states(theme, "CaseButton", [flat, raised, chosen, flat])
	theme.set_type_variation("RoundButton", "CaseButton")
	var chip: StyleBoxFlat = MaterialStyles.box(Color(Tokens.CASE, 0.88), 23)
	var chip_lit: StyleBoxFlat = MaterialStyles.box(Tokens.CASE_EDGE, 23)
	var chip_on: StyleBoxFlat = MaterialStyles.box(Tokens.GO, 23)
	for face: StyleBoxFlat in [chip, chip_lit, chip_on]:
		MaterialStyles.margins(face, Vector2(10.0, 10.0))
		face.shadow_color = Tokens.SHADOW
		face.shadow_size = 5
	_states(theme, "RoundButton", [chip, chip_lit, chip_on, chip])
	theme.set_stylebox("focus", "RoundButton", FocusRing.create(23))
	# A line of the main menu: yellow behind its flaps when it is chosen.
	_button(
		theme,
		"MenuRow",
		MaterialStyles.font(MaterialStyles.OVERPASS, 700),
		Tokens.TEXT,
		Tokens.CREAM
	)
	var dark: StyleBoxEmpty = StyleBoxEmpty.new()
	_states(theme, "MenuRow", [dark, dark, dark, dark])
	theme.set_stylebox("focus", "MenuRow", dark)


static func _tabs(theme: Theme) -> void:
	# Sheets of the settings.
	_button(
		theme,
		"SheetTab",
		MaterialStyles.font(MaterialStyles.OVERPASS, 700),
		Tokens.TEXT,
		Tokens.INK
	)
	_line_button(theme, "SheetTab", Vector2(12.0, 9.0))
	var inked: StyleBoxFlat = MaterialStyles.box(Tokens.INK, Tokens.RADIUS_TAG)
	inked.set_border_width_all(2)
	inked.border_color = Tokens.INK
	MaterialStyles.margins(inked, Vector2(12.0, 9.0))
	for state: String in ["pressed", "hover_pressed"]:
		theme.set_stylebox(state, "SheetTab", inked)
		theme.set_color("font_%s_color" % state, "SheetTab", Tokens.CREAM)
	# Index tabs of a clipboard.
	_button(
		theme,
		"TabButton",
		MaterialStyles.font(MaterialStyles.OVERPASS, 700),
		Tokens.TEXT,
		Tokens.INK_SOFT
	)
	theme.set_color("font_pressed_color", "TabButton", Tokens.INK)
	theme.set_color("font_hover_pressed_color", "TabButton", Tokens.INK)
	var back: StyleBoxFlat = MaterialStyles.box(Tokens.PAPER_LOW, 9)
	back.corner_radius_bottom_left = 0
	back.corner_radius_bottom_right = 0
	MaterialStyles.margins(back, Vector2(16.0, 9.0))
	var warm: StyleBoxFlat = back.duplicate()
	warm.bg_color = Tokens.PAPER_LOW.lerp(Tokens.PAPER, 0.5)
	var front: StyleBoxFlat = back.duplicate()
	front.bg_color = Tokens.PAPER
	_states(theme, "TabButton", [back, warm, front, back])


## The pictures of the parts stand on pale card: belts are dark and vanish on dark tiles.
static func _tiles(theme: Theme) -> void:
	_button(
		theme,
		"CardButton",
		MaterialStyles.font(MaterialStyles.OVERPASS, 800),
		Tokens.TEXT_TINY,
		Tokens.CARD_INK
	)
	var card: Surface = _tile(Tokens.CARD_HIGH, Tokens.CARD_LOW)
	var lit: Surface = _tile(Tokens.CARD_HIGH.lightened(0.35), Tokens.CARD_LOW.lightened(0.3))
	var chosen: Surface = _tile(Tokens.GO_HIGH, Tokens.GO)
	chosen.box.set_border_width_all(3)
	chosen.box.border_color = Color.WHITE
	_states(theme, "CardButton", [card, lit, chosen, card])
	theme.set_type_variation("TagButton", "CardButton")
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		theme.set_stylebox(state, "TagButton", StyleBoxEmpty.new())


static func _line_button(theme: Theme, type: String, margins: Vector2) -> void:
	var face: StyleBoxFlat = MaterialStyles.box(Color(1.0, 1.0, 1.0, 0.35), Tokens.RADIUS_TAG)
	face.set_border_width_all(2)
	face.border_color = Color("a8976f")
	MaterialStyles.margins(face, margins)
	var lit: StyleBoxFlat = face.duplicate()
	lit.bg_color = Tokens.CHOSEN_ROW
	var chosen: StyleBoxFlat = face.duplicate()
	chosen.bg_color = Tokens.GO
	chosen.border_color = Tokens.GO_EDGE
	var idle: StyleBoxFlat = face.duplicate()
	idle.bg_color = Color.TRANSPARENT
	idle.border_color = Tokens.PAPER_LINE
	_states(theme, type, [face, lit, chosen, idle])
	theme.set_color("font_disabled_color", type, Tokens.INK_SOFT)


static func _button(theme: Theme, type: String, font: Font, size: int, ink: Color) -> void:
	theme.set_type_variation(type, "Button")
	theme.set_font("font", type, font)
	theme.set_font_size("font_size", type, size)
	for state: String in ["", "hover_", "focus_", "pressed_", "hover_pressed_", "disabled_"]:
		theme.set_color("font_%scolor" % state, type, ink)
		theme.set_color(
			"icon_%s" % ("normal_color" if state.is_empty() else state + "color"), type, Color.WHITE
		)
	theme.set_constant("h_separation", type, 10)
	theme.set_stylebox("focus", type, FocusRing.create(Tokens.RADIUS_TAG))


## In this order: normal, under the pointer, pressed, not to be had.
static func _states(theme: Theme, type: String, faces: Array[StyleBox]) -> void:
	theme.set_stylebox("normal", type, faces[0])
	theme.set_stylebox("hover", type, faces[1])
	theme.set_stylebox("pressed", type, faces[2])
	theme.set_stylebox("hover_pressed", type, faces[2])
	theme.set_stylebox("disabled", type, faces[3])


static func _tile(top: Color, bottom: Color) -> Surface:
	var card: StyleBoxFlat = MaterialStyles.box(top, Tokens.RADIUS_TAG)
	return Surface.create(card, top, bottom, Vector2(7.0, 5.0))
