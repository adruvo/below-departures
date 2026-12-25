class_name DailyJury
extends ScoreJury
## The jury of the schedule of a day.


static func create(date: int) -> DailyJury:
	var jury: DailyJury = DailyJury.new()
	jury._preside(Airport.content_of(Airport.daily_id(date)), "daily", date, 0)
	return jury
