extends RefCounted
## Opens any page of the interface over a running game, for a picture of it, and says how long the
## longest frame was meanwhile.

const WAIT_FRAMES: int = 40


static func make(name: String, game: Game) -> Page:
	var port: Port = game.port
	var id: String = game.airport.id
	match name:
		"report":
			return ReportPage.create(port)
		"contracts":
			# As in the game: without an offer the signed ones lie there.
			var is_empty: bool = port.read.contracts.offers().is_empty()
			return SignedPage.create(port) if is_empty else ContractPage.create(port)
		"signed":
			return SignedPage.create(port)
		"works":
			return WorksPage.create(port)
		"shelf":
			return ShelfPage.create(port)
		"hall":
			return HallPage.create(port, 0)
		"unlock":
			return UnlockPage.create(port)
		"plan":
			return GatePlan.create(port)
		"airports":
			return AirportsPage.create()
		"careers":
			return CareersPage.create()
		"daily":
			return DailyDesk.open_page(20000, 87)
		"goal":
			return GoalPage.create(id, Catalog.airports()[1])
		"ending":
			return EndingPage.create(FinaleGuests.of(FinaleGuests.remembered(game.airport)))
		"blank":
			return BlankPage.create()
		"demo":
			return DemoEndPage.create()
		"code":
			return CodePage.create("airport")
		"credits":
			return CreditsPage.create()
		"settings":
			return SettingsPage.create()
		"question":
			return ConfirmDialog.create(
				"LAND_TITLE", TranslationServer.translate("LAND_TEXT"), "LAND_BUY"
			)
		"warning":
			return ConfirmDialog.warn("QUIT_TITLE", "QUIT_TEXT", "QUIT_CONFIRM")
	return null


static func open(game: Game, name: String) -> Page:
	var page: Page = make(name, game)
	if page == null:
		return null
	var tree: SceneTree = game.get_tree()
	await tree.process_frame
	var slowest: float = 0.0
	var before: int = Time.get_ticks_usec()
	game.desk.open(page)
	for frame: int in WAIT_FRAMES:
		await tree.process_frame
		var now: int = Time.get_ticks_usec()
		slowest = maxf(slowest, (now - before) / 1000.0)
		before = now
	print("%s opened, longest frame %.1f ms" % [name, slowest])
	return page
