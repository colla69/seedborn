extends "res://tests/test_case.gd"

const CreatureVolume := preload("res://src/render/creature_volume.gd")
const CreatureBuild := preload("res://src/render/creature_build.gd")

const CAPSULE := 0
const ELLIPSOID := 1
const TRIANGLE := 2
const DOME := 3


## One made-up row of each type: the shader reads texel x of row i as the numbers
## 4x to 4x + 3 of primitive i, in the order r, g, b, a.
func test_the_data_image_holds_each_primitive_in_one_row_of_five_texels() -> void:
	var rows: Array = []
	for type: int in [CAPSULE, ELLIPSOID, TRIANGLE, DOME]:
		rows.append(_row(type))
	var image := CreatureVolume.data_image(rows)
	assert_eq(image.get_format(), Image.FORMAT_RGBAF)
	assert_eq(image.get_size(), Vector2i(5, 4))
	for i: int in rows.size():
		var row: Array = rows[i]
		assert_eq(
			image.get_pixel(0, i).r, float(row[0]), "texel 0 of row %d starts with its type" % i
		)
		for x: int in CreatureVolume.TEXELS:
			var texel := image.get_pixel(x, i)
			assert_eq(
				[texel.r, texel.g, texel.b, texel.a],
				[row[4 * x], row[4 * x + 1], row[4 * x + 2], row[4 * x + 3]],
				"row %d, texel %d" % [i, x]
			)


## The sketch turns a colour into linear light with the power 2.2, so the port does too.
func test_colours_reach_the_shader_in_the_sketchs_linear_light() -> void:
	var creature := _creature()
	var material := CreatureVolume.material(creature)
	var skin: Vector3 = material.get_shader_parameter("sk")
	assert_true(skin.is_equal_approx(Vector3(pow(0.5, 2.2), pow(0.6, 2.2), pow(0.4, 2.2))))
	assert_eq(material.get_shader_parameter("N"), (creature["primitives"] as Array).size())
	assert_eq(material.get_shader_parameter("cam"), creature["camera"])


## The shader spreads the creature over the picture it draws into, so a smaller picture,
## as a browser test asks for, shows the whole creature too.
func test_the_shader_reads_the_size_of_the_picture() -> void:
	var creature := _creature()
	assert_eq(
		CreatureVolume.material(creature).get_shader_parameter("R"), Vector2(CreatureVolume.SIZE)
	)
	assert_eq(
		CreatureVolume.material(creature, Vector2i(96, 96)).get_shader_parameter("R"),
		Vector2(96, 96)
	)


## Only the full view turns the camera. Every other picture, of every plan, keeps the
## identity, so it looks as before the turn existed.
func test_a_creature_without_a_turn_is_drawn_unturned() -> void:
	for plan: String in ["walker", "coil", "star", "bell", "drop"]:
		var creature := _creature(plan)
		assert_true(not creature.has("turn"), "%s: the build gives no turn" % plan)
		var turn: Basis = CreatureVolume.material(creature).get_shader_parameter("turn")
		assert_eq(turn, Basis.IDENTITY, plan)
	var turned := _creature()
	turned["turn"] = Basis(Vector3.UP, 1.0)
	assert_eq(CreatureVolume.material(turned).get_shader_parameter("turn"), Basis(Vector3.UP, 1.0))


## A plain rectangle, as a renderer that cannot run the shader leaves, is no drawing.
func test_a_plain_picture_does_not_count_as_drawn() -> void:
	var plain := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	plain.fill(Color.WHITE)
	assert_true(not CreatureVolume.drew_something(plain))
	assert_true(not CreatureVolume.drew_something(null))
	var drawn := plain.duplicate() as Image
	drawn.set_pixel(0, 0, Color(0.2, 0.3, 0.2))
	assert_true(CreatureVolume.drew_something(drawn))


## A walker with legs and eyes, in made-up colours.
func _creature(plan: String = "walker") -> Dictionary:
	var look := {
		"plan": plan,
		"traits": ["strong_legs", "big_eyes"],
		"thickness": 100,
		"length": 100,
		"eyes": "pair"
	}
	var paint := {
		"skin": Color(0.5, 0.6, 0.4),
		"belly": Color(0.8, 0.8, 0.7),
		"dark": Color(0.2, 0.25, 0.2),
		"land": [Color(0.5, 0.7, 0.9), Color(0.4, 0.5, 0.4), Color(0.3, 0.3, 0.2)] as Array[Color],
	}
	return CreatureBuild.build(look, paint)


func _row(type: int) -> Array:
	var row: Array = [float(type)]
	for i: int in range(1, CreatureVolume.ROW_FLOATS):
		row.append(type * 100.0 + i * 0.25)
	return row
