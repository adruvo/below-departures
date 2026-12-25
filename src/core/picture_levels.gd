class_name PictureLevels
extends RefCounted
## What the levels of the picture mean for the engine. The main picture and the small one in the
## settings are drawn by the same rules.

## Pixels of the shadow map of the sun, by level.
const SUN_MAP: PackedInt32Array = [256, 2048, 4096, 4096]
## How far the shadows of the sun reach at most.
const SUN_REACH: PackedFloat32Array = [0.0, 80.0, 120.0, 160.0]
const SUN_SOFTNESS: Array[RenderingServer.ShadowQuality] = [
	RenderingServer.SHADOW_QUALITY_HARD,
	RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW,
	RenderingServer.SHADOW_QUALITY_SOFT_LOW,
	RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM,
]
const SAMPLES: Array[Viewport.MSAA] = [
	Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X
]


static func dress(screen: Viewport, picture: PictureData) -> void:
	screen.msaa_3d = SAMPLES[picture.smoothing]
	screen.screen_space_aa = (
		Viewport.SCREEN_SPACE_AA_FXAA
		if picture.smoothing == PictureData.Smoothing.FAST
		else Viewport.SCREEN_SPACE_AA_DISABLED
	)
	# The sharp way up knows no way down.
	screen.scaling_3d_mode = (
		Viewport.SCALING_3D_MODE_FSR if picture.scale <= 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	)
	screen.scaling_3d_scale = picture.scale
	# Only the sun throws shadows, no lamp does.
	screen.positional_shadow_atlas_size = 0


## The map is one for all pictures.
static func set_sun(picture: PictureData) -> void:
	RenderingServer.directional_shadow_atlas_set_size(SUN_MAP[picture.shadows], true)
	RenderingServer.directional_soft_shadow_filter_set_quality(SUN_SOFTNESS[picture.shadows])
