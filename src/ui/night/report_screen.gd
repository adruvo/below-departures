class_name ReportScreen
extends NightScreen
## What the day brought: bags, reasons, contracts, money, medals.

const LOSS_KEYS: Dictionary[String, String] = {
	"wrong_plane": "LOSS_WRONG_PLANE",
	"late": "LOSS_LATE",
	"wrong_chute": "LOSS_WRONG_CHUTE",
	"unscreened": "LOSS_UNSCREENED",
	"given_up": "LOSS_GIVEN_UP",
	"left_behind": "LOSS_LEFT_BEHIND",
}
const MEDALS: PackedStringArray = ["MEDAL_ON_TIME", "MEDAL_COMPACT", "MEDAL_ENERGY"]
const MEDAL_COLORS: PackedStringArray = ["3a3f49", "c98a55", "c9d2dc", "ffc72c"]
const COLUMN: float = 560.0
## Height of everything around the numbers.
const FRAME: float = 330.0
## Contracts that are listed one by one, unless more of them failed.
const MOST_CONTRACTS: int = 7
const COUNT_SECONDS: float = 0.9

var _airport: Airport
var _report: Dictionary


static func create(airport: Airport) -> ReportScreen:
	var screen: ReportScreen = ReportScreen.new()
	screen.name = "ReportScreen"
	screen._airport = airport
	screen._report = Fields.group(airport.sim.books(), "report")
	return screen


func _build() -> void:
	var day: int = Fields.whole(_report, "day")
	var title: String = "REPORT_TITLE_GOOD" if _all_met() else "REPORT_TITLE_BAD"
	_title(title, tr("REPORT_DAY").format({"day": day}))
	var columns: HBoxContainer = Ui.row(_scroll(), 48)
	var left: VBoxContainer = Ui.column(columns, 14)
	left.custom_minimum_size.x = COLUMN
	var right: VBoxContainer = Ui.column(columns, 12)
	right.custom_minimum_size.x = COLUMN
	_add_result(left)
	_add_losses(left)
	_add_flights(left)
	_add_contracts(right)
	_add_money(right)
	if Fields.flag(_report, "goal_reached"):
		_add_medals(right)
	_way_on("REPORT_NEXT")


func _all_met() -> bool:
	for contract: Dictionary in Fields.list(_report, "contracts"):
		if not Fields.flag(contract, "met"):
			return false
	return true


## The numbers of a very bad day with large letters may not fit. The button below always does.
func _scroll() -> ScrollContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.add_child(scroll)
	scroll.resized.connect(_fit.bind(scroll), CONNECT_DEFERRED)
	_fit.call_deferred(scroll)
	return scroll


func _fit(scroll: ScrollContainer) -> void:
	var content: Control = scroll.get_child(0)
	var room: float = get_viewport_rect().size.y - FRAME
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
	count.text = tr("REPORT_BAGS").format({"delivered": delivered, "planned": planned})
	var percent: float = 100.0 * delivered / maxi(planned, 1)
	var show_share: Callable = func(value: float) -> void: share.text = "%d%%" % floori(value)
	if Juice.reduced_motion:
		show_share.call(percent)
		return
	var tween: Tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_method(show_share, 0.0, percent, COUNT_SECONDS)


func _add_losses(parent: Control) -> void:
	var losses: Dictionary = Fields.group(_report, "losses")
	if losses.is_empty():
		Ui.label(parent, "REPORT_NOTHING_LOST", &"BodyLabel")
		return
	Ui.label(parent, "REPORT_LOST", &"SectionLabel")
	for reason: String in losses:
		_line(parent, tr(LOSS_KEYS[reason]), str(Fields.whole(losses, reason)), Palette.negative())
	var slowest: Variant = _report.get("slowest")
	if slowest != null:
		Ui.paragraph(parent, "REPORT_HEAT_HINT", &"DimLabel", COLUMN)


func _add_money(parent: Control) -> void:
	Ui.label(parent, "REPORT_MONEY", &"SectionLabel")
	_line(parent, tr("REPORT_FEES"), "+" + Ui.money(Fields.whole(_report, "income")), Palette.TEXT)
	_line(
		parent, tr("REPORT_REWARDS"), "+" + Ui.money(Fields.whole(_report, "rewards")), Palette.TEXT
	)
	var fines: int = Fields.whole(_report, "fines")
	if fines > 0:
		_line(parent, tr("REPORT_FINES"), Ui.money(-fines), Palette.negative())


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
	for state: Dictionary in Fields.list(_report, "flights"):
		var box: HBoxContainer = Ui.row(grid, 6)
		box.custom_minimum_size.x = 176.0
		box.add_child(FlightPlate.create(_airport, Fields.whole(state, "flight")))
		var loaded: int = Fields.whole(state, "loaded")
		var planned: int = Fields.whole(state, "planned")
		var count: Label = Ui.label(box, "%d/%d" % [loaded, planned], &"TinyLabel", false)
		if loaded < planned:
			count.add_theme_color_override("font_color", Palette.negative())


func _add_medals(parent: Control) -> void:
	Ui.label(parent, "REPORT_MEDALS", &"SectionLabel")
	var row: HBoxContainer = Ui.row(parent, 28)
	var medals: Array = Fields.list(_report, "medals")
	for index: int in MEDALS.size():
		var level: int = medals[index]
		var box: HBoxContainer = Ui.row(row, 6)
		Ui.picture(box, Ui.icon("medal"), 44.0).modulate = Color(MEDAL_COLORS[level])
		Ui.label(box, MEDALS[index], &"DimLabel")


func _line(parent: Control, text: String, value: String, color: Color) -> void:
	var row: HBoxContainer = Ui.row(parent)
	Ui.label(row, text, &"BodyLabel", false).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var number: Label = Ui.label(row, value, &"MonoLabel", false)
	number.add_theme_color_override("font_color", color)
