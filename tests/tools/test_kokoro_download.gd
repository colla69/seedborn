extends "res://tests/test_case.gd"

## The model from model-files-v1.1 fails on every line with kokoro-onnx 0.4.7, so both
## places that tell the owner where to download the model files must name model-files-v1.0.
const SOURCES: Array[String] = [
	"res://tools/voice/kokoro_say.py",
	"res://tools/voice/make_voice.gd",
]
const RELEASES := "https://github.com/thewh1teagle/kokoro-onnx/releases/download/"
const WORKING_RELEASE := "model-files-v1.0"


func test_every_download_link_names_the_release_that_works() -> void:
	for path: String in SOURCES:
		var text := FileAccess.get_file_as_string(path)
		var links := text.split(RELEASES)
		assert_true(links.size() > 1, "%s has a download link" % path)
		for index: int in range(1, links.size()):
			assert_true(
				links[index].begins_with(WORKING_RELEASE), "%s: %s" % [path, links[index].left(30)]
			)
