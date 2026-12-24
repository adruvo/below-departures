class_name MaterialStyles
extends RefCounted
## Adds the styles of the materials to the theme: paper, tool case, tags, buttons, letters.
## The names say on what a text stands: Paper... is ink on paper, Case... is cream on the dark case.

const OVERPASS: String = ThemeBuilder.FONT_PATH
const MONO: String = ThemeBuilder.MONO_PATH
const BITTER: String = "res://assets/fonts/Bitter-Variable.ttf"

## Name: [font, weight, size, colour].
const LABELS: Dictionary[String, Array] = {
	"PaperHuge": [BITTER, 800, 46, Tokens.INK],
	"PaperTitle": [BITTER, 750, 42, Tokens.INK],
	"PaperHeading": [BITTER, 700, 30, Tokens.INK],
	"PaperLead": [BITTER, 600, 26, Tokens.INK],
	"PaperStrong": [OVERPASS, 800, Tokens.TEXT, Tokens.INK],
	"PaperBody": [OVERPASS, 500, Tokens.TEXT, Tokens.INK],
	"PaperSmall": [OVERPASS, 600, Tokens.TEXT_SMALL, Tokens.INK],
	"PaperNote": [OVERPASS, 600, Tokens.TEXT_SMALL, Tokens.INK_SOFT],
	"PaperTiny": [OVERPASS, 700, Tokens.TEXT_TINY, Tokens.INK_SOFT],
	"PaperNumber": [MONO, 700, Tokens.TEXT, Tokens.INK],
	"PaperMoney": [MONO, 700, 32, Tokens.INK],
	"CaseTitle": [BITTER, 700, 30, Tokens.CREAM],
	"CaseStrong": [OVERPASS, 800, Tokens.TEXT, Tokens.CREAM],
	"CaseBody": [OVERPASS, 600, Tokens.TEXT, Tokens.CREAM],
	"CaseSmall": [OVERPASS, 600, Tokens.TEXT_SMALL, Tokens.CREAM],
	"CaseNote": [OVERPASS, 600, Tokens.TEXT_SMALL, Tokens.CREAM_DIM],
	"CaseTiny": [OVERPASS, 700, Tokens.TEXT_TINY, Tokens.CREAM_DIM],
	"CaseNumber": [MONO, 700, Tokens.TEXT, Tokens.CREAM],
	"CaseMoney": [MONO, 700, Tokens.TEXT, Tokens.GO],
	"FlapText": [MONO, 700, 40, Tokens.CREAM],
	"TagCode": [OVERPASS, 800, 25, Tokens.INK],
	"TagFoot": [OVERPASS, 700, Tokens.TEXT_SMALL, Tokens.INK],
	"CardNumber": [OVERPASS, 800, Tokens.TEXT_TINY, Tokens.CARD_INK],
	"CardPrice": [MONO, 700, Tokens.TEXT_SMALL, Tokens.INK],
	"PinText": [OVERPASS, 800, Tokens.TEXT, Color.WHITE],
	"StampText": [OVERPASS, 900, 40, Tokens.STAMP_BLUE],
	"KeyOnPaper": [OVERPASS, 700, Tokens.TEXT_TINY, Tokens.INK],
	"KeyOnCase": [OVERPASS, 700, Tokens.TEXT_TINY, Tokens.CREAM],
}

static var _fonts: Dictionary[String, Font] = {}


static func add_to(theme: Theme) -> void:
	_fonts = {}
	for name: String in LABELS:
		var look: Array = LABELS[name]
		theme.set_type_variation(name, "Label")
		theme.set_font("font", name, _font(str(look[0]), int(str(look[1]))))
		theme.set_font_size("font_size", name, int(str(look[2])))
		var color: Color = look[3]
		theme.set_color("font_color", name, color)
	_panels(theme)
	_buttons(theme)
	_tiles(theme)
	_fonts = {}


## One font for each file and weight, so that the theme holds none twice.
static func _font(file: String, weight: int) -> Font:
	var key: String = "%s %d" % [file, weight]
	if not _fonts.has(key):
		var font: FontVariation = FontVariation.new()
		var base: Font = load(file)
		font.base_font = base
		var tag: int = TextServerManager.get_primary_interface().name_to_tag("wght")
		font.variation_opentype = {tag: weight}
		_fonts[key] = font
	return _fonts[key]


