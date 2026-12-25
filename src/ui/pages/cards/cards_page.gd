class_name CardsPage
extends Page
## A few sheets side by side to choose from, under a dark plate that says what the question is.

const WIDTH: float = 540.0
const GAP: float = 40.0
const LEAST_GAP: float = 16.0
const EDGE: float = 24.0
const TILTS: Array[float] = [-1.4, 0.5, 1.1]
const TOP: float = 54.0
const LEAST_TOP: float = 14.0

var sheets: Array[LooseSheet] = []
var foot: HBoxContainer
## What lies in the lower corners, the first one at the left.
var slips: Array[TableSlip] = []

var _plate: PanelContainer
var _words: VBoxContainer


func _ready() -> void:
	_plate = Ui.panel(self, &"CasePanel")
	_words = Ui.column(_plate, 2)
	foot = Ui.row(self, Tokens.GAP)
	await super()


func _title(text: String, small: String) -> void:
	for line: Label in [
		Ui.label(_words, text, &"CaseTitle"), Ui.label(_words, small, &"CaseSmall")
	]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _add_sheet(sheet: LooseSheet) -> void:
	sheets.append(sheet)
	add_child(sheet)
	sheet.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)


func _add_slip(slip: TableSlip) -> void:
	slips.append(slip)
	add_child(slip)
	slip.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)


func _clear_sheets() -> void:
	for sheet: LooseSheet in sheets:
		remove_child(sheet)
		sheet.queue_free()
	sheets.clear()


func _fit() -> void:
	if not is_inside_tree() or _plate == null:
		return
	_plate.reset_size()
	foot.reset_size()
	var is_low: bool = size.y < 900.0
	var top: float = LEAST_TOP if is_low else TOP
	_plate.position = Vector2(roundf((size.x - _plate.size.x) * 0.5), top)
	var bottom: float = size.y - (LEAST_TOP if is_low else TOP * 0.8) - foot.size.y
	foot.position = Vector2(roundf((size.x - foot.size.x) * 0.5), bottom)
	bottom = minf(bottom, _fit_slips())
	if sheets.is_empty():
		return
	var count: int = sheets.size()
	var gap: float = GAP if size.x > 1500.0 else LEAST_GAP
	var there: float = size.x - 2.0 * EDGE - (count - 1) * gap
	var width: float = minf(WIDTH, there / count)
	var height: float = 0.0
	for sheet: LooseSheet in sheets:
		sheet.custom_minimum_size.x = 0.0
		width = maxf(width, sheet.get_combined_minimum_size().x)
	for sheet: LooseSheet in sheets:
		sheet.custom_minimum_size.x = width
		height = maxf(height, sheet.get_combined_minimum_size().y)
	var from: float = _plate.position.y + _plate.size.y + LEAST_TOP
	var room: float = bottom - LEAST_TOP - from
	var share: float = minf(minf(1.0, room / height), there / (count * width))
	var step: float = minf(width, there / count)
	var left: float = (size.x - count * step - (count - 1) * gap - width + step) * 0.5
	for place: int in count:
		var sheet: LooseSheet = sheets[place]
		sheet.size = Vector2(width, height)
		sheet.pivot_offset = sheet.size * 0.5
		sheet.scale = Vector2.ONE * share
		if sheet.tilt == 0.0 and count > 1:
			sheet.tilt = TILTS[place % TILTS.size()]
		sheet.position = Vector2(left + place * (step + gap), from + (room - height) * 0.5).round()


## Puts the slips beside the way on and gives the upper edge of the highest one.
func _fit_slips() -> float:
	var highest: float = size.y
	var beside: float = (size.x - foot.size.x) * 0.5 - EDGE - LEAST_GAP
	for place: int in slips.size():
		var slip: TableSlip = slips[place]
		slip.fit(beside)
		var left: float = EDGE if place == 0 else size.x - EDGE - slip.size.x
		slip.position = Vector2(left, size.y - LEAST_TOP - slip.size.y).round()
		highest = minf(highest, slip.position.y)
	return highest
