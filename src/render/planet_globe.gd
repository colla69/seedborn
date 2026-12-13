## A slowly turning planet globe: the region map's biomes, lit by the planet's dials.
##
##   var globe := PlanetGlobeScene.instantiate()
##   add_child(globe)
##   globe.show_planet(planet, world_seed, region_map, game.populations.keys())
extends Node3D

## The globe turned by this many radians, by a drag or by its spin.
signal turned(radians: float)

const GlobeParams := preload("res://src/render/globe_params.gd")
const GlobeMap := preload("res://src/render/globe_map.gd")
const PlanetPalettes := preload("res://src/render/planet_palettes.gd")
const GlobeFacing := preload("res://src/render/globe_facing.gd")

## Radians per second around the globe's axis.
const SPIN_SPEED := 0.15

## False on a globe the player turns to a spot, such as the map's: it holds still.
var spins := true


func _ready() -> void:
	get_viewport().size_changed.connect(_fit_view)
	_fit_view()


func _process(delta: float) -> void:
	if spins:
		turn(SPIN_SPEED * delta)


## Sets the globe to a turn of GlobeFacing, Vector2(yaw, pitch).
func face(turn_to: Vector2) -> void:
	($Globe as MeshInstance3D).basis = GlobeFacing.basis(turn_to)


## Turns the globe around its axis, such as when the player drags it.
func turn(radians: float) -> void:
	($Globe as MeshInstance3D).rotate_y(radians)
	turned.emit(radians)


## Works before the globe enters the tree too, so a caller can set it up first. The hexes
## in lived_ids, where the species lives, show lighter.
func show_planet(
	planet: RefCounted, world_seed: int, region_map: RefCounted, lived_ids: Array = []
) -> void:
	var values := GlobeParams.params(planet.to_dict(), world_seed)
	var material: ShaderMaterial = ($Globe as MeshInstance3D).material_override
	# GlobeParams also holds the planet tint for the app's theme, which the shader lacks.
	var uniforms := {}
	for uniform: Dictionary in material.shader.get_shader_uniform_list():
		uniforms[uniform["name"]] = true
	for key: String in values:
		if uniforms.has(key):
			material.set_shader_parameter(key, values[key])
	var image := GlobeMap.image(region_map, lived_ids, PlanetPalettes.base_colors(planet))
	material.set_shader_parameter("biome_map", ImageTexture.create_from_image(image))
	material.set_shader_parameter("sea_level", GlobeMap.sea_level(region_map, planet))
	($Sun as DirectionalLight3D).light_energy = values["sun_energy"]


## The camera keeps its field of view along the view's shorter side, so the globe fits
## whole in a tall phone view and in a wide desktop window alike.
func _fit_view() -> void:
	var size := get_viewport().get_visible_rect().size
	var camera := $Camera as Camera3D
	if size.x > size.y:
		camera.keep_aspect = Camera3D.KEEP_HEIGHT
	else:
		camera.keep_aspect = Camera3D.KEEP_WIDTH
