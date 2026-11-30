## Makes the narrator's audio files: one compressed file per spoken line, named by the
## line's id, in assets/voice/. It reads every spoken line of data/threads.json and asks
## a text-to-speech service, ElevenLabs, for each line whose file is missing or out of
## date (see voice_build.gd). The owner runs it; the game ships what it made.
##
## The key comes from the environment variable ELEVENLABS_API_KEY and is never written
## anywhere. The voice is the id of an ElevenLabs voice, picked by ear.
##
##   ./scripts/godot.sh --headless --path . --script res://tools/voice/make_voice.gd -- \
##       --voice=<voice id> --dry-run
##   ELEVENLABS_API_KEY=... ./scripts/godot.sh --headless --path . \
##       --script res://tools/voice/make_voice.gd -- --voice=<voice id> [--limit=N]
##   ./scripts/godot.sh --headless --path . --import    # so the game finds the new files
##
## --dry-run lists what it would make and needs no key. --limit=N makes at most N files,
## to try a voice on a few lines. --model=<id> picks another ElevenLabs model.
extends SceneTree

const VoiceLines := preload("res://src/audio/voice_lines.gd")
const VoiceBuild := preload("res://tools/voice/voice_build.gd")

const KEY_VARIABLE := "ELEVENLABS_API_KEY"
const DEFAULT_MODEL := "eleven_multilingual_v2"
const URL := "https://api.elevenlabs.io/v1/text-to-speech/%s?output_format=mp3_44100_64"
const NO_LIMIT := -1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := _user_args()
	var dry_run := args.has("dry-run")
	# The voice is part of each file's fingerprint, so even a dry run needs it.
	var voice := str(args.get("voice", ""))
	var model := str(args.get("model", DEFAULT_MODEL))
	var limit := int(args.get("limit", NO_LIMIT))
	var key := OS.get_environment(KEY_VARIABLE)
	if voice.is_empty() or (key.is_empty() and not dry_run):
		printerr("make_voice: pass --voice=<voice id>, and set %s unless --dry-run." % KEY_VARIABLE)
		quit(2)
		return
	var lines := VoiceLines.all(VoiceLines.THREADS_PATH)
	var manifest := VoiceBuild.read_manifest(VoiceBuild.MANIFEST_PATH)
	var missing := VoiceBuild.to_make(lines, manifest, VoiceLines.AUDIO_DIR, voice, model)
	print("%d of %d lines to make." % [missing.size(), lines.size()])
	if dry_run:
		for line: Dictionary in missing:
			print("%s\t%s" % [line["id"], line["text"]])
		quit(0)
		return
	if limit != NO_LIMIT:
		missing = missing.slice(0, limit)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(VoiceLines.AUDIO_DIR))
	var failed := 0
	for line: Dictionary in missing:
		if await _make(line, voice, model, key):
			manifest[line["id"]] = VoiceBuild.fingerprint(line, voice, model)
			# After each file, so a stopped run keeps what it made.
			VoiceBuild.write_manifest(VoiceBuild.MANIFEST_PATH, manifest)
		else:
			failed += 1
	print("Made %d, failed %d." % [missing.size() - failed, failed])
	quit(1 if failed > 0 else 0)


func _make(line: Dictionary, voice: String, model: String, key: String) -> bool:
	var request := HTTPRequest.new()
	root.add_child(request)
	var headers := PackedStringArray(
		["xi-api-key: " + key, "Content-Type: application/json", "Accept: audio/mpeg"]
	)
	var body := JSON.stringify({"text": line["text"], "model_id": model})
	request.request(URL % voice.uri_encode(), headers, HTTPClient.METHOD_POST, body)
	var reply: Array = await request.request_completed
	request.queue_free()
	var result: int = reply[0]
	var code: int = reply[1]
	var data: PackedByteArray = reply[3]
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		printerr(
			(
				"%s: result %d, HTTP %d: %s"
				% [line["id"], result, code, data.get_string_from_utf8().left(300)]
			)
		)
		return false
	var file := FileAccess.open(VoiceLines.audio_path(line["id"]), FileAccess.WRITE)
	file.store_buffer(data)
	print("made %s" % line["id"])
	return true


## --name=value pairs after "--"; a bare --name is true.
func _user_args() -> Dictionary:
	var args := {}
	for arg: String in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=", true, 1)
		args[pair[0]] = pair[1] if pair.size() > 1 else true
	return args
