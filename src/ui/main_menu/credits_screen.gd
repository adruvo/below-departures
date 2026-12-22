class_name CreditsScreen
extends NightScreen
## Who made the game and what it stands on, with every licence that has to go along with it.

const WIDTH: float = 1180.0
const HEIGHT: float = 700.0
const FONT_LICENCE: String = "res://assets/fonts/OFL.txt"
const LIBRARIES: String = "libraries.txt"
## Pixels a second that the stick or the arrows move the page.
const SCROLL_SPEED: float = 900.0

var _scroll: ScrollContainer


func _process(delta: float) -> void:
	var way: float = Input.get_axis(&"ui_up", &"ui_down")
	_scroll.scroll_vertical += int(way * SCROLL_SPEED * delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		Audio.play_ui(&"ui_back")
		finish()


func _build() -> void:
	name = "CreditsScreen"
	_title("GAME_TITLE", "CREDITS_SMALL")
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(WIDTH, HEIGHT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.add_child(_scroll)
	var text: VBoxContainer = Ui.column(_scroll, 14)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_part(text, "CREDITS_MADE", tr("CREDITS_MADE_TEXT"))
	_part(text, "CREDITS_FONT", FileAccess.get_file_as_string(FONT_LICENCE))
	_part(text, "CREDITS_ENGINE", Engine.get_license_text())
	_part(text, "CREDITS_LIBRARIES", ContentFiles.text(LIBRARIES))
	_part(text, "CREDITS_IN_ENGINE", _engine_parts())
	_way_on("CREDITS_BACK")


func _part(parent: Control, title: String, text: String) -> void:
	Ui.label(parent, title, &"SectionLabel")
	var body: Label = Ui.paragraph(parent, text.strip_edges(), &"BodyLabel", WIDTH - 40.0)
	body.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


## Who wrote the libraries inside the engine, and under which licence.
static func _engine_parts() -> String:
	var lines: PackedStringArray = PackedStringArray()
	for component: Dictionary in Engine.get_copyright_info():
		for part: Dictionary in component["parts"]:
			var owners: Array = part["copyright"]
			lines.append("%s: %s (%s)" % [component["name"], ", ".join(owners), part["license"]])
	lines.append("")
	var licences: Dictionary = Engine.get_license_info()
	for name: String in licences:
		lines.append("%s\n\n%s\n" % [name, licences[name]])
	return "\n".join(lines)
