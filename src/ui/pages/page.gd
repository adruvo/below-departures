class_name Page
extends Control
## Something that lies over the hall and wants to be read: a shade, one thing on it, one way on.
## It is built in steps before anybody sees it, as many as there is time for in a frame.

signal done

## Rows appear one after the other, but a press shows them all at once.
const ROW_SECONDS: float = 0.06
const FIRST_ROW: float = 0.25
## Microseconds after which the next step waits for the next frame.
const STEP_BUDGET: int = 6000

## How dark the hall gets behind it.
var shade: float = 0.4
## Whether the tools below step back meanwhile. A question lets them stand.
var hides_tools: bool = true
## The control that has the focus when the page appears.
var first: Control

## Built, and in the hands of the player.
var is_shown: bool = false

var _reveal: Tween
var _hidden: Array[CanvasItem] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if shade > 0.0:
		var dark: ColorRect = ColorRect.new()
		dark.color = Color(Tokens.HINGE, shade)
		dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(dark)
		move_child(dark, 0)
	modulate.a = 0.0
	resized.connect(_fit)
	var end: int = Time.get_ticks_usec() + STEP_BUDGET
	for step: Callable in _steps():
		if Time.get_ticks_usec() > end:
			await get_tree().process_frame
			end = Time.get_ticks_usec() + STEP_BUDGET
		step.call()
	await get_tree().process_frame
	# Broken lines need a frame more to know how high they are.
	_fit()
	await get_tree().process_frame
	_fit()
	if is_queued_for_deletion():
		return
	Juice.fade_in(self, Tokens.CALM_TIME if Juice.reduced_motion else Tokens.PAPER_TIME)
	is_shown = true
	if first != null:
		UiOverlay.focus(first)
	_on_shown()


func _input(event: InputEvent) -> void:
	if _reveal != null and event.is_pressed() and not event.is_echo():
		show_all()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		Audio.play(&"ui_back")
		_leave()


func finish() -> void:
	if is_queued_for_deletion():
		return
	UiOverlay.close(self)
	done.emit()


## Everything that is still on its way is there now.
func show_all() -> void:
	if _reveal != null:
		_reveal.kill()
		_reveal = null
	for item: CanvasItem in _hidden:
		if is_instance_valid(item):
			item.modulate.a = 1.0
	_hidden.clear()


func is_whole() -> bool:
	return _reveal == null


## What Escape means: the page can wait.
func _leave() -> void:
	finish()


## What fills the page, a long page in several steps.
func _steps() -> Array[Callable]:
	return [_build]


## Fills the page. Each one does this its own way.
func _build() -> void:
	pass


## Puts everything where it belongs in the room there is.
func _fit() -> void:
	pass


## Everybody sees it now.
func _on_shown() -> void:
	pass


## Lets things appear one after the other.
func _reveal_later(items: Array[CanvasItem]) -> void:
	if Juice.reduced_motion or items.is_empty():
		return
	_hidden = items
	_reveal = create_tween().set_parallel()
	for place: int in items.size():
		items[place].modulate.a = 0.0
		var wait: float = FIRST_ROW + place * ROW_SECONDS
		_reveal.tween_property(items[place], "modulate:a", 1.0, 0.12).set_delay(wait)
	_reveal.chain().tween_callback(show_all)
