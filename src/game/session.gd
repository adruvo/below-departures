class_name Session
extends RefCounted
## What is being played: the career, the schedule of a day, or somebody's airport from a code. The
## menu chooses, the game opens it and writes it back. Only the career counts for
## achievements, see Feats.

enum Kind { CAREER, DAILY, GUEST }

const SECONDS_A_DAY: int = 86400

static var kind: Kind = Kind.CAREER
## The day of a schedule, counted from 1 January 1970.
static var date: int = 0
## Whether the next try at a schedule begins with the machine of the last one.
static var brings_machine: bool = false
## The code a guest came with.
static var code: String = ""


static func play_career() -> void:
	kind = Kind.CAREER


static func play_daily(day: int, with_machine: bool = false) -> void:
	kind = Kind.DAILY
	date = day
	brings_machine = with_machine


static func visit(share_code: String) -> void:
	kind = Kind.GUEST
	code = share_code


static func is_career() -> bool:
	return kind == Kind.CAREER


## Today everywhere in the world at once, so that all play the same schedule.
static func today() -> int:
	return floori(Time.get_unix_time_from_system() / SECONDS_A_DAY)


## The name of the board of a day.
static func board_of(day: int) -> String:
	return "daily_%d" % day


## The airport to play. A code that stopped working leads back to the career.
static func open() -> Airport:
	match kind:
		Kind.DAILY:
			return _open_daily()
		Kind.GUEST:
			var guest: Airport = Airport.visit(code)
			if guest != null:
				return guest
			play_career()
	return Career.open_current()


static func _open_daily() -> Airport:
	var begun: String = SaveProfile.daily_world(Save.data, date)
	var airport: Airport = Airport.open_daily(date, begun)
	if begun.is_empty() and brings_machine:
		airport.rebuild(SaveProfile.daily_machine(Save.data, date))
	brings_machine = false
	return airport


## Writes the airport back. A visit leaves nothing behind.
static func keep(airport: Airport) -> void:
	match kind:
		Kind.CAREER:
			Career.keep(airport)
		Kind.DAILY:
			# After the evening the next try starts in an empty hall again, or with this machine.
			if Fields.whole(airport.sim.books(), "day") > 1:
				SaveProfile.store_daily(Save.data, date, "", ShareCode.of_airport(airport))
			else:
				var machine: String = SaveProfile.daily_machine(Save.data, date)
				SaveProfile.store_daily(Save.data, date, airport.sim.save_text(), machine)
