class_name NightScreen
extends Control
## Frame of the pages between two days: dimmed airport behind, one panel, one way on.

signal done

var _panel: PanelContainer
var _page: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(Palette.BACKGROUND_DEEP, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var holder: MarginContainer = MarginContainer.new()
	FitBox.page(self).add_child(holder)
	_panel = PanelContainer.new()
	holder.add_child(_panel)
	_page = Ui.column(_panel, 18)
	modulate.a = 0.0
	for step: Callable in _steps():
		step.call()
		await get_tree().process_frame
	Juice.fade_in(self, 0.18)
	_panel.pivot_offset = _panel.size * 0.5
	Juice.pop(_panel, 0.22, 0.95)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		Audio.play_ui(&"ui_back")
		_leave()


## What Escape means: the page can wait.
func _leave() -> void:
	finish()


## What fills the page, one step per frame, before anybody sees it. A long page has several.
func _steps() -> Array[Callable]:
	return [_build]


## Fills the page. Each screen does this its own way.
func _build() -> void:
	pass


func finish() -> void:
	if is_queued_for_deletion():
		return
	UiOverlay.close(self)
	done.emit()


func _title(text: String, small: String) -> void:
	Ui.label(_page, small, &"SectionLabel")
	Ui.label(_page, text, &"HeaderLabel")


func _way_on(text: String) -> Button:
	var row: HBoxContainer = Ui.row(_page)
	row.alignment = BoxContainer.ALIGNMENT_END
	var button: Button = Ui.button(row, text, &"PrimaryButton", finish)
	UiOverlay.focus(button)
	return button
