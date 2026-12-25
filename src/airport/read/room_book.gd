class_name RoomBook
extends RefCounted
## The Model Room for its screens: which drawers are open and what the player has solved.

var _data: Dictionary


## `data` is the profile of the player.
func _init(data: Dictionary) -> void:
	_data = data


func is_open() -> bool:
	return RoomProfile.is_room_open(_data)


func drawers() -> Array[RoomDrawer]:
	var all: Array[RoomDrawer] = []
	for place: int in RoomCatalog.drawers().size():
		var drawer: RoomDrawer = RoomDrawer.new()
		drawer.is_open = RoomProfile.is_drawer_open(_data, place)
		drawer.solved = RoomProfile.count_solved(_data, place)
		drawer.missing = RoomProfile.missing(_data, place)
		if not RoomProfile.has_reached(_data, place):
			var airport: String = RoomCatalog.drawers()[place]["needs"]
			drawer.airport = TranslationServer.translate("AIRPORT_" + airport.to_upper())
		for board: String in RoomCatalog.boards(place):
			drawer.boards.append(card(board))
		all.append(drawer)
	return all


func card(board: String) -> BoardCard:
	var found: BoardCard = BoardCard.new()
	found.id = board
	found.number = RoomCatalog.number_of(board)
	found.title = TranslationServer.translate(ModelBoard.title(board))
	found.request = TranslationServer.translate(ModelBoard.request(board))
	found.is_solved = RoomProfile.is_solved(_data, board)
	found.was_told = RoomProfile.was_told(_data, board)
	for number: int in found.best.size():
		found.best[number] = RoomProfile.best(_data, board, number)
	return found
