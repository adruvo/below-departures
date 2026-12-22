class_name FlightPlate
extends PanelContainer
## The mark of a flight wherever it appears: color, symbol and two letters.

const HEIGHT: float = 40.0


static func create(airport: Airport, flight: int) -> FlightPlate:
	var plate: FlightPlate = FlightPlate.new()
	var color: Color = airport.flight_color(flight)
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(5)
	style.content_margin_left = 6.0
	style.content_margin_right = 10.0
	plate.add_theme_stylebox_override("panel", style)
	plate.custom_minimum_size.y = HEIGHT
	plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = Ui.row(plate, 6)
	var ink: Color = FlightColors.ink_on(color)
	var symbol: Texture2D = Symbols.of(airport.flight_symbol(flight))
	Ui.picture(row, symbol, HEIGHT - 8.0).modulate = ink
	var code: Label = Ui.label(row, str(airport.flight_defs[flight]["code"]), &"PlateLabel", false)
	code.add_theme_color_override("font_color", ink)
	return plate
