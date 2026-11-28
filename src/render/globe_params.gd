## Planet dials → the values the globe shader draws with. Plain data, no nodes.
##
##   var planet := PlanetGenerator.generate(world_seed, false)
##   var values := GlobeParams.params(planet.to_dict(), world_seed)
##   material.set_shader_parameter("sea_color", values["sea_color"])
extends RefCounted

const SeedRng := preload("res://src/core/seed_rng.gd")

const LEVEL_MAX := 4.0

## Per temperature level: the lowland and the highland color.
const LAND_PALETTE: Array[Array] = [
	[Color(0.75, 0.88, 1.0), Color(1.0, 1.0, 1.0)],
	[Color(0.45, 0.6, 0.55), Color(0.85, 0.9, 0.92)],
	[Color(0.3, 0.55, 0.25), Color(0.55, 0.45, 0.3)],
	[Color(0.8, 0.65, 0.35), Color(0.55, 0.35, 0.2)],
	[Color(0.6, 0.18, 0.08), Color(0.08, 0.06, 0.06)],
]

## Per liquid: the sea color, how strongly it glows, and how much of the globe it covers.
## A sea level of 0 means no sea: every point of the noise lies above it.
const SEAS := {
	"water": {"color": Color(0.1, 0.3, 0.75), "emission": 0.0, "level": 0.5},
	"ammonia": {"color": Color(0.65, 0.85, 0.6), "emission": 0.0, "level": 0.5},
	"methane": {"color": Color(0.55, 0.35, 0.15), "emission": 0.0, "level": 0.5},
	"molten_rock": {"color": Color(1.0, 0.45, 0.05), "emission": 1.5, "level": 0.45},
	"none": {"color": Color(0.0, 0.0, 0.0), "emission": 0.0, "level": 0.0},
}

const HAZE_COLOR := Color(0.6, 0.8, 1.0)
const AURORA_COLOR := Color(0.3, 1.0, 0.6)
const AURORA_FROM_RADIATION := 3

## Light 0 gives a dim sun and a near-black night; light 4 a bright sun and a lit night.
const SUN_ENERGY_MIN := 0.4
const SUN_ENERGY_STEP := 0.4
const NIGHT_LIGHT_MIN := 0.02
const NIGHT_LIGHT_STEP := 0.03

## Gravity 0 gives tall, rough relief; gravity 4 flat, smooth ground.
const RELIEF_HEIGHT_MAX := 0.15
const RELIEF_HEIGHT_MIN := 0.01
const RELIEF_GAIN_MAX := 0.65
const RELIEF_GAIN_MIN := 0.35

## Kept small so the shader's noise stays precise on a phone GPU.
const NOISE_OFFSET_RANGE := 10000
const NOISE_OFFSET_SCALE := 0.01


static func params(planet_dict: Dictionary, world_seed: int) -> Dictionary:
	var palette: Array = LAND_PALETTE[int(planet_dict["temperature"])]
	var sea: Dictionary = SEAS[planet_dict["liquid"]]
	var light: int = planet_dict["light"]
	var flatness: float = planet_dict["gravity"] / LEVEL_MAX
	var radiation: int = planet_dict["radiation"]
	var aurora := 0.0
	if radiation >= AURORA_FROM_RADIATION:
		aurora = (radiation - AURORA_FROM_RADIATION + 1) / (LEVEL_MAX - AURORA_FROM_RADIATION + 1)
	return {
		"land_low_color": palette[0],
		"land_high_color": palette[1],
		"sea_color": sea["color"],
		"sea_emission": sea["emission"],
		"sea_level": sea["level"],
		"sun_energy": SUN_ENERGY_MIN + SUN_ENERGY_STEP * light,
		"night_light": NIGHT_LIGHT_MIN + NIGHT_LIGHT_STEP * light,
		"haze_color": HAZE_COLOR,
		"haze_strength": planet_dict["atmosphere"] / LEVEL_MAX,
		"aurora_color": AURORA_COLOR,
		"aurora_strength": aurora,
		"relief_height": lerpf(RELIEF_HEIGHT_MAX, RELIEF_HEIGHT_MIN, flatness),
		"relief_gain": lerpf(RELIEF_GAIN_MAX, RELIEF_GAIN_MIN, flatness),
		"noise_offset": _noise_offset(world_seed),
	}


static func _noise_offset(world_seed: int) -> Vector3:
	var rng := SeedRng.new(SeedRng.derive(world_seed, "globe"))
	return (
		Vector3(
			rng.next_int(NOISE_OFFSET_RANGE),
			rng.next_int(NOISE_OFFSET_RANGE),
			rng.next_int(NOISE_OFFSET_RANGE),
		)
		* NOISE_OFFSET_SCALE
	)
