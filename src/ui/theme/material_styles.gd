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
	"PaperStory": [BITTER, 500, 24, Tokens.INK],
	"PaperStrong": [OVERPASS, 800, Tokens.TEXT, Tokens.INK],
	"PaperBody": [OVERPASS, 500, Tokens.TEXT, Tokens.INK],
	"PaperSmall": [OVERPASS, 600, Tokens.TEXT_SMALL, Tokens.INK],
	"PaperNote": [OVERPASS, 600, Tokens.TEXT_SMALL, Tokens.INK_SOFT],
	"PaperTiny": [OVERPASS, 700, Tokens.TEXT_TINY, Tokens.INK_SOFT],
	"PaperNumber": [MONO, 700, Tokens.TEXT, Tokens.INK],
	"PaperMoney": [MONO, 700, 32, Tokens.INK],
	"CaseHuge": [BITTER, 800, 46, Tokens.CREAM],
	"CaseTitle": [BITTER, 700, 30, Tokens.CREAM],
	"CaseStrong": [OVERPASS, 800, Tokens.TEXT, Tokens.CREAM],
	"CaseBody": [OVERPASS, 600, Tokens.TEXT, Tokens.CREAM],
	"CaseSmall": [OVERPASS, 600, Tokens.TEXT_SMALL, Tokens.CREAM],
	"CaseNote": [OVERPASS, 600, Tokens.TEXT_SMALL, Tokens.CREAM_DIM],
	"CaseTiny": [OVERPASS, 700, Tokens.TEXT_TINY, Tokens.CREAM_DIM],
	"CaseNumber": [MONO, 700, Tokens.TEXT, Tokens.CREAM],
	"CaseMoney": [MONO, 700, Tokens.TEXT, Tokens.GO],
	"SignText": [OVERPASS, 750, 40, Tokens.CREAM],
	"SignNumber": [MONO, 600, 40, Tokens.CREAM],
	"MenuTitle": [OVERPASS, 800, 104, Tokens.CREAM],
	"MenuStory": [BITTER, 500, 30, Tokens.CREAM],
	"MenuNote": [OVERPASS, 600, Tokens.TEXT, Tokens.CREAM],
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
		theme.set_font("font", name, font(str(look[0]), int(str(look[1]))))
		theme.set_font_size("font_size", name, int(str(look[2])))
		var color: Color = look[3]
		theme.set_color("font_color", name, color)
	_panels(theme)
	ButtonStyles.add_to(theme)
	_fonts = {}


## One font for each file and weight, so that the theme holds none twice.
static func font(file: String, weight: int) -> Font:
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
	panel(theme, "PaperPanel", _paper(Vector2(26.0, 22.0)))
	panel(theme, "PaperSlip", _paper(Vector2(16.0, 10.0)))
	var note: Surface = _paper(Vector2(18.0, 11.0))
	note.box.border_width_left = 9
	note.box.border_color = Tokens.ALARM
	note.content_margin_left = 24.0
	panel(theme, "TroubleNote", note)
	panel(theme, "LooseSheet", _paper(Vector2.ZERO))
	var catch_slip: StyleBoxFlat = box(Color("f8ddd4"), 6)
	margins(catch_slip, Vector2(14.0, 10.0))
	panel(theme, "CatchSlip", catch_slip)
	var tag: Surface = _paper(Vector2(30.0, 26.0))
	tag.box.set_corner_radius_all(10)
	tag.box.corner_radius_top_left = 44
	tag.box.corner_radius_bottom_left = 44
	tag.box.shadow_size = 20
	tag.content_margin_left = 78.0
	panel(theme, "TagPanel", tag)
	var inset: StyleBoxFlat = box(Tokens.PAPER_LOW, 6)
	margins(inset, Vector2(16.0, 10.0))
	panel(theme, "PaperInset", inset)
	var row: StyleBoxFlat = box(Color.TRANSPARENT, 0)
	row.border_width_bottom = 2
	row.border_color = Tokens.PAPER_LINE
	margins(row, Vector2(10.0, 4.0))
	panel(theme, "PaperRow", row)
	panel(theme, "CasePanel", _case(Tokens.RADIUS_CASE, Vector2(16.0, 10.0)))
	panel(theme, "MenuCase", _case(Tokens.RADIUS_CASE, Vector2(18.0, 14.0)))
	panel(theme, "CaseBar", _case(Tokens.RADIUS_CASE, Vector2(8.0, 8.0)))
	var solid: StyleBoxFlat = box(Tokens.CASE, 9)
	shade(solid, 8)
	margins(solid, Vector2(14.0, 7.0))
	panel(theme, "CaseTip", solid)
	var pin: StyleBoxFlat = box(Tokens.ALARM, 8)
	margins(pin, Vector2(12.0, 4.0))
	panel(theme, "PinPanel", pin)
	var wood: StyleBoxFlat = box(Tokens.BOARD_WOOD, Tokens.RADIUS_WOOD)
	shade(wood, 16)
	var board: Surface = Surface.create(
		wood, Tokens.BOARD_WOOD.lightened(0.07), Tokens.BOARD_WOOD.darkened(0.08)
	)
	board.content_margin_top = 26.0
	for side: Side in [SIDE_LEFT, SIDE_RIGHT, SIDE_BOTTOM]:
		board.set_content_margin(side, 18.0)
	panel(theme, "WoodPanel", board)
	var paper_key: StyleBoxFlat = _keycap(Tokens.PAPER_KEY, Tokens.PAPER_LINE)
	panel(theme, "KeyOnPaperPanel", paper_key)
	panel(theme, "KeyOnCasePanel", _keycap(Tokens.CASE_EDGE, Tokens.HINGE))
	var steel: StyleBoxFlat = box(Tokens.STEEL_HIGH, 0)
	steel.corner_radius_bottom_left = 4
	steel.corner_radius_bottom_right = 4
	steel.shadow_color = Tokens.SHADOW
	steel.shadow_size = 4
	var rail: Surface = Surface.create(steel, Tokens.STEEL_HIGH, Tokens.STEEL_LOW)
	panel(theme, "RailPanel", rail)


static func panel(theme: Theme, type: String, face: StyleBox) -> void:
	theme.set_type_variation(type, "PanelContainer")
	theme.set_stylebox("panel", type, face)


static func _paper(margins: Vector2) -> Surface:
	var sheet: StyleBoxFlat = box(Tokens.PAPER, Tokens.RADIUS_PAPER)
	shade(sheet, 12)
	return Surface.create(sheet, Tokens.PAPER_HIGH, Tokens.PAPER.darkened(0.015), margins)


static func _case(radius: int, margins: Vector2) -> StyleBoxFlat:
	var case: StyleBoxFlat = box(Color(Tokens.CASE, Tokens.CASE_COVER), radius)
	shade(case, 12)
	margins(case, margins)
	return case


static func _keycap(fill: Color, edge: Color) -> StyleBoxFlat:
	var cap: StyleBoxFlat = box(fill, 6)
	cap.border_color = edge
	cap.set_border_width_all(1)
	cap.border_width_bottom = 3
	margins(cap, Vector2(8.0, 2.0))
	return cap


static func shade(face: StyleBoxFlat, size: int) -> void:
	face.shadow_color = Tokens.SHADOW
	face.shadow_size = size
	face.shadow_offset = Vector2(0.0, 5.0)


static func margins(face: StyleBox, margins: Vector2) -> void:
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
