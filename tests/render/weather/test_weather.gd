extends "res://tests/test_case.gd"

## The headless tests cannot draw, so these read the shaders' code.

const EventCatalog := preload("res://src/world/event_catalog.gd")
const Weather := preload("res://src/render/weather/weather.gd")


## An event without weather would strike and show nothing on the map.
func test_every_event_has_its_weather() -> void:
	var catalog := EventCatalog.load_file(EventCatalog.DEFAULT_PATH)
	assert_true(not catalog.events.is_empty(), "the catalog loads")
	for event: Dictionary in catalog.events:
		assert_true(Weather.SHADERS.has(event["id"]), "%s has a shader" % event["id"])


## The noise and the cracks cost most, and most of a storm's mesh can lie outside it.
func test_a_pixel_without_weather_stops_before_the_costly_part() -> void:
	for id: String in Weather.SHADERS:
		var code: String = Weather.SHADERS[id].code
		var fragment := code.substr(code.find("void fragment("))
		var early := fragment.find("if (a < 0.004) {\n\t\tCOLOR = vec4(0.0);\n\t} else {")
		assert_true(early != -1, "%s leaves a clear pixel early" % id)
		var before := fragment.left(early)
		for costly: String in ["fbm(", "crack(", "ns("]:
			assert_true(not before.contains(costly), "%s calls %s only after" % [id, costly])


func test_the_grain_is_built_once_and_covers_the_range() -> void:
	var grain := Weather.grain()
	assert_true(grain == Weather.grain(), "the second call gives the same texture")
	assert_eq(grain.get_width(), Weather.GRAIN_SIZE)
