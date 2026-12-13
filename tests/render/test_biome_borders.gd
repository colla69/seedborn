extends "res://tests/test_case.gd"

const BiomeBorders := preload("res://src/render/biome_borders.gd")
const BorderStrip := preload("res://src/render/border_strip.gd")
const MapLight := preload("res://src/render/map_light.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")

const BIOMES: Array[String] = [
	"open_sea",
	"shallows",
	"plains",
	"dust_desert",
	"ice_sheet",
	"deep_caves",
	"lava_field",
	"volcanic_vents",
	"highlands",
	"crystal_spires",
]
const FROM := Vector2(10, 20)
const TO := Vector2(60, 50)


## The rule list of the design, written out from the table, not from kind().
static func _expected(a: String, b: String) -> String:
	var wet := ["open_sea", "shallows"]
	var hot := ["lava_field", "volcanic_vents"]
	var high := ["highlands", "crystal_spires"]
	if wet.has(a) != wet.has(b):
		return BiomeBorders.COAST
	if wet.has(a):
		return BiomeBorders.WATER_FADE
	if hot.has(a) or hot.has(b):
		return BiomeBorders.HOT_RIM
	if high.has(a) != high.has(b):
		return BiomeBorders.CLIFF
	return BiomeBorders.BLEND


func test_every_pair_of_biomes_gets_the_first_rule_that_fits_both_ways() -> void:
	var pairs := 0
	for i: int in BIOMES.size():
		for j: int in range(i + 1, BIOMES.size()):
			var a := BIOMES[i]
			var b := BIOMES[j]
			pairs += 1
			assert_eq(BiomeBorders.kind(a, b), _expected(a, b), "%s / %s" % [a, b])
			assert_eq(BiomeBorders.kind(b, a), BiomeBorders.kind(a, b), "%s / %s swapped" % [a, b])
	assert_eq(pairs, 45)


func test_water_comes_before_heat_and_heat_before_height() -> void:
	assert_eq(BiomeBorders.kind("open_sea", "lava_field"), BiomeBorders.COAST)
	assert_eq(BiomeBorders.kind("highlands", "lava_field"), BiomeBorders.HOT_RIM)
	assert_eq(BiomeBorders.kind("plains", "dust_desert"), BiomeBorders.BLEND)
	assert_eq(BiomeBorders.kind("plains", "highlands"), BiomeBorders.CLIFF)


func test_a_biome_not_in_the_table_is_low_dust() -> void:
	assert_eq(BiomeBorders.height("ocean"), BiomeBorders.LOW)
	assert_eq(BiomeBorders.material_color("ocean"), BiomeBorders.MATERIAL_COLORS["dust"])
	assert_eq(BiomeBorders.kind("ocean", "dust_desert"), BiomeBorders.BLEND)


func test_every_material_has_a_colour() -> void:
	for biome: String in BIOMES:
		assert_true(BiomeBorders.MATERIAL_COLORS.has(BiomeBorders.MATERIAL[biome]), biome)


func test_the_high_side_is_the_higher_biome_either_way() -> void:
	assert_eq(BiomeBorders.high_side("plains", "highlands"), "highlands")
	assert_eq(BiomeBorders.high_side("crystal_spires", "ice_sheet"), "crystal_spires")


func test_the_light_falls_from_the_top_left() -> void:
	assert_true(is_equal_approx(MapLight.facing(Vector2(-1, -1)), 1.0))
	assert_true(is_zero_approx(MapLight.facing(Vector2(1, 1))))
	assert_true(is_equal_approx(MapLight.facing(Vector2(1, -1)), 0.5))


func test_the_wobble_starts_and_ends_on_its_corners() -> void:
	var line := BorderStrip.wobble(42, 7, 2, FROM, TO)
	assert_eq(line.size(), BorderStrip.INNER_POINTS + 2)
	assert_eq(line[0], FROM)
	assert_eq(line[line.size() - 1], TO)


func test_the_wobble_stays_near_the_straight_side() -> void:
	var limit := BorderStrip.WOBBLE * FROM.distance_to(TO) + 0.001
	for world_seed: int in 20:
		for point: Vector2 in BorderStrip.wobble(world_seed, 3, 1, FROM, TO):
			var straight := Geometry2D.get_closest_point_to_segment(point, FROM, TO)
			assert_true(point.distance_to(straight) <= limit, "%s off the side" % point)


func test_the_wobble_follows_the_seed() -> void:
	var line := BorderStrip.wobble(42, 7, 2, FROM, TO)
	assert_eq(BorderStrip.wobble(42, 7, 2, FROM, TO), line)
	assert_true(BorderStrip.wobble(43, 7, 2, FROM, TO) != line, "another seed")
	assert_true(BorderStrip.wobble(42, 7, 3, FROM, TO) != line, "another side")


## The teeth draw from a child of the wobble's seed, not from the wobble's own stream:
## on one stream the tooth count followed from the first wobble offset.
func test_the_teeth_have_their_own_stream() -> void:
	for world_seed: int in 20:
		var side_seed := SeedRng.derive(SeedRng.derive(world_seed, "border"), "7:2")
		var rng := SeedRng.new(SeedRng.derive(side_seed, "teeth"))
		var first := rng.next_range(BorderStrip.MIN_TEETH, BorderStrip.MAX_TEETH)
		var second := rng.next_range(BorderStrip.MIN_TEETH, BorderStrip.MAX_TEETH)
		assert_eq(BorderStrip.teeth_counts(world_seed, 7, 2), [first, second])
