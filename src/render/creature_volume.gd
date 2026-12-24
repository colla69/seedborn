## Draws one creature as a single soft body, with creature_volume.gdshader, into a picture
## of SIZE. The drawing is rendered once and kept as an ImageTexture, so a creature that
## does not change costs nothing after it. A creature is a Dictionary:
##   primitives  Array of rows of ROW_FLOATS numbers, in the layout of data_image()
##   features    the 16 feature values of the sketch's Beast
##   skin, belly, dark  Color
##   land        Array of three Color, from the sky down to the ground
##   camera      Vector3: x, y and zoom
##
##   var creature := CreatureVolume.from_json(CreatureVolume.samples()[0])
##   var picture: Texture2D = await CreatureVolume.draw(self, creature)
##   if picture == null:
##       show_that_this_renderer_cannot_draw_it()
extends RefCounted

const SHADER := preload("res://src/render/creature_volume.gdshader")
const SAMPLES_PATH := "res://data/creature_samples.json"
const SIZE := Vector2i(720, 720)
## Texels in one row of the data image, each of four numbers: one row per primitive.
const TEXELS := 5
const ROW_FLOATS := TEXELS * 4
const FEATURES := 16
## The sketch turns its colours into linear light with this power, not the sRGB curve.
const GAMMA := 2.2


## The three creatures saved from the sketch by tools/creature_samples.mjs, as in the file.
static func samples() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string(SAMPLES_PATH))


## A creature of the form above, from one entry of data/creature_samples.json.
static func from_json(sample: Dictionary) -> Dictionary:
	var colors: Dictionary = sample["colors"]
	var land: Array[Color] = []
	for hex: String in colors["land"]:
		land.append(Color.html(hex))
	var camera: Array = sample["camera"]
	return {
		"name": sample["name"],
		"primitives": sample["primitives"],
		"features": PackedFloat32Array(sample["features"]),
		"skin": Color.html(colors["skin"]),
		"belly": Color.html(colors["belly"]),
		"dark": Color.html(colors["dark"]),
		"land": land,
		"camera": Vector3(camera[0], camera[1], camera[2]),
	}


## False where nothing is drawn at all, such as a headless run: the page then says so.
static func can_draw() -> bool:
	return DisplayServer.get_name() != "headless"


## Renders creature in a SubViewport added to parent, reads the pixels back, so the
## graphics chip has really finished, and frees the viewport. Gives null when the renderer
## drew nothing, such as when it cannot run the shader. The picture is side × side pixels;
## the game always draws SIZE, and only a browser test asks for less.
static func draw(parent: Node, creature: Dictionary, side: int = SIZE.x) -> Texture2D:
	if not can_draw():
		return null
	var size := Vector2i(side, side)
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var canvas := ColorRect.new()
	canvas.size = Vector2(size)
	canvas.material = material(creature, size)
	viewport.add_child(canvas)
	parent.add_child(viewport)
	await RenderingServer.frame_post_draw
	# The parent may have been freed during the frame, and the viewport with it.
	if not is_instance_valid(viewport):
		return null
	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	if not drew_something(image):
		return null
	return ImageTexture.create_from_image(image)


## The shader and its uniforms for creature, drawn into a picture of size.
static func material(creature: Dictionary, size: Vector2i = SIZE) -> ShaderMaterial:
	var primitives: Array = creature["primitives"]
	var land: Array[Color] = creature["land"]
	var shader := ShaderMaterial.new()
	shader.shader = SHADER
	shader.set_shader_parameter("T", ImageTexture.create_from_image(data_image(primitives)))
	shader.set_shader_parameter("N", primitives.size())
	shader.set_shader_parameter("R", Vector2(size))
	shader.set_shader_parameter("F", creature["features"])
	shader.set_shader_parameter("sk", linear(creature["skin"]))
	shader.set_shader_parameter("be", linear(creature["belly"]))
	shader.set_shader_parameter("dk", linear(creature["dark"]))
	shader.set_shader_parameter("l0", linear(land[0]))
	shader.set_shader_parameter("l1", linear(land[1]))
	shader.set_shader_parameter("l2", linear(land[2]))
	shader.set_shader_parameter("cam", creature["camera"])
	return shader


## The primitives as the shader reads them with texelFetch: TEXELS wide, one row per
## primitive, the row's ROW_FLOATS numbers in order, four to a texel (r, g, b, a). In
## FORMAT_RGBAF, so every number keeps its full precision.
static func data_image(primitives: Array) -> Image:
	var floats := PackedFloat32Array()
	for row: Array in primitives:
		assert(row.size() == ROW_FLOATS, "a primitive has %d numbers" % ROW_FLOATS)
		floats.append_array(PackedFloat32Array(row))
	return Image.create_from_data(
		TEXELS, primitives.size(), false, Image.FORMAT_RGBAF, floats.to_byte_array()
	)


## colour in the sketch's linear light.
static func linear(colour: Color) -> Vector3:
	return Vector3(pow(colour.r, GAMMA), pow(colour.g, GAMMA), pow(colour.b, GAMMA))


## Whether image holds a drawing: the shader darkens the corners, so a renderer that drew
## nothing, or only the plain rectangle, leaves the corner and the middle alike.
static func drew_something(image: Image) -> bool:
	if image == null or image.is_empty():
		return false
	var middle := image.get_pixelv(Vector2i(Vector2(image.get_size()) * 0.5))
	return not image.get_pixel(0, 0).is_equal_approx(middle)
