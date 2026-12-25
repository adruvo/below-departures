class_name MedalBox
extends HBoxContainer
## One of the three medals: what it is now, the value of the day and what the next one asks for.

const COLORS: Array[Color] = [Color("cfc3a6"), Color("b06f3c"), Color("8d99a8"), Color("dba400")]
const PICTURE: float = 40.0


static func create(medal: MedalDay) -> MedalBox:
	var box: MedalBox = MedalBox.new()
	box.add_theme_constant_override("separation", 10)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Ui.picture(box, Ui.icon("medal"), PICTURE).modulate = COLORS[medal.level]
	var words: VBoxContainer = Ui.column(box, -2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line: HBoxContainer = Ui.row(words, 8)
	Ui.label(line, medal.title, &"PaperSmall", false)
	Ui.label(line, medal.value, &"PaperStrong", false)
	var next: String = medal.next
	if next.is_empty():
		next = TranslationServer.translate("MEDAL_LEVEL_%d" % medal.level)
	Ui.paragraph(words, next, &"PaperTiny", 100.0).auto_translate_mode = (
		Node.AUTO_TRANSLATE_MODE_DISABLED
	)
	var meaning: Label = Ui.paragraph(words, medal.explanation, &"PaperTiny", 100.0)
	meaning.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return box


## The best medals of an airport, only their pictures.
static func add_earned(parent: Control, levels: PackedInt32Array, side: float = 30.0) -> void:
	var row: HBoxContainer = Ui.row(parent, 4)
	for level: int in levels:
		Ui.picture(row, Ui.icon("medal"), side).modulate = COLORS[level]
