## The look of a slider: a thin grey track, filled with foam up to a white disc. The Voice
## panel's speed slider and the zoom bar of the Evolve screen share it.
##
##   var slider := HSlider.new()
##   SliderStyle.apply(slider)
extends RefCounted

const PlanetPalette := preload("res://src/ui/planet_palette.gd")

## The slider's track, thick enough to see and aim at.
const TRACK_HEIGHT := 12
const TRACK_COLOR := Color(0.4, 0.4, 0.43)
const GRABBER_SIZE := 44


static func apply(slider: Slider) -> void:
	slider.add_theme_stylebox_override("slider", _track(TRACK_COLOR))
	var fill: Color = PlanetPalette.current()["foam"]
	slider.add_theme_stylebox_override("grabber_area", _track(fill))
	slider.add_theme_stylebox_override("grabber_area_highlight", _track(fill))
	var grabber := _grabber()
	slider.add_theme_icon_override("grabber", grabber)
	slider.add_theme_icon_override("grabber_highlight", grabber)


## A plain fill, not glass: the slider track is too thin for TideBox's ring and gap. Its
## margins on all four sides give the track its thickness both lying and standing.
static func _track(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, TRACK_HEIGHT / 2.0)
	style.set_corner_radius_all(roundi(TRACK_HEIGHT / 2.0))
	return style


## A white disc, drawn as a radial gradient with a hard edge.
static func _grabber() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.95, 1.0])
	gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = GRABBER_SIZE
	texture.height = GRABBER_SIZE
	return texture
