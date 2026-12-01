## Makes the narrator's audio files: one compressed file per spoken line, named by the
## line's id, in assets/voice/. It reads every spoken line of data/threads.json and has
## a text-to-speech engine speak each line whose file is missing or out of date (see
## voice_build.gd). The owner runs it; the game ships what it made.
##
## The engine is Kokoro by default: a free model (Apache 2.0) that runs on this machine,
## with no key and no network. ElevenLabs stays as --engine=elevenlabs.
##
## Setup for Kokoro, once:
##   pip install kokoro-onnx soundfile        # in a venv if you like, see --python
##   install ffmpeg                           # turns Kokoro's WAV into MP3
##   mkdir -p ~/.cache/seedborn/kokoro && cd ~/.cache/seedborn/kokoro
##   URL=https://github.com/thewh1teagle/kokoro-onnx/releases/download/model-files-v1.0
##   curl -LO $URL/kokoro-v1.0.onnx && curl -LO $URL/voices-v1.0.bin
##
## Pick a voice by ear: --preview speaks the first 3 lines in several voices, into
## build/voice-preview/<voice>/.
##   ./scripts/godot.sh --headless --path . --script res://tools/voice/make_voice.gd -- --preview
##
## Then make every line, and import, so the game finds the new files:
##   ./scripts/godot.sh --headless --path . --script res://tools/voice/make_voice.gd -- \
##       --voice=<voice> [--limit=N] [--dry-run]
##   ./scripts/godot.sh --headless --path . --import
##
## --dry-run lists what it would make and needs neither Kokoro nor a key. --limit=N makes
## at most N files. --python=<path> picks the Python that has Kokoro, such as a venv's.
## --kokoro-dir=<dir> is where the model files are (default ~/.cache/seedborn/kokoro).
## With --engine=elevenlabs, the key comes from the environment variable
## ELEVENLABS_API_KEY and is never written anywhere; --voice is an ElevenLabs voice id and
## --model=<id> picks another ElevenLabs model.
extends SceneTree

const VoiceLines := preload("res://src/audio/voice_lines.gd")
const VoiceBuild := preload("res://tools/voice/voice_build.gd")
const VoiceOptions := preload("res://tools/voice/voice_options.gd")

const KEY_VARIABLE := "ELEVENLABS_API_KEY"
const URL := "https://api.elevenlabs.io/v1/text-to-speech/%s?output_format=mp3_44100_64"
const KOKORO_HELPER := "res://tools/voice/kokoro_say.py"
const KOKORO_WAV := "user://kokoro_line.wav"
const KOKORO_TEXT := "user://kokoro_line.txt"
const PREVIEW_DIR := "res://build/voice-preview"
const PREVIEW_LINES := 3
const COMMAND_NOT_FOUND := 127
## Kokoro's English voices, mixed female (f) and male (m), American (a) and British (b).
const PREVIEW_VOICES: Array[String] = [
	"af_heart",
	"af_bella",
	"bf_emma",
	"bf_isabella",
	"am_michael",
	"am_fenrir",
	"bm_george",
	"bm_fable",
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var options := VoiceOptions.parse(OS.get_cmdline_user_args())
	var key := OS.get_environment(KEY_VARIABLE)
	if options["error"].is_empty() and options["engine"] == VoiceOptions.ELEVENLABS:
		if key.is_empty() and not options["dry_run"]:
			options["error"] = "set %s for --engine=elevenlabs." % KEY_VARIABLE
	if not options["error"].is_empty():
		printerr("make_voice: " + options["error"])
		quit(2)
		return
	if options["preview"]:
		quit(_preview(options))
		return
	var lines := VoiceLines.all(VoiceLines.THREADS_PATH)
	var manifest := VoiceBuild.read_manifest(VoiceBuild.MANIFEST_PATH)
	var missing := VoiceBuild.to_make(lines, manifest, VoiceLines.AUDIO_DIR, options)
	print("%d of %d lines to make." % [missing.size(), lines.size()])
	if options["dry_run"]:
		for line: Dictionary in missing:
			print("%s\t%s" % [line["id"], line["text"]])
		quit(0)
		return
	if options["engine"] == VoiceOptions.KOKORO and not _kokoro_ready(options):
		quit(2)
		return
	if options["limit"] != VoiceOptions.NO_LIMIT:
		missing = missing.slice(0, options["limit"])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(VoiceLines.AUDIO_DIR))
	var failed := 0
	for line: Dictionary in missing:
		var path := ProjectSettings.globalize_path(VoiceLines.audio_path(line["id"]))
		if await _make(line, options, key, path):
			manifest[line["id"]] = VoiceBuild.fingerprint(line, options)
			# After each file, so a stopped run keeps what it made.
			VoiceBuild.write_manifest(VoiceBuild.MANIFEST_PATH, manifest)
		else:
			failed += 1
	print("Made %d, failed %d." % [missing.size() - failed, failed])
	quit(1 if failed > 0 else 0)


