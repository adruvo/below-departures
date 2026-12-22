class_name CodeDialog
extends NightScreen
## Takes a code from the clipboard and says at once what it is, or why it is none.

## A code that can be used, with what it holds.
signal accepted(code: String, content: Dictionary)

const WIDTH: float = 720.0
## Longer texts are no codes. The field shows the beginning only.
const SHOWN: int = 60

## "blueprint" or "airport": what is wanted here.
var _wanted: String
var _code: String = ""
var _content: Dictionary = {}
var _field: Label
var _says: Label
var _use: Button


static func create(wanted: String) -> CodeDialog:
	var dialog: CodeDialog = CodeDialog.new()
	dialog.name = "CodeDialog"
	dialog._wanted = wanted
	return dialog


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		Audio.play_ui(&"ui_back")
		finish()
	elif event.is_action_pressed(&"ui_paste"):
		get_viewport().set_input_as_handled()
		paste()


func _build() -> void:
	_title("CODE_TITLE_" + _wanted.to_upper(), "CODE_SMALL")
	Ui.paragraph(_page, "CODE_TEXT", &"DimLabel", WIDTH)
	var box: PanelContainer = Ui.panel(_page, &"BoardPanel")
	_field = Ui.label(box, " ", &"MonoLabel", false)
	_field.clip_text = true
	_says = Ui.paragraph(_page, " ", &"BodyLabel", WIDTH)
	_says.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var foot: HBoxContainer = Ui.row(_page, 20)
	foot.alignment = BoxContainer.ALIGNMENT_END
	Ui.button(foot, "COMMON_BACK", &"SmallButton", finish)
	var from_board: Button = Ui.button(foot, "CODE_PASTE", &"SmallButton", paste)
	_use = Ui.button(foot, "CODE_USE_" + _wanted.to_upper(), &"PrimaryButton", _accept)
	_use.disabled = true
	UiOverlay.focus(from_board)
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
		_says.text = (
			tr("CODE_HOLDS_" + _wanted.to_upper())
			. format(
				{
					"airport": tr("AIRPORT_" + str(_content["airport"]).to_upper()),
					"parts": Fields.list(_content, "parts").size(),
				}
			)
		)
		_says.remove_theme_color_override("font_color")
		UiOverlay.focus(_use)
		return
	_says.text = tr("CODE_PROBLEM_" + problem.to_upper())
	_says.add_theme_color_override("font_color", Palette.negative())
	Audio.play_ui(&"ui_error")


func _accept() -> void:
	accepted.emit(_code, _content)
	finish()
