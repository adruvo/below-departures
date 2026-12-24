class_name PursePanel
extends PanelContainer
## Money, stamps and how many contracts are on target.

signal contracts_pressed
signal works_pressed

const COUNT_SECONDS: float = 0.45

var _money: Label
var _stamps: Label
var _contracts: Button
var _works: Button
var _shown_money: float = -1.0
var _tween: Tween


func _init() -> void:
	theme_type_variation = &"BoardPanel"
	var row: HBoxContainer = Ui.row(self, 22)
	_money = Ui.label(row, "", &"MoneyLabel", false)
	var stamps: HBoxContainer = Ui.row(row, 6)
	Ui.picture(stamps, Ui.icon("stamp"), 36.0)
	_stamps = Ui.label(stamps, "", &"MoneyLabel", false)
	_contracts = _chip(row, "contract", contracts_pressed)
	_contracts.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_works = _chip(row, "works", works_pressed)
	_works.tooltip_text = "TOOL_WORKS"


func contracts_button() -> Button:
	return _contracts


func _chip(parent: Control, icon: String, pressed: Signal) -> Button:
	var chip: Button = Ui.button(parent, "", &"ChipButton", func() -> void: pressed.emit())
	chip.icon = Ui.icon(icon)
	chip.add_theme_constant_override("icon_max_width", 34)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.focus_mode = Control.FOCUS_NONE
	return chip


func show_books(books: Dictionary, goal: int) -> void:
	var money: int = Fields.whole(books, "money")
	_stamps.text = str(Fields.whole(books, "stamps"))
	var met: int = 0
	for signed: Dictionary in Fields.list(books, "signed"):
		if Fields.flag(signed, "met"):
			met += 1
	_contracts.text = "%d / %d" % [met, goal]
	if _shown_money < 0.0 or not is_inside_tree():
		_show_money(money)
		return
	if roundi(_shown_money) != money:
		if _tween != null:
			_tween.kill()
		_tween = create_tween()
		_tween.tween_method(_show_money, _shown_money, float(money), COUNT_SECONDS)


func _show_money(amount: float) -> void:
	_shown_money = amount
	_money.text = Amounts.money(roundi(amount))