## Speaks the same few lines in each preview voice. Returns the exit code.
func _preview(options: Dictionary) -> int:
	if not _kokoro_ready(options):
		return 2
	var lines := VoiceLines.all(VoiceLines.THREADS_PATH).slice(0, PREVIEW_LINES)
	var root_dir := ProjectSettings.globalize_path(PREVIEW_DIR)
	DirAccess.make_dir_recursive_absolute(root_dir)
	# Keeps Godot from importing the preview, so an export does not ship it.
	FileAccess.open(root_dir.path_join(".gdignore"), FileAccess.WRITE).store_string("")
	var failed := 0
	for voice: String in PREVIEW_VOICES:
		var dir := root_dir.path_join(voice)
		DirAccess.make_dir_recursive_absolute(dir)
		for line: Dictionary in lines:
			var path := dir.path_join("%s.%s" % [line["id"], VoiceLines.AUDIO_EXTENSION])
			if not _make_kokoro(line, voice, options, path):
				failed += 1
	print("Preview in %s, failed %d." % [root_dir, failed])
	return 1 if failed > 0 else 0


func _make(line: Dictionary, options: Dictionary, key: String, path: String) -> bool:
	if options["engine"] == VoiceOptions.KOKORO:
		return _make_kokoro(line, options["voice"], options, path)
	return await _make_elevenlabs(line, options, key, path)


## Whether Python, Kokoro, its model files and ffmpeg are there; if not, says what to
## install.
func _kokoro_ready(options: Dictionary) -> bool:
	var output: Array = []
	var code := OS.execute(options["python"], _kokoro_args(options, ["--check"]), output, true)
	# -1: Godot could not start it; 127: the shell Godot starts it with found no such file.
	if code == -1 or code == COMMAND_NOT_FOUND:
		printerr(
			(
				"make_voice: cannot start %s. Install Python 3, or pass --python=<path>."
				% options["python"]
			)
		)
		return false
	if code != 0:
		printerr("make_voice: " + "".join(output).strip_edges())
		return false
	if OS.execute("ffmpeg", ["-version"]) != 0:
		printerr("make_voice: ffmpeg is missing. Install ffmpeg; it turns WAV into MP3.")
		return false
	return true


func _make_kokoro(line: Dictionary, voice: String, options: Dictionary, path: String) -> bool:
	var wav := ProjectSettings.globalize_path(KOKORO_WAV)
	# In a file, not an argument: Godot passes arguments through a shell, which would read
	# quotes and $ in the text.
	FileAccess.open(KOKORO_TEXT, FileAccess.WRITE).store_string(line["text"])
	var text := ProjectSettings.globalize_path(KOKORO_TEXT)
	var output: Array = []
	var args := _kokoro_args(options, ["--voice=" + voice, "--out=" + wav, "--text-file=" + text])
	if OS.execute(options["python"], args, output, true) != 0:
		printerr("%s: Kokoro failed: %s" % [line["id"], "".join(output).right(300)])
		return false
	var mp3 := ["-y", "-loglevel", "error", "-i", wav, "-ac", "1", "-b:a", "64k", path]
	if OS.execute("ffmpeg", mp3, output, true) != 0:
		printerr("%s: ffmpeg failed: %s" % [line["id"], "".join(output).right(300)])
		return false
	print("made %s with %s" % [line["id"], voice])
	return true


func _kokoro_args(options: Dictionary, extra: Array[String]) -> PackedStringArray:
	var args := PackedStringArray(
		[
			ProjectSettings.globalize_path(KOKORO_HELPER),
			"--model-dir=" + str(options["kokoro_dir"]),
			"--model=" + str(options["model"]),
		]
	)
	args.append_array(extra)
	return args


func _make_elevenlabs(line: Dictionary, options: Dictionary, key: String, path: String) -> bool:
	var request := HTTPRequest.new()
	root.add_child(request)
	var headers := PackedStringArray(
		["xi-api-key: " + key, "Content-Type: application/json", "Accept: audio/mpeg"]
	)
	var body := JSON.stringify({"text": line["text"], "model_id": options["model"]})
	request.request(URL % options["voice"].uri_encode(), headers, HTTPClient.METHOD_POST, body)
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
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(data)
	print("made %s" % line["id"])
	return true
