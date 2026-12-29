class_name TipNote
extends PanelContainer
## The one thing for tomorrow, with the part that helps.

## The player wants that part in the hand when the night begins.
signal part_wanted(kind: String)

const WIDTH: float = 520.0
const TILT: float = -0.6
const PICTURE: float = 72.0
## How far from the edge it lies beside the clipboard, and how high over the bottom.
const EDGE: float = 130.0
const LOW: float = 230.0

var _take: Button


## `cost` of the part, less than nothing when no part helps.
static func create(report: DayReport, cost: int, is_loose: bool) -> TipNote:
	var note: TipNote = TipNote.new()
	note.theme_type_variation = &"PaperPanel" if is_loose else &"PaperInset"
	if is_loose:
		note.custom_minimum_size.x = WIDTH
		note.rotation_degrees = TILT
	var words: VBoxContainer = Ui.column(note, 8)
	Ui.label(words, "REPORT_TIP", &"PaperNote")
	Ui.paragraph(words, report.tip, &"PaperLead", 200.0).auto_translate_mode = (
		Node.AUTO_TRANSLATE_MODE_DISABLED
	)
	if not report.tip_part.is_empty() and cost >= 0:
		note._add_part(words, report.tip_part, cost)
	return note


## `free` is where the clipboard ends.
func lie_beside(free: float, room: Vector2) -> void:
	reset_size()
	var left: float = maxf(free + 40.0, room.x - EDGE - size.x)
	position = Vector2(minf(left, room.x - size.x - 20.0), room.y - LOW - size.y)


func take_button() -> Button:
	return _take


func _add_part(parent: Control, kind: String, cost: int) -> void:
	var row: HBoxContainer = Ui.row(parent, Tokens.GAP)
	Ui.picture(row, PartCatalog.thumbnail(kind), PICTURE)
	var name_label: Label = Ui.label(row, PartCatalog.title(kind), &"PaperStrong")
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var price: Label = Ui.label(row, Amounts.money(cost), &"PaperNumber", false)
	price.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	price.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_take = Ui.button(row, "REPORT_TAKE", &"PlainButton", part_wanted.emit.bind(kind))
	_take.size_flags_vertical = Control.SIZE_SHRINK_CENTER
