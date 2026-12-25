class_name ShelfPage
extends BoardPage
## The shelf in the lost and found. Things lie there that came to light by a deed, and an empty
## place says what somebody has heard.

const WIDTH: float = 1180.0

var _port: Port
var _places: HFlowContainer


static func create(port: Port) -> ShelfPage:
	var page: ShelfPage = ShelfPage.new()
	page.name = "ShelfPage"
	page._port = port
	page.width = WIDTH
	return page


## The place of a thing, null when it has none here.
func place_of(id: String) -> ShelfPlace:
	for place: ShelfPlace in _places.get_children():
		if place.thing.id == id:
			return place
	return null


func _build() -> void:
	_title("SHELF_TITLE", "SHELF_TEXT")
	_places = Ui.flow(body, Tokens.GAP)
	_fill()
	_push()
	_way_on("SHELF_CLOSE")


func _fill() -> void:
	Ui.clear(_places)
	for thing: KeepsakeNow in _port.read.shelf.things():
		var place: ShelfPlace = ShelfPlace.create(thing)
		place.given_back.connect(_give_back.bind(thing.id))
		_places.add_child(place)


func _give_back(id: String) -> void:
	if not _port.orders.give_back(id).is_empty():
		Audio.play(&"ui_error")
		return
	Audio.play(&"stamp")
	_fill()
	UiOverlay.focus(first)
