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
const LINES_A_FRAME: int = 24


static func create() -> CreditsPage:
	var page: CreditsPage = CreditsPage.new()
	page.name = "CreditsPage"
	page.width = WIDTH
	return page


func _process(delta: float) -> void:
	var way: float = Input.get_axis(&"ui_up", &"ui_down")
	_scroll.scroll_vertical += int(way * SCROLL_SPEED * delta)


func _build() -> void:
	_title("GAME_TITLE", "CREDITS_SMALL")
	_part("CREDITS_MADE", tr("CREDITS_MADE_TEXT"))
	_part("CREDITS_RECORDINGS", ContentFiles.text(RECORDINGS))
	_push()
	_way_on("CREDITS_BACK")


## Nobody reads that fast: the licences come behind the first lines, some of them each frame.
func _on_shown() -> void:
	for file: String in FONT_LICENCES:
		await _add("CREDITS_FONT", FileAccess.get_file_as_string(file))
	await _add("CREDITS_ENGINE", Engine.get_license_text())
	await _add("CREDITS_LIBRARIES", ContentFiles.text(LIBRARIES))
	await _add("CREDITS_IN_ENGINE", _engine_parts())
	var licences: Dictionary = Engine.get_license_info()
	for name: String in licences:
		await _add(name, str(licences[name]))


## A long text in pieces.
func _add(title: String, text: String) -> void:
	var lines: PackedStringArray = text.strip_edges().split("\n")
	Ui.label(body, title, &"PaperLead")
	for start: int in range(0, lines.size(), LINES_A_FRAME):
		_paragraph("\n".join(lines.slice(start, start + LINES_A_FRAME)))
		await get_tree().process_frame


func _part(title: String, text: String) -> void:
	Ui.label(body, title, &"PaperLead")
	_paragraph(text.strip_edges())


func _paragraph(text: String) -> void:
	Ui.paragraph(body, text, &"PaperSmall", 200.0).auto_translate_mode = (
		Node.AUTO_TRANSLATE_MODE_DISABLED
	)


## Who wrote the libraries inside the engine, and under which licence.
static func _engine_parts() -> String:
	var lines: PackedStringArray = PackedStringArray()
	for component: Dictionary in Engine.get_copyright_info():
		for part: Dictionary in component["parts"]:
			var owners: Array = part["copyright"]
			lines.append("%s: %s (%s)" % [component["name"], ", ".join(owners), part["license"]])
	return "\n".join(lines)
