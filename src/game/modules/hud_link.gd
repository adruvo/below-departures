class_name HudLink
extends UiLink
## The old interface. Goes with it.

var _hud: Hud


func advance(_delta: float) -> void:
	_hud.clock.show_time(_game.airport, _game.view.pace, _game.reader.clock.day)
	_hud.show_now()


func show_board() -> void:
	if InputHints.device == InputGlyphs.Device.GAMEPAD and not _hud.board.is_folded():
		if _hud.board.focus_first():
			return
	_hud.board.set_folded(not _hud.board.is_folded())
	if not _hud.board.is_folded():
		Audio.play(&"flap_board")


func open_wheel() -> void:
	_hud.radial.open(RadialItems.list(_game.airport))


func _make() -> AirportUi:
	_hud = Hud.new()
	_hud.set_up(_game.airport, _game.tool)
	return _hud


func _join_rest() -> void:
	var view: AirportView = _game.view
	_hud.clock.open_pressed.connect(_game.open_day)
	_hud.clock.pause_pressed.connect(_game.pause_time)
	_hud.clock.speed_pressed.connect(view.pace.choose)
	_hud.clock.ahead_pressed.connect(view.run_ahead)
	_hud.purse.contracts_pressed.connect(_game.open_contracts)
	_hud.purse.works_pressed.connect(_game.open_works)
	_hud.bar.overlay_pressed.connect(view.overlay.toggle)
	view.overlay.changed.connect(_hud.bar.show_overlay)
	_hud.bar.floor_pressed.connect(_game.change_floor)
	view.floor_changed.connect(_hud.bar.show_floor)
	_hud.bar.blueprints_pressed.connect(_hud.blueprints.toggle)
	_hud.menu_button.pressed.connect(_game.open_pause)
	_hud.radial.chosen.connect(_on_radial)


func _on_radial(id: String) -> void:
	if PartCatalog.LAY.has(id):
		_game.tool.take_part(id)
	else:
		_take_tool(id)
