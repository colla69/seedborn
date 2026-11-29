extends "res://tests/test_case.gd"

const Analyze := preload("res://tools/voice_speed/analyze.gd")
const RATE := 44100


func test_reads_the_pitch_of_a_voice_like_tone() -> void:
	var result := Analyze.measure(_tone(150.0, 1.0), RATE)
	assert_true(absf(result.pitch_hz - 150.0) < 4.0, "pitch %.1f Hz, not 150" % result.pitch_hz)


func test_a_tone_half_again_as_high_reads_half_again_as_high() -> void:
	var low: float = Analyze.measure(_tone(140.0, 1.0), RATE).pitch_hz
	var high: float = Analyze.measure(_tone(210.0, 1.0), RATE).pitch_hz
	assert_true(absf(high / low - 1.5) < 0.04, "ratio %.3f, not 1.5" % (high / low))


func test_speech_length_leaves_out_the_silence_around_it() -> void:
	var result := Analyze.measure(_tone(150.0, 2.0, 0.5), RATE)
	# A frame that only touches the tone counts as loud, so each end may add one frame.
	var frame: float = float(Analyze.FRAME) / Analyze.ANALYSIS_RATE
	var error := absf(result.seconds - 2.0)
	assert_true(error <= 2 * frame, "length %.2f s, not 2" % result.seconds)


func test_wav_samples_are_read_back_as_written() -> void:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.stereo = true
	var data := PackedByteArray()
	data.resize(8)
	data.encode_s16(0, 16384)
	data.encode_s16(2, 0)
	data.encode_s16(4, -32768)
	data.encode_s16(6, -32768)
	stream.data = data
	assert_eq(Analyze.mono_samples(stream), PackedFloat32Array([0.25, -1.0]))


## A tone with falling harmonics, as a voiced sound has, between two stretches of
## silence of the given length.
func _tone(hz: float, seconds: float, silence: float = 0.0) -> PackedFloat32Array:
	var samples := PackedFloat32Array()
	var quiet := roundi(silence * RATE)
	var loud := roundi(seconds * RATE)
	samples.resize(quiet * 2 + loud)
	for index: int in loud:
		var phase := TAU * hz * index / RATE
		samples[quiet + index] = 0.5 * sin(phase) + 0.3 * sin(2.0 * phase) + 0.15 * sin(3.0 * phase)
	return samples
