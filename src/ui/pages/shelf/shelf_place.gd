class_name ShelfPlace
extends PanelContainer
## One place on the shelf: the thing with its label, a shadow where one is missing, or a photograph
## of what went back to its owner.

signal given_back

const WIDTH: float = 252.0
const PICTURE: float = 148.0
const SHADOW: Color = Color(0.0, 0.0, 0.0, 0.22)

var thing: KeepsakeNow

var _give: Button


static func create(new_thing: KeepsakeNow) -> ShelfPlace:
	var place: ShelfPlace = ShelfPlace.new()
	place.thing = new_thing
	place.theme_type_variation = &"PaperInset"
	place.custom_minimum_size.x = WIDTH
	place._build()
	return place


## Null while nobody asks for the thing.
func give_button() -> Button:
	return _give


func _build() -> void:
	var column: VBoxContainer = Ui.column(self, 4)
	var picture: TextureRect = Ui.picture(column, thing.picture, PICTURE)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	match thing.state:
		KeepsakeNow.State.UNHEARD, KeepsakeNow.State.HEARD:
			picture.self_modulate = SHADOW
		KeepsakeNow.State.RETURNED:
			picture.self_modulate.a = 0.55
	if not thing.title.is_empty():
		_say(column, thing.title, &"PaperStrong")
	if not thing.words.is_empty():
		_say(column, thing.words, &"PaperSmall")
	if thing.can_go:
		_give = Ui.button(column, "SHELF_GIVE_BACK", &"PlainSmall", given_back.emit)


func _say(parent: Control, text: String, look: StringName) -> void:
	var words: Label = Ui.paragraph(parent, text, look, WIDTH - 32.0)
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
