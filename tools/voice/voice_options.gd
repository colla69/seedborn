## The options of the voice tool (make_voice.gd), read from its --name=value arguments.
## Plain data, no nodes, so it is tested without Kokoro, a key or a network.
##
##   var options := VoiceOptions.parse(OS.get_cmdline_user_args())
##   if not options["error"].is_empty():
##       printerr(options["error"])
extends RefCounted

const KOKORO := "kokoro"
const ELEVENLABS := "elevenlabs"
## The model each engine uses when --model is not given. Kokoro's is the stem of the
## model file that kokoro_say.py loads.
const DEFAULT_MODELS := {KOKORO: "kokoro-v1.0", ELEVENLABS: "eleven_multilingual_v2"}
const NO_LIMIT := -1
const DEFAULT_PYTHON := "python3"
const DEFAULT_KOKORO_DIR := "~/.cache/seedborn/kokoro"


## engine, voice, model, limit, dry_run, preview, python, kokoro_dir, and error, which is
## empty when the options can be used.
static func parse(raw: PackedStringArray) -> Dictionary:
	var args := _pairs(raw)
	var engine := str(args.get("engine", KOKORO))
	var options := {
		"engine": engine,
		"voice": str(args.get("voice", "")),
		"model": str(args.get("model", DEFAULT_MODELS.get(engine, ""))),
		"limit": int(args.get("limit", NO_LIMIT)),
		"dry_run": args.has("dry-run"),
		"preview": args.has("preview"),
		"python": str(args.get("python", DEFAULT_PYTHON)),
		"kokoro_dir": _expand_home(str(args.get("kokoro-dir", DEFAULT_KOKORO_DIR))),
	}
	options["error"] = _error(options)
	return options


static func _error(options: Dictionary) -> String:
	if not DEFAULT_MODELS.has(options["engine"]):
		return "unknown --engine=%s, use kokoro or elevenlabs." % options["engine"]
	if options["preview"] and options["engine"] != KOKORO:
		return "--preview only works with --engine=kokoro."
	# The voice is part of each file's fingerprint, so even a dry run needs it.
	if options["voice"].is_empty() and not options["preview"]:
		return "pass --voice=<voice>, such as --voice=af_heart for Kokoro."
	return ""


## --name=value pairs; a bare --name is true.
static func _pairs(raw: PackedStringArray) -> Dictionary:
	var args := {}
	for arg: String in raw:
		var pair := arg.trim_prefix("--").split("=", true, 1)
		args[pair[0]] = pair[1] if pair.size() > 1 else true
	return args


static func _expand_home(path: String) -> String:
	if path.begins_with("~/"):
		return OS.get_environment("HOME").path_join(path.substr(2))
	return path
