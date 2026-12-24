class_name BoardJury
extends ScoreJury
## The jury of one number of a board of the Model Room, see `RoomCatalog.NUMBERS`.


static func create(board: String, number: int) -> BoardJury:
	var jury: BoardJury = BoardJury.new()
	jury._preside(ModelBoard.content_of(board), "board", 0, number)
	return jury


## The name of the leaderboard. After an update of rules or content that matters to this board there
## is a new one: nobody could prove the numbers of yesterday any more.
static func leaderboard(board: String, number: int, edition: int) -> String:
	var name_of_number: String = RoomCatalog.NUMBERS[number]
	return "%s%s_%s_%08x" % [PlatformBackend.LEAST_FIRST, board, name_of_number, edition]
