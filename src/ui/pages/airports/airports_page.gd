class_name AirportsPage
extends Page
## All airports of the career as boarding cards. Finished ones stay playable. One is chosen, and
## the yellow button, or a second press, flies there. Whoever has seen the end can see it again.

signal airport_chosen(id: String)
## The last evening of the career once more.
signal ending_wanted

const MARGIN: Vector2 = Vector2(96.0, 42.0)
const LEAST_MARGIN: Vector2 = Vector2(24.0, 14.0)
const COLUMNS: int = 2
const TIGHT: float = 1600.0

var _frame: VBoxContainer
var _cards: Dictionary[String, BoardingPass] = {}
var _chosen: String = ""
var _has_ending: bool = false
var _fly: Button
var _scroll: ScrollContainer
var _grid: GridContainer


static func create(has_ending: bool = false) -> AirportsPage:
	var page: AirportsPage = AirportsPage.new()
	page.name = "AirportsPage"
	page.shade = 0.55
	page._has_ending = has_ending
	return page


func card_of(id: String) -> BoardingPass:
	return _cards.get(id)


func fly_button() -> Button:
	return _fly


func _steps() -> Array[Callable]:
	var steps: Array[Callable] = [_build_frame]
	for id: String in Catalog.airports():
		steps.append(_add_card.bind(id))
	steps.append(_choose_current)
	return steps


func _build_frame() -> void:
	_frame = Ui.column(self, 18)
	Ui.label(_frame, "SELECT_TITLE", &"CaseHuge")
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = true
	_frame.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 24)
	_grid.add_theme_constant_override("v_separation", 18)
	_scroll.add_child(_grid)
	var foot: HBoxContainer = Ui.row(_frame, Tokens.GAP)
	Ui.button(foot, "COMMON_BACK", &"LooseButton", finish)
	var gap: Control = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	if _has_ending:
		Ui.button(foot, "FINALE_AGAIN", &"LooseButton", ending_wanted.emit)
	_fly = Ui.button(foot, "SELECT_FLY", &"GoButton", _leave_for)


func _add_card(id: String) -> void:
	var card: BoardingPass = BoardingPass.create(id, size.x < TIGHT)
	card.pressed.connect(_on_pressed.bind(id))
	card.focus_entered.connect(_choose.bind(id))
	_grid.add_child(card)
	_cards[id] = card


func _choose_current() -> void:
	var id: String = SaveProfile.current(Save.data)
	if not _cards.has(id) or _cards[id].disabled:
		id = Catalog.airports()[0]
	_choose(id)
	first = _cards[id]


func _choose(id: String) -> void:
	_chosen = id
	for other: String in _cards:
		_cards[other].set_pressed_no_signal(other == id)


## The pass that has the focus is the chosen one already: a press on it flies.
func _on_pressed(id: String) -> void:
	var is_again: bool = _chosen == id and first == _cards[id]
	_choose(id)
	first = _cards[id]
	if is_again:
		_leave_for()


func _leave_for() -> void:
	Audio.play(&"ui_confirm")
	airport_chosen.emit(_chosen)


func _fit() -> void:
	if _frame == null:
		return
	var margin: Vector2 = (size * Vector2(0.05, 0.039)).clamp(LEAST_MARGIN, MARGIN)
	_frame.position = margin
	_frame.size = size - margin * 2.0
	_scroll.clip_contents = _grid.get_combined_minimum_size().y > _scroll.size.y
