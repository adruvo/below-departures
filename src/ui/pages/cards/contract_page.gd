class_name ContractPage
extends CardsPage
## One new contract a night, out of three.

signal signed(contract: String)

## So long the stamp is to be seen, unless a press is quicker.
const STAMP_SECONDS: float = 0.75
const OTHERS_FADE: float = 0.45

var _port: Port
var _left: float = 0.0


static func create(port: Port) -> ContractPage:
	var page: ContractPage = ContractPage.new()
	page.name = "ContractPage"
	page._port = port
	return page


func letter_of(id: String) -> ContractLetter:
	for sheet: ContractLetter in sheets:
		if sheet.letter.id == id:
			return sheet
	return null


func _steps() -> Array[Callable]:
	var steps: Array[Callable] = [_build]
	for letter: Letter in _port.read.contracts.offers():
		steps.append(_add_letter.bind(letter))
	return steps


func _build() -> void:
	set_process(false)
	_title("CONTRACTS_TITLE", "CONTRACTS_TEXT")
	first = Ui.button(foot, "CONTRACTS_SKIP", &"LooseButton", finish)


func _add_letter(letter: Letter) -> void:
	var sheet: ContractLetter = ContractLetter.create(letter)
	sheet.wanted.connect(_sign.bind(sheet))
	if sheets.is_empty():
		first = sheet.sign_button()
	_add_sheet(sheet)


func _sign(sheet: ContractLetter) -> void:
	if not _port.orders.sign_contract(sheet.letter.id).is_empty():
		Audio.play(&"ui_error")
		return
	Audio.play(&"stamp")
	sheet.show_signed()
	for other: ContractLetter in sheets:
		if other != sheet:
			other.modulate.a = OTHERS_FADE
			other.sign_button().disabled = true
	foot.modulate.a = 0.0
	foot.process_mode = Node.PROCESS_MODE_DISABLED
	signed.emit(sheet.letter.id)
	_left = STAMP_SECONDS
	set_process(true)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		finish()


func _input(event: InputEvent) -> void:
	super(event)
	if _left > 0.0 and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		finish()
