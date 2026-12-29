extends "res://tools/playtest.gd"
## Plays whole airports: the solver bot says what to sign, buy and build, and this does it by hand.

const StoryHand := preload("res://tools/story_hand.gd")
const FinaleHand := preload("res://tools/finale_hand.gd")
const MOST_DAYS: int = 26
## The great contract of the last airport, which ends the game.
const FINALE: String = "homecoming"
## A landmark may cost one part in so many of the money.
const WELL_OFF: int = 3
## The quickest speed is not enough to sit through forty days; the test lets the clock of the
## engine run faster too.
const HASTE: float = 4.0
## Seconds of the day until the scripted player sees the smoke.
const MENDS_AFTER: float = 12.0
## Letters and piles of letters of one evening.
const MOST_LETTERS: int = 16
## Close enough to see the bags, far enough for all gates.
const DAY_DISTANCE: float = 66.0
## Seconds after which a day counts as stuck.
const LONGEST_DAY: float = 120.0


## Plays every airport from its first morning to its goal, or only the one named by airport=ID.
## With save=FILE that one starts in a night that an earlier run kept.
func _career() -> void:
	var airports: PackedStringArray = Catalog.airports()
	var only: String = _option("airport")
	if not only.is_empty():
		airports = PackedStringArray([only])
	await _start_at(airports[0])
	for index: int in airports.size():
		var game: Game = _game()
		if game.airport.id != airports[index]:
			_fail("expected %s, got %s" % [airports[index], game.airport.id])
			return
		await _shot("%s_first_night" % game.airport.id)
		# The first evening of a calendar stands before the hall.
		if _is_open("ContractPage"):
			await _sign_letters(game)
		if SaveProfile.is_finished(Save.data, game.airport.id):
			await _driver.press(game.ui().contracts_button())
			await _win_homecoming(game)
			return
		await _play_airport(game)
		if not _failed and game.airport.id == Catalog.airports()[-1]:
			await _play_finale(game)
		if _failed or index == airports.size() - 1:
			return
		await _travel_on(game)


## Builds the one night of save=FILE and opens the airport, without the day.
func _night() -> void:
	await _start_at(_option("airport"))
	await _build_and_open(_game())
	await _shot("night_built")


## The game at an airport, in the night of save=FILE when there is one.
func _start_at(id: String) -> void:
	var file: String = _option("save")
	if id != Catalog.airports()[0]:
		SaveProfile.open_airport(Save.data, id)
	if not file.is_empty():
		Career.keep(Airport.open(id, 1, FileAccess.get_file_as_string(file)))
	Save.save_game()
	await _start_game()


## What follows NAME= on the command line, "" without it.
static func _option(name: String) -> String:
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with(name + "="):
			return word.trim_prefix(name + "=")
	return ""


## The first airport to its goal, one day at the second, and the page that thanks.
func _demo() -> void:
	Edition.is_demo_forced = true
	await _start_game()
	await _play_airport(_game())
	if _failed:
		return
	await _travel_on(_game())
	var game: Game = _game()
	await _build_and_open(game)
	await _run_day(game, 1)
	await _driver.wait(1.3)
	await _driver.key(KEY_ENTER)
	if not await _driver.until(_is_open.bind("DemoEndPage"), PAGE_SECONDS):
		_fail("the demo does not end after its last day")
		return
	await _driver.wait(0.5)
	await _shot("demo_end")
	var to_menu: Button = _find_node("DemoEndPage").find_children("*", "Button", true, false)[0]
	await _driver.press(to_menu)
	await _driver.wait(2.5)
	_expect_scene("MainMenu")
	await _shot("demo_menu")


## Day after day until the goal is reached.
func _play_airport(game: Game) -> void:
	if game.airport.id == Onboarding.FIRST_AIRPORT:
		await _repair(game)
	else:
		await _build_and_open(game)
	for day: int in MOST_DAYS:
		await _run_day(game, Fields.whole(game.airport.sim.books(), "day"))
		if _failed or await _spend_night(game):
			return
		await _build_and_open(game)
	_fail("%s was not finished in %d days" % [game.airport.id, MOST_DAYS])


## The last airport stays open until all seven planes of the finale are home.
func _play_finale(game: Game) -> void:
	var goal: GoalPage = _find_node("GoalPage")
	await _driver.press(goal.stay_button())
	await _driver.wait(0.5)
	await _win_homecoming(game)


## Night after night with one contract in mind. Also goes on from a kept night after the goal.
func _win_homecoming(game: Game) -> void:
	await _plan_night(game, FINALE)
	for day: int in MOST_DAYS:
		await _build_and_open(game)
		await _run_day(game, Fields.whole(game.airport.sim.books(), "day"))
		if _failed or await _spend_night(game, FINALE):
			return
	_fail("the finale was not won in %d days more" % MOST_DAYS)


