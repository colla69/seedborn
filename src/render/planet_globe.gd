## A slowly turning planet globe drawn from a planet's dials.
##
##   var globe := PlanetGlobeScene.instantiate()
##   add_child(globe)
##   globe.show_planet(planet.to_dict(), world_seed)
extends Node3D

const GlobeParams := preload("res://src/render/globe_params.gd")

## Radians per second around the globe's axis.
const SPIN_SPEED := 0.15
## Values that set the light node, not the shader.
const LIGHT_KEYS: Array[String] = ["sun_energy"]


func _ready() -> void:
	get_viewport().size_changed.connect(_fit_view)
	_fit_view()


func _process(delta: float) -> void:
	turn(SPIN_SPEED * delta)


## Turns the globe around its axis, such as when the player drags it.
func turn(radians: float) -> void:
	($Globe as MeshInstance3D).rotate_y(radians)


## Works before the globe enters the tree too, so a caller can set it up first.
func show_planet(planet_dict: Dictionary, world_seed: int) -> void:
	var values := GlobeParams.params(planet_dict, world_seed)
	var material: ShaderMaterial = ($Globe as MeshInstance3D).material_override
	for key: String in values:
		if key not in LIGHT_KEYS:
			material.set_shader_parameter(key, values[key])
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
