class_name DayNews
extends VBoxContainer
## What the day brought beside numbers: a thing for the shelf, and what became of the bag with the
## ribbon.

const PICTURE: float = 84.0


static func create(report: DayReport) -> DayNews:
	var news: DayNews = DayNews.new()
	news.add_theme_constant_override("separation", 6)
	for thing: KeepsakeNow in report.finds:
		var row: HBoxContainer = Ui.row(news, 14)
		var picture: TextureRect = Ui.picture(row, thing.picture, PICTURE)
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var words: VBoxContainer = Ui.column(row, 0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_say(words, news.tr("REPORT_FOUND").format({"thing": thing.title}), &"PaperStrong")
		_say(words, thing.words, &"PaperSmall")
	for line: String in report.stories:
		_say(news, line, &"PaperBody")
	return news


static func _say(parent: Control, text: String, look: StringName) -> void:
	var words: Label = Ui.paragraph(parent, text, look, 200.0)
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
