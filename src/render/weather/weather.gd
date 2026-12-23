## The weather that shows a planet event on the map: one shader per event in
## data/events.json, all built on weather.gdshaderinc, which explains their uniforms.
##
##   var material := ShaderMaterial.new()
##   material.shader = Weather.SHADERS["quake"]
##   material.set_shader_parameter("grain", Weather.grain())
extends RefCounted

const SHADERS := {
	"dust_storm": preload("res://src/render/weather/dust_storm.gdshader"),
	"radiation_storm": preload("res://src/render/weather/radiation_storm.gdshader"),
	"methane_rain": preload("res://src/render/weather/methane_rain.gdshader"),
	"volcano": preload("res://src/render/weather/volcano.gdshader"),
	"quake": preload("res://src/render/weather/quake.gdshader"),
	"drought": preload("res://src/render/weather/drought.gdshader"),
	"ice_age": preload("res://src/render/weather/ice_age.gdshader"),
	"solar_flare": preload("res://src/render/weather/solar_flare.gdshader"),
}
## The width of the grain, as ns() in weather.gdshaderinc divides by it.
const GRAIN_SIZE := 256

static var _grain: ImageTexture


## The noise tile every weather reads, built once. It only paints and decides nothing in
## the world, so it comes from a hash of the pixel and draws no random number.
static func grain() -> ImageTexture:
	if _grain == null:
		var image := Image.create_empty(GRAIN_SIZE, GRAIN_SIZE, false, Image.FORMAT_RH)
		for y: int in GRAIN_SIZE:
			for x: int in GRAIN_SIZE:
				image.set_pixel(x, y, Color(_hash(Vector2(x, y)), 0.0, 0.0))
		_grain = ImageTexture.create_from_image(image)
	return _grain


## The same sum as h() in weather.gdshaderinc.
static func _hash(p: Vector2) -> float:
	var f := Vector2(fposmod(p.x * 0.1031, 1.0), fposmod(p.y * 0.1030, 1.0))
	f += Vector2.ONE * f.dot(Vector2(f.y, f.x) + Vector2.ONE * 33.33)
	return fposmod((f.x + f.y) * f.x, 1.0)
