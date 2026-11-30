## Plays one speech clip at each speed in SPEEDS, raising the player's pitch_scale and
## lowering the pitch back with an AudioEffectPitchShift on its own bus (issue #115).
## Not part of the game: no export preset of the game ships it.
##
## Desktop: ./scripts/godot.sh --headless --path . res://tools/voice_speed/voice_speed_test.tscn
##     -- --out=build/voice_speed/desktop
## writes one WAV per speed, recorded from the master bus. Web: see voice_speed.spec.mjs.
## The user argument --playback=sample|stream picks the player's playback type, which
## only matters on the web.
extends Control

const CLIP := preload("res://assets/test/speech_owl.mp3")
const SPEEDS: Array[float] = [1.0, 1.25, 1.5]
const BUS := "VoiceSpeedTest"

var _player := AudioStreamPlayer.new()
var _record := AudioEffectRecord.new()
var _shift := AudioEffectPitchShift.new()
var _label := Label.new()
var _out_dir := ""
var _started := false


func _ready() -> void:
	_label.text = "Tap to play the clip at 1×, 1.25× and 1.5×."
	add_child(_label)
	_add_buses()
	_player.stream = CLIP
	_player.bus = BUS
	var args := _user_args()
	_out_dir = str(args.get("out", ""))
	if args.get("playback", "") == "sample":
		_player.playback_type = AudioServer.PLAYBACK_TYPE_SAMPLE
	elif args.get("playback", "") == "stream":
		_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(_player)
	_publish({"ready": true})
	# A browser plays sound only after a tap, so the web build waits for one.
	if not OS.has_feature("web"):
		_play_all()


## _input, not _unhandled_input: this full-screen Control takes every click itself.
func _input(event: InputEvent) -> void:
	var pressed := event is InputEventMouseButton or event is InputEventScreenTouch
	if pressed and event.is_pressed():
		_play_all()


func _play_all() -> void:
	if _started:
		return
	_started = true
	for speed: float in SPEEDS:
		await _play_once(speed, "speed_%.2f" % speed, 1.0 / speed)
	# The control: the same speed-up with no correction must sound higher.
	await _play_once(SPEEDS[-1], "speed_%.2f_uncorrected" % SPEEDS[-1], 1.0)
	_label.text = "Done."
	_publish({"ready": true, "done": true})
	if not _out_dir.is_empty():
		get_tree().quit()


func _play_once(speed: float, take: String, correction: float) -> void:
	_label.text = "Playing %s" % take
	_publish({"ready": true, "playing": take})
	_player.pitch_scale = speed
	_shift.pitch_scale = correction
	_record.set_recording_active(true)
	_player.play()
	await _player.finished
	# The pitch shift holds back about one FFT window, so let its tail out.
	await get_tree().create_timer(0.3).timeout
	_record.set_recording_active(false)
	_save(_record.get_recording(), take)
	await get_tree().create_timer(0.5).timeout


func _add_buses() -> void:
	AudioServer.add_bus()
	var voice := AudioServer.bus_count - 1
	AudioServer.set_bus_name(voice, BUS)
	AudioServer.set_bus_send(voice, "Master")
	AudioServer.add_bus_effect(voice, _shift)
	AudioServer.add_bus_effect(0, _record)


func _save(recording: AudioStreamWAV, take: String) -> void:
	if _out_dir.is_empty() or recording == null:
		return
	DirAccess.make_dir_recursive_absolute(_out_dir)
	recording.save_to_wav("%s/%s.wav" % [_out_dir, take])


## The user arguments after "--" as a dictionary: --name=value gives name: value.
static func _user_args() -> Dictionary:
	var args := {}
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=", true, 1)
		args[parts[0]] = parts[1] if parts.size() > 1 else ""
	return args


## Tells a browser test how far the scene is, in window.__voiceSpeedTest.
static func _publish(state: Dictionary) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.__voiceSpeedTest = %s;" % JSON.stringify(state), true)
