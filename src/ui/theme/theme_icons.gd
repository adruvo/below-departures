class_name ThemeIcons
extends RefCounted
## Small pictures drawn in code: the knob of a slider and the empty face of a flap.

## Large enough for the biggest flap on a screen of 2560x1440 at 150 percent.
const FLAP_SIZE: Vector2i = Vector2i(96, 144)

static var _flap: ImageTexture


## Filled circle with a ring.
static func knob(size: int, fill: Color, ring: Color) -> ImageTexture:
	var image: Image = Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var center: Vector2 = Vector2(size, size) * 0.5
	var radius: float = float(size) * 0.5 - 1.0
	for y: int in size:
		for x: int in size:
			var distance: float = (Vector2(x + 0.5, y + 0.5) - center).length()
			var color: Color = ring.lerp(fill, _cover(radius - 4.0 - distance))
			color.a *= _cover(radius - distance)
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)


## The empty face of a flap: two halves that catch the light a little differently.
static func flap() -> ImageTexture:
	if _flap != null:
		return _flap
	var image: Image = Image.create_empty(FLAP_SIZE.x, FLAP_SIZE.y, false, Image.FORMAT_RGBA8)
	var half: Vector2 = Vector2(FLAP_SIZE) * 0.5
	var radius: float = half.x * 0.2
	for y: int in FLAP_SIZE.y:
		var share: float = float(y) / FLAP_SIZE.y
		var color: Color = Tokens.FLAP_TOP.lerp(Tokens.CASE_RAISED.darkened(0.2), share * 2.0)
		if share >= 0.5:
			color = Tokens.FLAP_LOW.lightened(0.02 + 0.05 * (share * 2.0 - 1.0))
		for x: int in FLAP_SIZE.x:
			var out: Vector2 = (
				(Vector2(x + 0.5, y + 0.5) - half).abs() - half + Vector2.ONE * radius
			)
			var distance: float = out.max(Vector2.ZERO).length() + minf(maxf(out.x, out.y), 0.0)
			color.a = _cover(radius - 1.0 - distance)
			image.set_pixel(x, y, color)
	image.generate_mipmaps()
	_flap = ImageTexture.create_from_image(image)
	return _flap


static func _cover(signed_distance: float) -> float:
	return clampf(signed_distance + 0.5, 0.0, 1.0)
