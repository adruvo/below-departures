class_name Clipboard
extends PanelContainer
## A wooden board with a sheet of paper under a steel clip. What the player plans or reads lies on
## it. The clip stands out above the board, so the board keeps CLIP free over itself.

const CLIP: float = 26.0
const CLIP_SIZE: Vector2 = Vector2(190.0, 52.0)
const HOLE: Vector2 = Vector2(36.0, 18.0)

## The sheet. What it says goes into `page`.
var sheet: PanelContainer
var page: VBoxContainer

var _steel: Surface


func _init(gap: int = Tokens.GAP) -> void:
	theme_type_variation = &"WoodPanel"
	sheet = Ui.panel(self, &"PaperPanel")
	page = Ui.column(sheet, gap)
	var steel: StyleBoxFlat = MaterialStyles.box(Tokens.STEEL_HIGH, 10)
	steel.corner_radius_bottom_left = 4
	steel.corner_radius_bottom_right = 4
	steel.shadow_color = Tokens.SHADOW
	steel.shadow_size = 7
	steel.shadow_offset = Vector2(0.0, 3.0)
	_steel = Surface.create(steel, Tokens.STEEL_HIGH, Tokens.STEEL_LOW)


func _draw() -> void:
	var at: Vector2 = Vector2(roundf((size.x - CLIP_SIZE.x) * 0.5), -CLIP)
	draw_style_box(_steel, Rect2(at, CLIP_SIZE))
	var hole: Vector2 = at + Vector2((CLIP_SIZE.x - HOLE.x) * 0.5, 9.0)
	draw_style_box(MaterialStyles.box(Color("4c515a"), 9), Rect2(hole, HOLE))
