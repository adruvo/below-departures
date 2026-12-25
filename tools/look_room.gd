extends RefCounted
## The Model Room for the pictures of `look.gd`: a profile in which some boards are solved, and the
## way to one board with the machine of a bot on it.


## Drawers one and two are open, and most of the first is solved.
static func fill(data: Dictionary) -> void:
	for airport: String in Catalog.airports().slice(0, 3):
		SaveProfile.store_airport(data, airport, 5, true, [])
	for board: String in RoomCatalog.boards(0).slice(0, 4) + RoomCatalog.boards(1).slice(0, 2):
		var answer: Dictionary = RoomCatalog.answers(board)[0]
		var numbers: PackedInt32Array = RoomCatalog.numbers_of(answer)
		RoomProfile.keep(data, board, str(answer["code"]), numbers, 1)
	RoomProfile.mark_told(data, RoomCatalog.boards(0)[1])


## `text` is the board, and with ",1" behind it the machine of the first bot is there.
static func open_board(text: String) -> void:
	var board: String = text.get_slice(",", 0)
	var code: String = str(RoomCatalog.answers(board)[0]["code"]) if text.contains(",") else ""
	Session.play_board(board, code)
	SceneRouter.go_to_game()
