class_name ReportScreen
extends NightScreen
## What the day brought: bags, reasons, contracts, money, medals, and one thing
## to do better.

const COLUMN: float = 560.0
## Free above and below the page.
const MARGIN: float = 24.0
## With less room for the numbers than this the whole page is drawn smaller.
const LEAST_NUMBERS: float = 460.0
## Between the numbers and the scroll bar.
const BAR_GAP: int = 16
## Contracts that are listed one by one, unless more of them failed.
const MOST_CONTRACTS: int = 5
## Flights that are listed one by one, unless more of them left without a bag.
const MOST_FLIGHTS: int = 6
## Causes of lost bags that are named, the dearest first.
const MOST_CAUSES: int = 4
const COUNT_SECONDS: float = 0.9

var _airport: Airport
var _report: Dictionary
var _left: VBoxContainer
var _right: VBoxContainer


static func create(airport: Airport) -> ReportScreen:
	var screen: ReportScreen = ReportScreen.new()
	screen.name = "ReportScreen"
	screen._airport = airport
	screen._report = Fields.group(airport.sim.books(), "report")
	return screen


## The day that ends the game or an airport is a good day, whatever else went wrong.
func _headline() -> String:
	if EndingScreen.is_due(_airport):
		return "REPORT_TITLE_HOME"
	if Fields.flag(_report, "goal_is_new"):
		return "REPORT_TITLE_GOAL"
	return "REPORT_TITLE_GOOD" if _all_met() else "REPORT_TITLE_BAD"


func _steps() -> Array[Callable]:
	return [_build, _build_bags, _build_flights, _build_contracts, _build_gains]


func _build() -> void:
	var day: int = Fields.whole(_report, "day")
	_title(_headline(), tr("REPORT_DAY").format({"day": day}))
	var clear: MarginContainer = MarginContainer.new()
	clear.add_theme_constant_override("margin_right", BAR_GAP)
	_scroll(clear)
	var columns: HBoxContainer = Ui.row(clear, 48)
	_left = Ui.column(columns, 12)
	_left.custom_minimum_size.x = COLUMN
	_right = Ui.column(columns, 12)
	_right.custom_minimum_size.x = COLUMN
	_add_tip()
	_way_on("REPORT_NEXT")


func _build_bags() -> void:
	_add_result(_left)
	_add_losses(_left)


func _build_flights() -> void:
	_add_flights(_left)


func _build_contracts() -> void:
	_add_contracts(_right)


func _build_gains() -> void:
	_add_money(_right)
	_add_medals(_right)


func _all_met() -> bool:
	for contract: Dictionary in Fields.list(_report, "contracts"):
		if not Fields.flag(contract, "met"):
			return false
	return true


## The numbers of a very bad day with large letters may not fit. The button below always does.
func _scroll(content: Control) -> void:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(content)
	_page.add_child(scroll)
	scroll.resized.connect(_fit.bind(scroll), CONNECT_DEFERRED)
	content.minimum_size_changed.connect(_fit.bind(scroll), CONNECT_DEFERRED)


func _fit(scroll: ScrollContainer) -> void:
	var content: Control = scroll.get_child(0)
	var around: float = _panel.get_combined_minimum_size().y - scroll.custom_minimum_size.y
	var room: float = maxf(get_viewport_rect().size.y - around - 2.0 * MARGIN, LEAST_NUMBERS)
	scroll.custom_minimum_size.y = minf(content.get_combined_minimum_size().y, room)


func _add_result(parent: Control) -> void:
	var row: HBoxContainer = Ui.row(parent, 20)
	var share: Label = Ui.label(row, "", &"TitleLabel", false)
	share.custom_minimum_size.x = 300.0
	var planned: int = Fields.whole(_report, "planned")
	var delivered: int = Fields.whole(_report, "delivered")
	var words: VBoxContainer = Ui.column(row, 0)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Ui.label(words, "REPORT_ON_TIME", &"BodyLabel")
	var count: Label = Ui.label(words, "", &"DimLabel", false)
	var show_share: Callable = func(loaded: float) -> void:
		share.text = "%d%%" % floori(100.0 * loaded / maxi(planned, 1))
		count.text = tr("REPORT_BAGS").format({"delivered": floori(loaded), "planned": planned})
	if Juice.reduced_motion:
		show_share.call(delivered)
		Audio.play(&"money")
		return
	var tween: Tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_method(show_share, 0.0, float(delivered), COUNT_SECONDS)
	tween.tween_callback(Audio.play.bind(&"money"))


