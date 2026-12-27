class_name ShiftCard
extends PanelContainer
## Somebody on shift: the face, what they do once a day, and one button. At night it says whether
## they come tomorrow, by day it calls them.

signal pressed

const WIDTH: float = 262.0
const PICTURE: float = 148.0
const TIRED: float = 0.5

var who: ColleagueNow
var button: Button


static func create(new_who: ColleagueNow, is_day: bool) -> ShiftCard:
	var card: ShiftCard = ShiftCard.new()
	card.who = new_who
	card.theme_type_variation = &"PaperInset"
	card.custom_minimum_size.x = WIDTH
	card._build(is_day)
	return card


func _build(is_day: bool) -> void:
	var column: VBoxContainer = Ui.column(self, 6)
	var picture: TextureRect = Ui.picture(column, who.face, PICTURE)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var is_free: bool = who.is_waiting if is_day else who.is_on
	picture.self_modulate.a = 1.0 if is_free else TIRED
	_say(column, who.title, &"PaperStrong")
	_say(column, who.job, &"PaperBody")
	_say(column, who.says, &"PaperSmall").size_flags_vertical = Control.SIZE_EXPAND_FILL
	var text: String = "SHIFT_COMES" if who.is_on else "SHIFT_TAKE"
	if is_day:
		text = "SHIFT_CALL" if who.is_waiting else "SHIFT_WAS_CALLED"
	button = Ui.button(column, text, &"PlainButton", pressed.emit)
	button.disabled = is_day and not who.is_waiting
	button.toggle_mode = not is_day
	button.set_pressed_no_signal(not is_day and who.is_on)


func _say(parent: Control, text: String, look: StringName) -> Label:
	var words: Label = Ui.paragraph(parent, text, look, WIDTH - 32.0)
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return words
