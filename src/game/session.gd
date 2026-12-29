class_name Session
extends RefCounted
## What is being played: the career, the schedule of a day, or somebody's airport from a code. The
## menu chooses, the game opens it and writes it back. Only the career counts for
## achievements, see Feats.

enum Kind { CAREER, DAILY, GUEST, BOARD, ENDING }

const SECONDS_A_DAY: int = 86400

static var kind: Kind = Kind.CAREER
## The day of a schedule, counted from 1 January 1970.
static var date: int = 0
## Whether the next try at a schedule begins with the machine of the last one.
static var brings_machine: bool = false
## The code a guest came with.
static var code: String = ""
## The board of the Model Room that lies on the table.
static var table: ModelTable


static func play_career() -> void:
	kind = Kind.CAREER


static func play_daily(day: int, with_machine: bool = false) -> void:
	kind = Kind.DAILY
	date = day
	brings_machine = with_machine


static func visit(share_code: String) -> void:
	kind = Kind.GUEST
	code = share_code


## The last evening of the career once more. Nothing of it is written.
static func play_ending() -> void:
	kind = Kind.ENDING


## `solution` is the machine to begin with, otherwise the one that was left there is.
static func play_board(board: String, solution: String = "") -> void:
	kind = Kind.BOARD
	var machine: String = RoomProfile.draft(Save.data, board) if solution.is_empty() else solution
	table = ModelTable.new(board, machine)


static func is_board() -> bool:
	return kind == Kind.BOARD


static func is_career() -> bool:
	return kind == Kind.CAREER


## Whether what happens belongs to the story of the career, now or once more.
static func is_story() -> bool:
	return kind == Kind.CAREER or kind == Kind.ENDING


## Today everywhere in the world at once, so that all play the same schedule.
static func today() -> int:
	return floori(Time.get_unix_time_from_system() / SECONDS_A_DAY)


## The name of the board of a day. After an update of rules or content the day has a new one: nobody
## could prove the scores of the morning any more. `sim` has read the airport of the day.
static func board_of(day: int, sim: SimWorld) -> String:
	return "daily_%d_%08x" % [day, sim.edition()]


## The airport to play, or null when that of the career cannot be read, see `Career`. A code that
## stopped working leads back to the career.
static func open() -> Airport:
	match kind:
		Kind.DAILY:
			return _open_daily()
		Kind.BOARD:
			return table.airport
		Kind.ENDING:
			var evening: Airport = Career.open_ending()
			if evening != null:
				return evening
			play_career()
		Kind.GUEST:
			var guest: Airport = Airport.visit(code)
			if guest != null:
				return guest
			play_career()
	return Career.open_current()


## Writes the airport back. A visit leaves nothing behind. An airport that has broken down is not
## written: what was kept before is all there is to go on with.
static func keep(airport: Airport, is_morning: bool = false) -> void:
	if airport.has_broken_down():
		return
	match kind:
		Kind.CAREER:
			Career.keep(airport, is_morning)
		Kind.DAILY:
			# After the evening the next try starts in an empty hall again, or with this machine.
			var is_begun: bool = Fields.whole(airport.sim.books(), "day") == 1
			var machine: String = SaveProfile.daily_machine(Save.data, date)
			if is_begun:
				Save.keep_world(WorldFiles.DAILY, airport.sim, is_morning)
			else:
				machine = ShareCode.of_airport(airport)
			SaveProfile.store_daily(Save.data, date, is_begun, machine)
		Kind.BOARD:
			RoomProfile.keep_draft(Save.data, table.board, table.code())
			Save.save_game()


## A day that cannot be read begins once more. It is lost to nobody but its player, so there is
## nothing to decide.
static func _open_daily() -> Airport:
	if SaveProfile.has_begun_daily(Save.data, date):
		var begun: Airport = Career.open_first(
			WorldFiles.DAILY, func(text: String) -> Airport: return Airport.open_daily(date, text)
		)
		if begun != null:
			return begun
		Save.put_world_aside(WorldFiles.DAILY)
		Events.toast_requested.emit("TOAST_DAILY_RESET")
	var airport: Airport = Airport.open_daily(date)
	if brings_machine:
		airport.rebuild(SaveProfile.daily_machine(Save.data, date))
		brings_machine = false
	return airport
