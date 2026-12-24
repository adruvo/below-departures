class_name CodePage
extends BoardPage
## Takes a code from the clipboard and says at once what it is, or why it is none.

## A code that can be used, with what it holds.
signal accepted(code: String, content: Dictionary)

const WIDTH: float = 820.0
## Longer texts are no codes. The field shows the beginning only.
const SHOWN: int = 60

## "blueprint" or "airport": what is wanted here.
var _wanted: String
var _code: String = ""
var _content: Dictionary = {}
var _field: Label
var _says: Label
var _use: Button


static func create(wanted: String) -> CodePage:
	var page: CodePage = CodePage.new()
	page.name = "CodePage"
	page.width = WIDTH
	page._wanted = wanted
	return page


func use_button() -> Button:
	return _use


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_paste"):
		get_viewport().set_input_as_handled()
		paste()
	else:
		super(event)


func _build() -> void:
	_title("CODE_TITLE_" + _wanted.to_upper(), "CODE_SMALL")
	Ui.paragraph(body, "CODE_TEXT", &"PaperBody", 200.0)
	_field = Ui.label(Ui.panel(body, &"PaperInset"), " ", &"PaperNumber", false)
	_field.clip_text = true
	_says = Ui.paragraph(body, " ", &"PaperStrong", 200.0)
	_says.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	Ui.button(foot, "COMMON_BACK", &"PlainButton", finish)
	_push()
	first = Ui.button(foot, "CODE_PASTE", &"PlainButton", paste)
	_use = Ui.button(foot, "CODE_USE_" + _wanted.to_upper(), &"GoButton", _accept)
	_use.disabled = true
	if DisplayServer.clipboard_has() and DisplayServer.clipboard_get().contains(ShareCode.MARK):
		paste()


func paste() -> void:
	read(DisplayServer.clipboard_get())


## Shows what a text is worth.
func read(text: String) -> void:
	_code = text.left(ShareCode.LONGEST).strip_edges()
	_field.text = _code.left(SHOWN).replace("\n", " ") if not _code.is_empty() else " "
	_content = ShareCode.read(_code, _wanted)
	var problem: String = _content.get("problem", "")
	_use.disabled = not problem.is_empty()
	if problem.is_empty():
		var words: Dictionary = {
			"airport": tr("AIRPORT_" + str(_content["airport"]).to_upper()),
			"parts": Fields.list(_content, "parts").size(),
		}
		_says.text = tr("CODE_HOLDS_" + _wanted.to_upper()).format(words)
		_says.remove_theme_color_override("font_color")
		first = _use
		UiOverlay.focus(_use)
		return
	_says.text = tr("CODE_PROBLEM_" + problem.to_upper())
	_says.add_theme_color_override("font_color", Tokens.bad())
	Audio.play(&"ui_error")


func _accept() -> void:
	accepted.emit(_code, _content)
	finish()