## From the page with the goal to the next airport.
func _travel_on(game: Game) -> void:
	# The old game is freed on the way, so only its number is remembered.
	var old: int = game.get_instance_id()
	await _driver.key(KEY_ENTER)
	await _driver.until(
		func() -> bool: return _game() != null and _game().get_instance_id() != old, 8.0
	)
	await _driver.wait(1.5)
	await _pack()


## Takes along the first thing the last airport can pay for.
func _pack() -> void:
	var page: PackingPage = _find_node("PackingPage")
	if page == null:
		return
	await _shot("%s_packing" % _game().airport.id)
	for button: Button in page.find_children("*", "Button", true, false):
		if button.has_meta(&"gift"):
			await _driver.press(button)
			await _driver.wait(0.3)
			break
	if Fields.list(_game().airport.sim.books(), "gifts").is_empty():
		_fail("nothing was packed")
	await _driver.press(page.foot.get_child(0) as Button)
	await _driver.wait(0.6)


func _build_and_open(game: Game) -> void:
	_keep_night(game.airport)
	var hand: BuilderHand = BuilderHand.new(_driver, game)
	var missing: int = await hand.build(SolverBot.plan(game.airport.sim))
	if missing > 0:
		await _shot("not_as_planned")
		_fail("%d parts are not as planned" % missing)
	await StoryHand.new(_driver, game, _shot).lay_on_crosses(hand)
	await _open_airport(game)
	if not game.airport.is_day():
		await _shot("closed")
		_fail("the airport did not open: %s" % game.airport.sim.check({"do": "open_day"}))


## What a night was like before it was built, to play it again with save=FILE.
func _keep_night(airport: Airport) -> void:
	var day: int = Fields.whole(airport.sim.books(), "day")
	var path: String = "%s/%s_night%02d.json" % [OUT_DIR, airport.id, day]
	FileAccess.open(path, FileAccess.WRITE).store_string(airport.sim.save_text())


func _run_day(game: Game, day: int) -> void:
	_look_from_above(game)
	await _driver.press(game.ui().speed_button(3))
	Engine.time_scale = HASTE
	var most: Array[int] = [0]
	var left: float = LONGEST_DAY
	while game.airport.is_day():
		if game.finale.is_running():
			if not await FinaleHand.new(_driver, game, _shot).watch():
				_fail("the last evening does not end")
				break
			continue
		if game.airport.now() > MENDS_AFTER and not game.airport.sim.failing().is_empty():
			await _mend(game)
		left -= _driver.passed() * 2.0
		if left <= 0.0:
			await _shot("stuck")
			_fail("day %d does not end" % day)
			break
		var bags: int = game.airport.sim.bag_count()
		if bags > most[0] + 12:
			most[0] = bags
			var picture: String = "%s_day%02d_busy" % [game.airport.id, day]
			await _shot(picture, picture)
		await _driver.frames(2)
	Engine.time_scale = 1.0


func _look_from_above(game: Game) -> void:
	var middle: Vector2 = Vector2(game.airport.size.x * 0.5, 5.0)
	game.view.rig.look_at_cell(middle, DAY_DISTANCE, 16.0)


## The smoking belt gets a new motor in the middle of the day, by hand.
func _mend(game: Game) -> void:
	Engine.time_scale = 1.0
	await _shot("%s_smoke" % game.airport.id)
	var hand: BuilderHand = BuilderHand.new(_driver, game)
	var failing: Dictionary = game.airport.sim.failing()[0]
	if not await hand.mend(Fields.cell(failing)):
		_fail("the smoking belt was not mended")
	_look_from_above(game)
	Engine.time_scale = HASTE


## Returns true when the airport is finished. The page with the goal is still open then.
func _spend_night(game: Game, wish: String = "") -> bool:
	if game.night.has_ending():
		if not await FinaleHand.new(_driver, game, _shot).turn_pages():
			_fail("the last pages do not open")
		return true
	await _driver.wait(1.3)
	var report: Dictionary = Fields.group(game.airport.sim.books(), "report")
	if Fields.flag(report, "goal_is_new"):
		await _driver.wait(1.0)
		await _shot("%s_joy" % game.airport.id)
		await _driver.key(KEY_SPACE)
		await _driver.wait(0.6)
	print(
		(
			"%s day %d: %d of %d bags"
			% [
				game.airport.id,
				Fields.whole(report, "day"),
				Fields.whole(report, "delivered"),
				Fields.whole(report, "planned")
			]
		)
	)
	await _shot("%s_report_day%02d" % [game.airport.id, Fields.whole(report, "day")])
	await _driver.key(KEY_ENTER)
	if Fields.flag(report, "goal_is_new"):
		var page: String = "GoalPage"
		if not await _driver.until(_is_open.bind(page), PAGE_SECONDS):
			_fail("%s of %s does not open" % [page, game.airport.id])
			return false
		await _driver.wait(0.5)
		await _shot("%s_%s" % [game.airport.id, "goal"])
		return true
	await _plan_night(game, wish)
	return false