func _add_losses(parent: Control) -> void:
	var losses: Dictionary = Fields.group(_report, "losses")
	if losses.is_empty():
		Ui.label(parent, "REPORT_NOTHING_LOST", &"BodyLabel")
		return
	Ui.label(parent, "REPORT_LOST", &"SectionLabel")
	var damages: Array = CauseText.grouped(_airport, Fields.list(_report, "damages"))
	for damage: Dictionary in damages.slice(0, MOST_CAUSES):
		var bags: String = str(Fields.whole(damage, "bags"))
		_line(parent, CauseText.title(_airport, damage), bags, Palette.negative())
		Ui.paragraph(parent, CauseText.details(_airport, damage), &"TinyLabel", COLUMN)
	var others: int = 0
	for damage: Dictionary in damages.slice(MOST_CAUSES):
		others += Fields.whole(damage, "bags")
	if others > 0:
		var more: String = tr("REPORT_MORE_CAUSES").format({"count": others})
		Ui.label(parent, more, &"DimLabel", false)


func _add_money(parent: Control) -> void:
	Ui.label(parent, "REPORT_MONEY", &"SectionLabel")
	var books: Dictionary = _airport.sim.books()
	if Fields.flag(books, "endless"):
		var record: String = str(Fields.whole(books, "record"))
		_line(parent, tr("REPORT_RECORD"), record, Palette.TEXT)
		var growth: String = "+%d%%" % Fields.whole(books, "growth")
		_line(parent, tr("REPORT_GROWTH"), growth, Palette.TEXT)
	_line(
		parent,
		tr("REPORT_FEES"),
		"+" + Amounts.money(Fields.whole(_report, "income")),
		Palette.TEXT
	)
	_line(
		parent,
		tr("REPORT_REWARDS"),
		"+" + Amounts.money(Fields.whole(_report, "rewards")),
		Palette.TEXT
	)
	var fines: int = Fields.whole(_report, "fines")
	if fines > 0:
		_line(parent, tr("REPORT_FINES"), Amounts.money(-fines), Palette.negative())


func _add_contracts(parent: Control) -> void:
	Ui.label(parent, "REPORT_CONTRACTS", &"SectionLabel")
	var contracts: Array = _by_interest(Fields.list(_report, "contracts"))
	var failed: Callable = func(contract: Dictionary) -> bool:
		return not Fields.flag(contract, "met")
	var shown: int = maxi(MOST_CONTRACTS, contracts.filter(failed).size())
	for contract: Dictionary in contracts.slice(0, shown):
		var met: bool = Fields.flag(contract, "met")
		var row: HBoxContainer = Ui.row(parent, 10)
		Ui.picture(row, Ui.icon("check" if met else "cross"), 28.0).modulate = (
			Palette.positive() if met else Palette.negative()
		)
		var title: Label = Ui.label(
			row, ContractText.title(str(contract["contract"])), &"BodyLabel"
		)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for stamp: int in Fields.whole(contract, "stamps"):
			Ui.picture(row, Ui.icon("stamp"), 30.0)
		var numbers: String = (
			"%d%% / %d%%" % [Fields.whole(contract, "percent"), Fields.whole(contract, "target")]
		)
		Ui.label(row, numbers, &"MonoLabel", false)
		_add_patience(parent, contract)
	if contracts.size() > shown:
		var more: String = tr("REPORT_MORE_MET").format({"count": contracts.size() - shown})
		Ui.label(parent, more, &"DimLabel", false)


