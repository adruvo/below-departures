class_name QuestionTabs
extends HBoxContainer
## The kinds of rule as index tabs on top of the label. What does not fit waits behind the last
## tab, which turns to the others and back.

signal chosen(by: StringName)

const HEIGHT: float = 46.0

var _questions: Array[StringName] = []
var _now: StringName = SortRule.FLIGHT
var _pages: Array[Array] = []
var _page: int = 0
var _width: float


static func create(questions: Array[StringName], now: StringName, width: float) -> QuestionTabs:
	var tabs: QuestionTabs = QuestionTabs.new()
	tabs._questions = questions
	tabs._now = now
	tabs._width = width
	tabs.add_theme_constant_override("separation", 5)
	tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tabs


func _ready() -> void:
	_divide()
	for page: int in _pages.size():
		if _pages[page].has(_now):
			_page = page
	_show_page()


func tab_of(by: StringName) -> Button:
	for page: int in _pages.size():
		if _pages[page].has(by) and page != _page:
			_page = page
			_show_page()
	for tab: Button in get_children():
		if tab.get_meta(&"by", &"") == by:
			return tab
	return null


## With the shoulder buttons of the pad: the next question, or the one before.
func step(by: int) -> void:
	var next: int = wrapi(_questions.find(_now) + by, 0, _questions.size())
	_choose(_questions[next])


func _divide() -> void:
	_pages = []
	var page: Array[StringName] = []
	var font: Font = get_theme_font(&"font", &"TabButton")
	var more: float = 52.0
	var used: float = 0.0
	for by: StringName in _questions:
		var words: String = tr(PartBook.TITLES[by])
		var width: float = (
			font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, Tokens.TEXT).x + 32.0 + 5.0
		)
		if not page.is_empty() and used + width > _width - more:
			_pages.append(page)
			page = []
			used = 0.0
		page.append(by)
		used += width
	_pages.append(page)


func _show_page() -> void:
	Ui.clear(self)
	for by: StringName in _pages[_page]:
		var tab: Button = Ui.button(self, PartBook.TITLES[by], &"TabButton", _choose.bind(by))
		tab.toggle_mode = true
		tab.set_pressed_no_signal(by == _now)
		tab.set_meta(&"by", by)
		tab.custom_minimum_size.y = HEIGHT
	if _pages.size() > 1:
		var more: Button = Ui.button(self, "...", &"TabButton", _turn)
		more.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		more.custom_minimum_size.y = HEIGHT
		more.tooltip_text = "RULE_MORE"


func _turn() -> void:
	_page = (_page + 1) % _pages.size()
	_show_page.call_deferred()


func _choose(by: StringName) -> void:
	_now = by
	chosen.emit(by)
	for page: int in _pages.size():
		if _pages[page].has(by):
			_page = page
	_refresh.call_deferred()


## Whoever chose with keys keeps the focus on the tab.
func _refresh() -> void:
	var focused: Control = get_viewport().gui_get_focus_owner()
	var had_focus: bool = focused != null and is_ancestor_of(focused)
	_show_page()
	if had_focus:
		UiOverlay.focus(tab_of(_now))