static func _panels(theme: Theme) -> void:
	_panel(theme, "PaperPanel", _paper(Vector2(26.0, 22.0)))
	_panel(theme, "PaperSlip", _paper(Vector2(16.0, 10.0)))
	var note: Surface = _paper(Vector2(18.0, 11.0))
	note.box.border_width_left = 9
	note.box.border_color = Tokens.ALARM
	note.content_margin_left = 24.0
	_panel(theme, "TroubleNote", note)
	var inset: StyleBoxFlat = box(Tokens.PAPER_LOW, 6)
	_margins(inset, Vector2(16.0, 10.0))
	_panel(theme, "PaperInset", inset)
	var row: StyleBoxFlat = box(Color.TRANSPARENT, 0)
	row.border_width_bottom = 2
	row.border_color = Tokens.PAPER_LINE
	_margins(row, Vector2(10.0, 4.0))
	_panel(theme, "PaperRow", row)
	_panel(theme, "CasePanel", _case(Tokens.RADIUS_CASE, Vector2(16.0, 10.0)))
	_panel(theme, "CaseBar", _case(Tokens.RADIUS_CASE, Vector2(8.0, 8.0)))
	var solid: StyleBoxFlat = box(Tokens.CASE, 9)
	_shade(solid, 8)
	_margins(solid, Vector2(14.0, 7.0))
	_panel(theme, "CaseTip", solid)
	var pin: StyleBoxFlat = box(Tokens.ALARM, 8)
	_margins(pin, Vector2(12.0, 4.0))
	_panel(theme, "PinPanel", pin)
	var wood: StyleBoxFlat = box(Tokens.BOARD_WOOD, Tokens.RADIUS_WOOD)
	_shade(wood, 16)
	var board: Surface = Surface.create(
		wood, Tokens.BOARD_WOOD.lightened(0.07), Tokens.BOARD_WOOD.darkened(0.08)
	)
	board.content_margin_top = 26.0
	for side: Side in [SIDE_LEFT, SIDE_RIGHT, SIDE_BOTTOM]:
		board.set_content_margin(side, 18.0)
	_panel(theme, "WoodPanel", board)
	var paper_key: StyleBoxFlat = _keycap(Tokens.PAPER_KEY, Tokens.PAPER_LINE)
	_panel(theme, "KeyOnPaperPanel", paper_key)
	_panel(theme, "KeyOnCasePanel", _keycap(Tokens.CASE_EDGE, Tokens.HINGE))
	var steel: StyleBoxFlat = box(Tokens.STEEL_HIGH, 0)
	steel.corner_radius_bottom_left = 4
	steel.corner_radius_bottom_right = 4
	steel.shadow_color = Tokens.SHADOW
	steel.shadow_size = 4
	var rail: Surface = Surface.create(steel, Tokens.STEEL_HIGH, Tokens.STEEL_LOW)
	_panel(theme, "RailPanel", rail)


static func _buttons(theme: Theme) -> void:
	# The yellow one: at most one of them on a page.
	var strong: Font = _font(OVERPASS, 800)
	_button(theme, "GoButton", strong, Tokens.TEXT_BIG, Tokens.GO_INK)
	var go: Dictionary[String, Color] = {
		"normal": Tokens.GO, "hover": Tokens.GO_HIGH, "pressed": Tokens.GO
	}
	for state: String in go:
		var is_down: bool = state == "pressed"
		var face: StyleBoxFlat = box(go[state], Tokens.RADIUS_TAG)
		face.border_color = Tokens.GO_EDGE
		face.border_width_bottom = 0 if is_down else 4
		face.shadow_color = Tokens.SHADOW
		face.shadow_size = 3 if is_down else 6
		face.shadow_offset = Vector2(0.0, 2.0)
		_margins(face, Vector2(24.0, 11.0))
		face.content_margin_top = 13.0 if is_down else 11.0
		face.content_margin_bottom = 11.0 if is_down else 13.0
		theme.set_stylebox(state, "GoButton", face)
	var idle: StyleBoxFlat = box(Tokens.PAPER_LOW, Tokens.RADIUS_TAG)
	_margins(idle, Vector2(24.0, 12.0))
	theme.set_stylebox("disabled", "GoButton", idle)
	theme.set_color("font_disabled_color", "GoButton", Tokens.INK_SOFT)
	# On paper: a line around it.
	_button(theme, "PlainButton", _font(OVERPASS, 700), Tokens.TEXT, Tokens.INK)
	_line_button(theme, "PlainButton", Vector2(18.0, 9.0))
	_button(theme, "PlainSmall", _font(OVERPASS, 700), Tokens.TEXT_SMALL, Tokens.INK)
	_line_button(theme, "PlainSmall", Vector2(12.0, 6.0))
	# A line of a list on paper.
	_button(theme, "RowButton", _font(OVERPASS, 600), Tokens.TEXT, Tokens.INK)
	var still: StyleBoxFlat = box(Color(Tokens.PAPER, 0.0), 4)
	still.border_width_bottom = 2
	still.border_color = Tokens.PAPER_LINE
	_margins(still, Vector2(10.0, 6.0))
	var lit: StyleBoxFlat = still.duplicate()
	lit.bg_color = Tokens.CHOSEN_ROW
	_states(theme, "RowButton", [still, lit, lit, still])
	# In the case: speeds, the menu.
	_button(theme, "CaseButton", _font(OVERPASS, 700), Tokens.TEXT, Tokens.CREAM)
	theme.set_color("font_pressed_color", "CaseButton", Tokens.GO_INK)
	theme.set_color("font_hover_pressed_color", "CaseButton", Tokens.GO_INK)
	theme.set_color("font_disabled_color", "CaseButton", Tokens.CREAM_DIM)
	var flat: StyleBoxFlat = box(Color(Tokens.CASE_RAISED, 0.0), 8)
	var raised: StyleBoxFlat = box(Tokens.CASE_EDGE, 8)
	var chosen: StyleBoxFlat = box(Tokens.GO, 8)
	for face: StyleBoxFlat in [flat, raised, chosen]:
		_margins(face, Vector2(7.0, 5.0))
	_states(theme, "CaseButton", [flat, raised, chosen, flat])
	theme.set_type_variation("RoundButton", "CaseButton")
	var chip: StyleBoxFlat = box(Color(Tokens.CASE, 0.88), 23)
	var chip_lit: StyleBoxFlat = box(Tokens.CASE_EDGE, 23)
	var chip_on: StyleBoxFlat = box(Tokens.GO, 23)
	for face: StyleBoxFlat in [chip, chip_lit, chip_on]:
		_margins(face, Vector2(10.0, 10.0))
		face.shadow_color = Tokens.SHADOW
		face.shadow_size = 5
	_states(theme, "RoundButton", [chip, chip_lit, chip_on, chip])
	theme.set_stylebox("focus", "RoundButton", FocusRing.create(23))
	# Index tabs of a clipboard.
	_button(theme, "TabButton", _font(OVERPASS, 700), Tokens.TEXT, Tokens.INK_SOFT)
	theme.set_color("font_pressed_color", "TabButton", Tokens.INK)
	theme.set_color("font_hover_pressed_color", "TabButton", Tokens.INK)
	var back: StyleBoxFlat = box(Tokens.PAPER_LOW, 9)
	back.corner_radius_bottom_left = 0
	back.corner_radius_bottom_right = 0
	_margins(back, Vector2(16.0, 9.0))
	var warm: StyleBoxFlat = back.duplicate()
	warm.bg_color = Tokens.PAPER_LOW.lerp(Tokens.PAPER, 0.5)
	var front: StyleBoxFlat = back.duplicate()
	front.bg_color = Tokens.PAPER
	_states(theme, "TabButton", [back, warm, front, back])


