extends "res://tests/test_case.gd"

const CreatureVolume := preload("res://src/render/creature_volume.gd")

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


func test_the_three_samples_are_named_after_their_traits_and_hold_whole_rows() -> void:
	var names: Array[String] = []
	var types := {}
	for sample: Dictionary in CreatureVolume.samples():
		names.append(sample["name"])
		var creature := CreatureVolume.from_json(sample)
		assert_eq((creature["features"] as PackedFloat32Array).size(), CreatureVolume.FEATURES)
		assert_eq((creature["land"] as Array).size(), 3)
		for row: Array in creature["primitives"]:
			assert_eq(row.size(), CreatureVolume.ROW_FLOATS)
			types[int(row[0])] = true
	assert_eq(
		names,
		[
			"Strong Legs, Big Eyes, Sun Skin",
			"Tool Hands, Hawk Sight, Blood Rush",
			"Eight Legs, Long Whiskers, Woolly Coat",
		]
	)
	assert_true(types.keys().size() > 1, "the samples mix primitive types: %s" % [types.keys()])


## The sketch turns a colour into linear light with the power 2.2, so the port does too.
func test_colours_reach_the_shader_in_the_sketchs_linear_light() -> void:
	var material := CreatureVolume.material(CreatureVolume.from_json(CreatureVolume.samples()[0]))
	var skin: Vector3 = material.get_shader_parameter("sk")
	assert_true(
		skin.is_equal_approx(
			Vector3(pow(0x6f / 255.0, 2.2), pow(0xae / 255.0, 2.2), pow(0x8a / 255.0, 2.2))
		)
	)
	assert_eq(material.get_shader_parameter("N"), 46)
	assert_eq(material.get_shader_parameter("cam"), Vector3(-0.02, 0.8, 1.42))


## The shader spreads the creature over the picture it draws into, so a smaller picture,
## as a browser test asks for, shows the whole creature too.
func test_the_shader_reads_the_size_of_the_picture() -> void:
	var creature := CreatureVolume.from_json(CreatureVolume.samples()[0])
	assert_eq(
		CreatureVolume.material(creature).get_shader_parameter("R"), Vector2(CreatureVolume.SIZE)
	)
	assert_eq(
		CreatureVolume.material(creature, Vector2i(96, 96)).get_shader_parameter("R"),
		Vector2(96, 96)
	)


## A plain rectangle, as a renderer that cannot run the shader leaves, is no drawing.
func test_a_plain_picture_does_not_count_as_drawn() -> void:
	var plain := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	plain.fill(Color.WHITE)
	assert_true(not CreatureVolume.drew_something(plain))
	assert_true(not CreatureVolume.drew_something(null))
	var drawn := plain.duplicate() as Image
	drawn.set_pixel(0, 0, Color(0.2, 0.3, 0.2))
	assert_true(CreatureVolume.drew_something(drawn))


func _row(type: int) -> Array:
	var row: Array = [float(type)]
	for i: int in range(1, CreatureVolume.ROW_FLOATS):
		row.append(type * 100.0 + i * 0.25)
	return row
