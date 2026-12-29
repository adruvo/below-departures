class_name SignedPage
extends BoardPage
## The contracts that were signed so far and how the last day went.

signal news_heard

const WIDTH: float = 940.0
const MARK: float = 26.0

var _port: Port
var _list: VBoxContainer
var _stay: Button
var _trade: Button


static func create(port: Port) -> SignedPage:
	var page: SignedPage = SignedPage.new()
	page.name = "SignedPage"
	page._port = port
	page.width = WIDTH
	return page


func stay_button() -> Button:
	return _stay


func _build() -> void:
	var small: String = "SIGNED_ONCE" if _port.read.contracts.counts_once() else "SIGNED_SMALL"
	_title("SIGNED_TITLE", tr(small).format({"goal": _port.read.contracts.goal()}))
	_list = Ui.column(body, 0)


## A line in each: a big airport has twenty.
func _steps() -> Array[Callable]:
	var steps: Array[Callable] = [_build]
	for letter: Letter in _port.read.contracts.signed():
		steps.append(_add_line.bind(letter))
	steps.append(_build_foot)
	return steps


func _build_foot() -> void:
	_add_growth()
	_add_news()
	_add_trade()
	_push()
	_way_on("COMMON_BACK")


func _add_line(letter: Letter) -> void:
	var row: HBoxContainer = Ui.row(Ui.panel(_list, &"PaperRow"), 16)
	row.custom_minimum_size.y = Tokens.ROW
	var mark: Texture2D = Ui.icon("check" if letter.is_met else "cross")
	var ink: Color = Tokens.good() if letter.is_met else Tokens.bad()
	Ui.picture(row, mark, MARK).modulate = Color.TRANSPARENT if letter.is_new else ink
	var title: Label = Ui.paragraph(row, letter.title, &"PaperStrong", 160.0)
	title.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if letter.is_new:
		Ui.label(row, "SIGNED_NEW", &"PaperNote").size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if letter.full_days == 0 and _port.read.evening.tonight() != null:
		Ui.label(row, "SIGNED_HALF", &"PaperNote").size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(PlateRow.create(letter.flights))
	var target: String = tr("CONTRACTS_TARGET").format({"percent": letter.target})
	var words: Label = Ui.label(row, target, &"PaperNote", false)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER


## An airport that reached its goal long ago can stay open for good, too.
func _add_growth() -> void:
	var growth: Vector2i = _port.read.contracts.growth()
	if _port.orders.can_stay_open().is_empty():
		Ui.paragraph(body, "ENDLESS_TEXT", &"PaperBody", 200.0)
		_stay = Ui.button(foot, "ENDLESS_BEGIN", &"PlainButton", _stay_open)
	elif growth.x >= 0:
		var words: Dictionary = {"growth": growth.x, "record": Amounts.number(growth.y)}
		var line: String = tr("ENDLESS_NOW").format(words)
		Ui.paragraph(body, line, &"PaperBody", 200.0).auto_translate_mode = (
			Node.AUTO_TRANSLATE_MODE_DISABLED
		)


## After a bad day nobody writes, unless they are asked to.
func _add_news() -> void:
	if _port.orders.can_hear_news().is_empty():
		Ui.paragraph(body, "EVENING_QUIET_TEXT", &"PaperBody", 200.0)
		Ui.button(foot, "EVENING_QUIET_ASK", &"PlainButton", _hear_news)


## Stamps that buy nothing else are worth money.
func _add_trade() -> void:
	var price: int = _port.read.contracts.stamp_price()
	if price == 0:
		return
	var words: String = tr("STAMP_TRADE").format({"money": Amounts.money(price)})
	_trade = Ui.button(foot, words, &"PlainButton", _trade_stamp)
	_trade.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


func trade_button() -> Button:
	return _trade


func _trade_stamp() -> void:
	if not _port.orders.trade_stamp().is_empty():
		return
	Audio.play(&"stamp")
	_trade.visible = _port.read.contracts.stamp_price() > 0


func _hear_news() -> void:
	if _port.orders.hear_news().is_empty():
		Audio.play(&"ui_confirm")
		UiOverlay.close(self)
		news_heard.emit()


func _stay_open() -> void:
	_port.orders.stay_open()
	Audio.play(&"stamp")
	finish()
