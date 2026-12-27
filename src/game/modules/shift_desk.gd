class_name ShiftDesk
extends GameModule
## Calls the people on shift. After the call the empty hand points for them: the note at the pointer
## says what would come of it, a press sends them, and the clock stands still until then.

var _page: ShiftPage
## Who waits for a place to go to, "" for nobody.
var _who: String = ""
## What a press on a field meant before.
var _take_field: Callable


func begin() -> void:
	_take_field = game.tool.take_field
	game.tool.take_field = _on_field
	game.tool.selected.connect(func(_part: Dictionary) -> void: stop())


## What lies on the desk, or a call that has no place yet.
func is_busy() -> bool:
	return is_instance_valid(_page) or is_pointing()


func is_pointing() -> bool:
	return not _who.is_empty()


## Null while nobody works here.
func open() -> ShiftPage:
	if not game.port.read.shift.is_there() or is_instance_valid(_page):
		return null
	stop()
	_page = ShiftPage.create(game.port)
	_page.called.connect(point_for)
	_page.done.connect(_on_closed)
	game.desk.open(_page)
	return _page


## The next press in the hall is for this one.
func point_for(who: String) -> void:
	game.tool.put_away()
	_who = who
	game.link.show_hand()


func stop() -> void:
	if not is_pointing():
		return
	_who = ""
	game.link.show_hand()


## What the note at the pointer says.
func words() -> String:
	var cell: Vector2i = game.tool.meant_cell()
	var outlook: String = game.port.read.shift.outlook(_who, cell)
	if not outlook.is_empty():
		return outlook
	return TranslationServer.translate("PERSON_%s_POINT" % _who.to_upper())


## Whether the pointer is where something would come of it.
func is_good_place() -> bool:
	return not game.port.read.shift.outlook(_who, game.tool.meant_cell()).is_empty()


func _on_closed() -> void:
	_page = null
	game.keeper.store()


func _on_field(cell: Vector2i) -> bool:
	if not is_pointing():
		return _take_field.call(cell)
	if not is_good_place():
		Audio.play(&"ui_error")
		return true
	var refusal: StringName = game.port.orders.send(_who, game.airport.sim.pointed(_who, cell))
	if refusal.is_empty():
		Audio.play(&"ui_confirm")
	else:
		Audio.play(&"ui_error")
		Events.toast_requested.emit(Orders.words(refusal))
	stop()
	return true
