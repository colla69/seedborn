## What the voice tool (make_voice.gd) has to make: the spoken lines whose audio file is
## missing or was made from another text, voice or model. A manifest beside the files,
## manifest.json, keeps for each id a fingerprint of what its file was made from.
## Plain data, no nodes, so it is tested without a key or a network.
##
##   var lines := VoiceLines.all(VoiceLines.THREADS_PATH)
##   var manifest := VoiceBuild.read_manifest(VoiceBuild.MANIFEST_PATH)
##   var dir := VoiceLines.AUDIO_DIR
##   for line: Dictionary in VoiceBuild.to_make(lines, manifest, dir, "voice", "model"):
##       print(line["id"])
extends RefCounted

const VoiceLines := preload("res://src/audio/voice_lines.gd")
const MANIFEST_PATH := VoiceLines.AUDIO_DIR + "/manifest.json"


## The lines whose file in audio_dir is missing, or whose fingerprint in manifest is not
## that of their text with this voice and model.
static func to_make(
	lines: Array[Dictionary], manifest: Dictionary, audio_dir: String, voice: String, model: String
) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for line: Dictionary in lines:
		var path := "%s/%s.%s" % [audio_dir, line["id"], VoiceLines.AUDIO_EXTENSION]
		var made: bool = (
			FileAccess.file_exists(path)
			and manifest.get(line["id"], "") == fingerprint(line, voice, model)
		)
		if not made:
			found.append(line)
	return found


static func fingerprint(line: Dictionary, voice: String, model: String) -> String:
	return ("%s|%s|%s" % [voice, model, line["text"]]).sha256_text()


## id → fingerprint, or empty when there is no manifest yet.
static func read_manifest(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}


static func write_manifest(path: String, manifest: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest, "\t", true))
