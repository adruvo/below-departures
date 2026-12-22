extends SceneTree
## Draws art/symbols/NN_name.svg into one atlas: assets/textures/symbols.png, 8 by 4 fields.
## Symbol NN has the field NN - 1; 31 becomes the last one (the mark of lost and found).
## Run: tools\build_symbols.cmd

const SOURCE: String = "res://art/symbols"
const TARGET: String = "res://assets/textures/symbols.png"
const FIELDS: Vector2i = Vector2i(8, 4)
const FIELD: int = 128
const PICTURE: int = 100
const MARK: int = 31


func _init() -> void:
	var atlas: Image = Image.create_empty(
		FIELDS.x * FIELD, FIELDS.y * FIELD, false, Image.FORMAT_RGBA8
	)
	atlas.fill(Color(1.0, 1.0, 1.0, 0.0))
	var count: int = 0
	for file: String in DirAccess.get_files_at(SOURCE):
		if not file.ends_with(".svg"):
			continue
		var number: int = file.get_slice("_", 0).to_int()
		var field: int = number if number == MARK else number - 1
		var picture: Image = Image.new()
		var error: Error = picture.load_svg_from_string(
			FileAccess.get_file_as_string(SOURCE.path_join(file)), PICTURE / 100.0
		)
		if error != OK:
			printerr("cannot draw %s" % file)
			quit(1)
			return
		var row: int = floori(float(field) / FIELDS.x)
		var corner: Vector2i = Vector2i(field % FIELDS.x, row) * FIELD
		var margin: Vector2i = (Vector2i(FIELD, FIELD) - picture.get_size()) / 2
		atlas.blend_rect(picture, Rect2i(Vector2i.ZERO, picture.get_size()), corner + margin)
		count += 1
	atlas.fix_alpha_edges()
	atlas.save_png(TARGET)
	print("%d symbols in %s" % [count, TARGET])
	quit()