## Contract, unlock and building works as the bot would have them, `wish` first when it is on offer.
func _plan_night(game: Game, wish: String = "") -> void:
	var advice: Dictionary = SolverBot.night(game.airport.sim, wish)
	if game.airport.sim.evening().is_empty():
		var contracts: Array = Fields.list(advice, "contracts")
		await _choose("ContractPage", &"contract", null if contracts.is_empty() else contracts[0])
	else:
		await _sign_letters(game)
	var unlocks: Array = Fields.list(advice, "unlocks")
	var group: Variant = null if unlocks.is_empty() else unlocks[0]
	await _choose("UnlockPage", &"group", group)
	if game.port.read.evening.is_works_evening():
		await _choose_what_to_save_for(game)
	for work: String in Fields.list(advice, "works"):
		await _build_work(game, work)
	await _build_landmark(game)
	var story: StoryHand = StoryHand.new(_driver, game, _shot)
	await story.look_at_shelf()
	await story.answer_pages()


## The page of the works comes by itself on one evening.
func _choose_what_to_save_for(game: Game) -> void:
	if not await _driver.until(_is_open.bind("WorksPage"), PAGE_SECONDS):
		_fail("the town does not come with its plans")
		return
	await _driver.wait(0.5)
	await _shot("%s_works_evening" % game.airport.id)
	var page: WorksPage = _find_node("WorksPage")
	await _driver.press(page.build_button())
	await _driver.wait(0.5)
	if _is_open("WorksPage"):
		await _driver.key(KEY_ESCAPE)
		await _driver.wait(0.5)


## By a calendar everybody gets a yes, letter after letter.
func _sign_letters(game: Game) -> void:
	if not await _driver.until(_is_open.bind("ContractPage"), PAGE_SECONDS):
		return
	var letters: Page = _find_node("ContractPage")
	await _driver.until(func() -> bool: return letters.is_shown, PAGE_SECONDS)
	await _driver.wait(0.5)
	var day: int = Fields.whole(game.airport.sim.books(), "day")
	await _shot("%s_evening%02d" % [game.airport.id, day])
	for turn: int in MOST_LETTERS:
		var page: ContractPage = _find_node("ContractPage")
		if page == null:
			return
		# Letters come one after the other.
		await _driver.until(func() -> bool: return page.is_shown, PAGE_SECONDS)
		var open: Array = page.sheets.filter(
			func(sheet: ContractLetter) -> bool: return not sheet.is_answered
		)
		var letter: ContractLetter = null if open.is_empty() else open[0]
		await _driver.press(page.skip_button() if letter == null else letter.sign_button())
		await _driver.wait(0.3)
		if letter != null and not letter.letter.person_id.is_empty():
			await _shot("%s_signed%02d" % [game.airport.id, day])
		await _driver.wait(0.9)


## Buys the first thing to look at as soon as it is a small part of the money, or at once when
## there is nothing left to save for.
func _build_landmark(game: Game) -> void:
	var money: int = Fields.whole(game.airport.sim.books(), "money")
	var is_finished: bool = Fields.flag(game.airport.sim.books(), "finished")
	var share: int = 1 if is_finished else WELL_OFF
	for work: Dictionary in WorkCatalog.of(game.airport):
		var is_look: bool = Fields.group(work, "gives")["what"] == "look"
		var is_cheap: bool = Fields.whole(work, "cost") * share <= money
		var order: Dictionary = {"do": "build", "work": work["id"]}
		if is_look and is_cheap and game.airport.sim.check(order).is_empty():
			await _build_work(game, str(work["id"]))
			return


## One building work, bought on its page like a player would.
func _build_work(game: Game, id: String) -> void:
	await _driver.key(KEY_K)
	await _choose("WorksPage", &"work", id)
	await _shot("%s_works" % game.airport.id)
	var page: WorksPage = _find_node("WorksPage")
	await _driver.press(page.build_button())
	await _driver.wait(0.5)
	await _driver.key(KEY_ESCAPE)
	await _driver.wait(1.0)
	await _shot("%s_%s" % [game.airport.id, id])
	if not game.airport.sim.has_work(id):
		_fail("%s was not built" % id)