## The pictures of the parts stand on pale card: belts are dark and vanish on dark tiles.
static func _tiles(theme: Theme) -> void:
	_button(theme, "CardButton", _font(OVERPASS, 800), Tokens.TEXT_TINY, Tokens.CARD_INK)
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
	var face: StyleBoxFlat = box(Color(1.0, 1.0, 1.0, 0.35), Tokens.RADIUS_TAG)
	face.set_border_width_all(2)
	face.border_color = Color("a8976f")
	_margins(face, margins)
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


static func _panel(theme: Theme, type: String, face: StyleBox) -> void:
	theme.set_type_variation(type, "PanelContainer")
	theme.set_stylebox("panel", type, face)


static func _paper(margins: Vector2) -> Surface:
	var sheet: StyleBoxFlat = box(Tokens.PAPER, Tokens.RADIUS_PAPER)
	_shade(sheet, 12)
	return Surface.create(sheet, Tokens.PAPER_HIGH, Tokens.PAPER.darkened(0.015), margins)


static func _tile(top: Color, bottom: Color) -> Surface:
	var card: StyleBoxFlat = box(top, Tokens.RADIUS_TAG)
	return Surface.create(card, top, bottom, Vector2(7.0, 5.0))


static func _case(radius: int, margins: Vector2) -> StyleBoxFlat:
	var case: StyleBoxFlat = box(Color(Tokens.CASE, Tokens.CASE_COVER), radius)
	_shade(case, 12)
	_margins(case, margins)
	return case


static func _keycap(fill: Color, edge: Color) -> StyleBoxFlat:
	var cap: StyleBoxFlat = box(fill, 6)
	cap.border_color = edge
	cap.set_border_width_all(1)
	cap.border_width_bottom = 3
	_margins(cap, Vector2(8.0, 2.0))
	return cap


static func _shade(face: StyleBoxFlat, size: int) -> void:
	face.shadow_color = Tokens.SHADOW
	face.shadow_size = size
	face.shadow_offset = Vector2(0.0, 5.0)


static func _margins(face: StyleBox, margins: Vector2) -> void:
	face.content_margin_left = margins.x
	face.content_margin_right = margins.x
	face.content_margin_top = margins.y
	face.content_margin_bottom = margins.y


static func box(fill: Color, radius: int) -> StyleBoxFlat:
	var made: StyleBoxFlat = StyleBoxFlat.new()
	made.bg_color = fill
	made.set_corner_radius_all(radius)
	made.anti_aliasing_size = 1.0
	return made
