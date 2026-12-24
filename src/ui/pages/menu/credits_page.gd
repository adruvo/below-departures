class_name CreditsPage
extends BoardPage
## Who made the game and what it stands on, with every licence that has to go along with it.

const WIDTH: float = 1240.0
const FONT_LICENCES: Array[String] = [
	"res://assets/fonts/OFL.txt", "res://assets/fonts/Bitter-OFL.txt"
]
const RECORDINGS: String = "recordings.txt"
const LIBRARIES: String = "libraries.txt"
## Pixels a second that the stick or the arrows move the page.
const SCROLL_SPEED: float = 900.0


static func create() -> CreditsPage:
	var page: CreditsPage = CreditsPage.new()
	page.name = "CreditsPage"
	page.width = WIDTH
	return page


func _process(delta: float) -> void:
	var way: float = Input.get_axis(&"ui_up", &"ui_down")
	_scroll.scroll_vertical += int(way * SCROLL_SPEED * delta)


func _steps() -> Array[Callable]:
	return [_build, _add_letters, _add_engine, _add_libraries]


func _build() -> void:
	_title("GAME_TITLE", "CREDITS_SMALL")
	_part("CREDITS_MADE", tr("CREDITS_MADE_TEXT"))
	_part("CREDITS_RECORDINGS", ContentFiles.text(RECORDINGS))
	_push()
	_way_on("CREDITS_BACK")


func _add_letters() -> void:
	var fonts: PackedStringArray = PackedStringArray()
	for file: String in FONT_LICENCES:
		fonts.append(FileAccess.get_file_as_string(file).strip_edges())
	_part("CREDITS_FONT", "\n\n\n".join(fonts))


func _add_engine() -> void:
	_part("CREDITS_ENGINE", Engine.get_license_text())
	_part("CREDITS_LIBRARIES", ContentFiles.text(LIBRARIES))


func _add_libraries() -> void:
	_part("CREDITS_IN_ENGINE", _engine_parts())


func _part(title: String, text: String) -> void:
	Ui.label(body, title, &"PaperLead")
	Ui.paragraph(body, text.strip_edges(), &"PaperSmall", 200.0).auto_translate_mode = (
		Node.AUTO_TRANSLATE_MODE_DISABLED
	)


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
