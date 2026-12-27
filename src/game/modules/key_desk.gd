class_name KeyDesk
extends GameModule
## The keys and buttons that are not about building.

var _actions: Dictionary[StringName, Callable] = {}


func join(new_game: Game) -> void:
	super(new_game)
	var view: AirportView = game.view
	_actions = {
		&"pause": _on_escape,
		&"time_pause": game.day.pause_time,
		&"faster": game.day.faster,
		&"slower": view.pace.change.bind(-1),
		&"show_heat": view.overlay.toggle.bind(FlowOverlay.Mode.HEAT),
		&"show_late": view.overlay.toggle.bind(FlowOverlay.Mode.LATE),
		&"show_floor": game.change_floor,
		&"show_board": game.link.show_board,
		&"show_trouble": game.link.show_trouble,
		&"show_blueprints": game.ui().blueprints.toggle,
		&"show_works": game.pages.open_works,
		&"show_shelf": game.pages.open_shelf,
		&"show_shift": game.shift.open,
		&"show_advice": game.guide.show_place,
		&"build_menu": game.link.open_wheel,
	}


func _unhandled_input(event: InputEvent) -> void:
	if game.is_closing or game.builder.is_blocked():
		return
	for action: StringName in _actions:
		if event.is_action_pressed(action):
			_actions[action].call()
			get_viewport().set_input_as_handled()
			return


## Escape first puts things away, then opens the menu.
func _on_escape() -> void:
	if game.shift.is_pointing():
		game.shift.stop()
	elif game.tool.mode != BuildTool.Mode.SELECT:
		game.tool.cancel()
	else:
		game.pages.open_pause()