## An airline that was let down for days says so before it leaves.
func _add_patience(parent: Control, contract: Dictionary) -> void:
	var days_left: int = Fields.whole(contract, "days_left")
	if Fields.flag(contract, "met") or days_left > 1:
		return
	var is_gone: bool = days_left == 0 and not _is_signed(str(contract["contract"]))
	var key: String = "REPORT_HAS_LEFT" if is_gone else "REPORT_LEAVES_SOON"
	Ui.paragraph(parent, key, &"DimLabel", COLUMN)


func _is_signed(id: String) -> bool:
	return Fields.list(_airport.sim.books(), "signed").any(
		func(signed: Dictionary) -> bool: return signed["contract"] == id
	)


## Failed ones first, then those that gave a stamp today, then the usual.
static func _by_interest(contracts: Array) -> Array:
	var failed: Array = []
	var fresh: Array = []
	var usual: Array = []
	for contract: Dictionary in contracts:
		if not Fields.flag(contract, "met"):
			failed.append(contract)
		elif Fields.whole(contract, "stamps") > 0:
			fresh.append(contract)
		else:
			usual.append(contract)
	return failed + fresh + usual


func _add_flights(parent: Control) -> void:
	Ui.label(parent, "REPORT_FLIGHTS", &"SectionLabel")
	var grid: HFlowContainer = Ui.flow(parent, 10)
	grid.custom_minimum_size.x = COLUMN
	var missing: Callable = func(state: Dictionary) -> int:
		return Fields.whole(state, "planned") - Fields.whole(state, "loaded")
	var flights: Array = Fields.list(_report, "flights").duplicate()
	flights.sort_custom(
		func(one: Dictionary, other: Dictionary) -> bool:
			return missing.call(one) > missing.call(other)
	)
	var incomplete: int = (
		flights.filter(func(state: Dictionary) -> bool: return missing.call(state) > 0).size()
	)
	var shown: int = maxi(MOST_FLIGHTS, incomplete)
	for state: Dictionary in flights.slice(0, shown):
		var box: HBoxContainer = Ui.row(grid, 6)
		box.custom_minimum_size.x = 176.0
		box.add_child(FlightPlate.create(_airport, Fields.whole(state, "flight")))
		var loaded: int = Fields.whole(state, "loaded")
		var planned: int = Fields.whole(state, "planned")
		var count: Label = Ui.label(box, "%d/%d" % [loaded, planned], &"TinyLabel", false)
		if loaded < planned:
			count.add_theme_color_override("font_color", Palette.negative())
	if flights.size() > shown:
		var more: String = tr("REPORT_MORE_FULL").format({"count": flights.size() - shown})
		Ui.label(parent, more, &"DimLabel", false)


func _add_medals(parent: Control) -> void:
	Ui.label(parent, "REPORT_MEDALS", &"SectionLabel")
	MedalRows.add_progress(parent, _airport, _report)
	if not Fields.flag(_report, "goal_reached"):
		Ui.paragraph(parent, "REPORT_MEDALS_LATER", &"DimLabel", COLUMN)


## What to do about the day, under everything else and never scrolled away.
func _add_tip() -> void:
	var tip: Variant = _report.get("tip")
	var sign_panel: PanelContainer = Ui.panel(_page, &"SignPanel")
	var words: VBoxContainer = Ui.column(sign_panel, 2)
	Ui.label(words, "REPORT_TIP", &"SignLabel").add_theme_font_size_override("font_size", 24)
	var text: String = tr("TIP_NOTHING_LEFT")
	if tip is Dictionary:
		var found: Dictionary = tip
		text = TipText.sentence(_airport, found)
	var line: Label = Ui.paragraph(words, text, &"SignLabel", COLUMN * 2.0)
	line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


func _line(parent: Control, text: String, value: String, color: Color) -> void:
	var row: HBoxContainer = Ui.row(parent)
	Ui.label(row, text, &"BodyLabel", false).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var number: Label = Ui.label(row, value, &"MonoLabel", false)
	number.add_theme_color_override("font_color", color)
