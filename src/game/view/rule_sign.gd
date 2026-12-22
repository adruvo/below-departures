class_name RuleSign
extends Node3D
## Sign above a diverter: which bags leave here. Colored plates with the symbols of flights, or a
## short word for other rules. Grows with the distance, so that it stays readable.

const HEIGHT: float = 1.55
const PLATE: float = 0.62
const MOST_PLATES: int = 3
const MARGIN: float = 0.06
const WORD: float = 0.34

static var _plate_mesh: QuadMesh


## `at` is the middle of the parts it stands for.
static func create(airport: Airport, rule: Dictionary, at: Vector2) -> RuleSign:
	var sign: RuleSign = RuleSign.new()
	sign.position = Vector3(at.x, HEIGHT, at.y)
	var except: bool = rule.get("except", false)
	if rule.get("by", "none") == "flight":
		var flights: Array = rule["flights"]
		sign._add_flights(airport, flights, except)
	else:
		var text: String = RuleText.short(airport, rule)
		var color: Color = Palette.ACCENT if rule.get("by", "none") != "none" else Palette.TEXT_DIM
		sign._add_word(text, color, except)
	return sign


func face(camera: Camera3D, size: float) -> void:
	basis = camera.global_basis.scaled(Vector3.ONE * size)


func _add_flights(airport: Airport, flights: Array, except: bool) -> void:
	var count: int = mini(flights.size(), MOST_PLATES)
	for index: int in count:
		var flight: int = flights[index]
		var x: float = (index - (count - 1) * 0.5) * (PLATE + MARGIN)
		var color: Color = airport.flight_color(flight)
		_plate(x, Vector2(PLATE, PLATE), color)
		var picture: Sprite3D = Sprite3D.new()
		picture.texture = Symbols.of(airport.flight_symbol(flight))
		picture.pixel_size = PLATE * 0.86 / 128.0
		picture.modulate = FlightColors.ink_on(color)
		picture.position = Vector3(x, 0.0, 0.012)
		picture.render_priority = 2
		_on_top(picture)
	if flights.size() > MOST_PLATES:
		var more: Label3D = Prop.text(
			self, "+%d" % (flights.size() - MOST_PLATES), Vector3.ZERO, 0.4
		)
		more.position = Vector3(count * 0.5 * (PLATE + MARGIN) + 0.32, 0.0, 0.012)
		more.no_depth_test = true
	if except:
		_strike(count * (PLATE + MARGIN))


func _add_word(text: String, color: Color, except: bool) -> void:
	var words: Label3D = Prop.text(
		self, text, Vector3(0.0, -0.03, 0.012), WORD, Palette.ACCENT_TEXT
	)
	var letters: Vector2 = words.font.get_string_size(
		text, HORIZONTAL_ALIGNMENT_LEFT, -1, words.font_size
	)
	var width: float = maxf(letters.x * words.pixel_size + 0.26, 0.6)
	words.no_depth_test = true
	words.render_priority = 2
	_plate(0.0, Vector2(width, 0.5), color)
	if except:
		_strike(width)


## A red bar through the sign: everything except these.
func _strike(width: float) -> void:
	var bar: MeshInstance3D = _plate(0.0, Vector2(width + 0.16, 0.085), Palette.negative())
	bar.position.z = 0.02
	bar.rotation.z = 0.32
	bar.sorting_offset = 1.0
	bar.material_override.render_priority = 3


func _plate(x: float, size: Vector2, color: Color) -> MeshInstance3D:
	if _plate_mesh == null:
		_plate_mesh = QuadMesh.new()
		_plate_mesh.size = Vector2.ONE
	var plate: MeshInstance3D = MeshInstance3D.new()
	plate.mesh = _plate_mesh
	plate.scale = Vector3(size.x, size.y, 1.0)
	plate.position.x = x
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = color
	paint.no_depth_test = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plate.material_override = paint
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plate)
	return plate


func _on_top(sprite: Sprite3D) -> void:
	sprite.no_depth_test = true
	sprite.shaded = false
	add_child(sprite)
