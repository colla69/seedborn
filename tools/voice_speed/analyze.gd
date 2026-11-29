## Measures how long the speech in WAV recordings lasts and how high the voice is, so a
## speed-up can be checked for a natural pitch without listening (issue #115).
## ./scripts/godot.sh --headless --path . --script res://tools/voice_speed/analyze.gd
##     -- build/voice_speed/desktop/speed_1.00.wav build/voice_speed/desktop/speed_1.50.wav
## The first file is the reference: each line gives its length and pitch against it.
extends SceneTree

## The analysis runs at a quarter of 44.1 kHz, which keeps it fast in GDScript and still
## resolves a voice's pitch to about 2 %.
const ANALYSIS_RATE := 11025
const FRAME := 512
const HOP := 256
const LOWEST_HZ := 70.0
const HIGHEST_HZ := 400.0
## A frame counts as speech when it is at least this loud, against the loudest frame.
const SPEECH_LEVEL := 0.1
## A frame is voiced when it repeats itself this well at its pitch period.
const VOICED_CORRELATION := 0.6


func _initialize() -> void:
	var paths := OS.get_cmdline_user_args()
	var reference := {}
	for path: String in paths:
		var stream := AudioStreamWAV.load_from_file(path)
		var result := measure(mono_samples(stream), stream.mix_rate)
		if reference.is_empty():
			reference = result
		print(
			(
				"%-40s speech %5.2f s (%.2f× faster)  pitch %6.1f Hz (%.2f× the first)"
				% [
					path.get_file(),
					result.seconds,
					reference.seconds / result.seconds,
					result.pitch_hz,
					result.pitch_hz / reference.pitch_hz,
				]
			)
		)
	quit()


## The speech length in seconds, from the first loud frame to the last, and the median
## pitch of the voiced frames, in Hz.
static func measure(samples: PackedFloat32Array, rate: int) -> Dictionary:
	var wave := _resample(samples, rate)
	var levels: Array[float] = []
	var loudest := 0.0
	for start: int in range(0, wave.size() - FRAME, HOP):
		var level := _rms(wave, start)
		levels.append(level)
		loudest = maxf(loudest, level)
	var first := -1
	var last := -1
	var pitches: Array[float] = []
	for index: int in levels.size():
		if levels[index] < loudest * SPEECH_LEVEL:
			continue
		if first < 0:
			first = index
		last = index
		var pitch := _pitch(wave, index * HOP)
		if pitch > 0.0:
			pitches.append(pitch)
	pitches.sort()
	return {
		"seconds": float((last - first) * HOP + FRAME) / ANALYSIS_RATE if first >= 0 else 0.0,
		"pitch_hz": pitches[pitches.size() >> 1] if not pitches.is_empty() else 0.0,
	}


## The left and right channels of a 16-bit WAV, averaged, from -1 to 1.
static func mono_samples(stream: AudioStreamWAV) -> PackedFloat32Array:
	var data := stream.data
	var channels := 2 if stream.stereo else 1
	var count := floori(data.size() / (2.0 * channels))
	var samples := PackedFloat32Array()
	samples.resize(count)
	for index: int in count:
		var total := 0.0
		for channel: int in channels:
			total += data.decode_s16((index * channels + channel) * 2)
		samples[index] = total / (channels * 32768.0)
	return samples


## Averages blocks of samples down to about ANALYSIS_RATE. The average also filters out
## most of what lies above the new rate's limit.
static func _resample(samples: PackedFloat32Array, rate: int) -> PackedFloat32Array:
	var step := maxi(1, roundi(float(rate) / ANALYSIS_RATE))
	var out := PackedFloat32Array()
	out.resize(floori(float(samples.size()) / step))
	for index: int in out.size():
		var total := 0.0
		for offset: int in step:
			total += samples[index * step + offset]
		out[index] = total / step
	return out


static func _rms(wave: PackedFloat32Array, start: int) -> float:
	var total := 0.0
	for index: int in range(start, start + FRAME):
		total += wave[index] * wave[index]
	return sqrt(total / FRAME)


## The pitch of one frame by autocorrelation, or 0 when the frame is not voiced. The
## shortest period that repeats nearly as well as the best one wins, so a voice is not
## read an octave too low.
static func _pitch(wave: PackedFloat32Array, start: int) -> float:
	var shortest := floori(ANALYSIS_RATE / HIGHEST_HZ)
	var longest := ceili(ANALYSIS_RATE / LOWEST_HZ)
	var length := FRAME - longest
	var correlations := PackedFloat32Array()
	correlations.resize(longest + 1)
	var best := 0.0
	for lag: int in range(shortest, longest + 1):
		var product := 0.0
		var energy_a := 0.0
		var energy_b := 0.0
		for index: int in range(start, start + length):
			var a := wave[index]
			var b := wave[index + lag]
			product += a * b
			energy_a += a * a
			energy_b += b * b
		var correlation := product / sqrt(energy_a * energy_b) if energy_a * energy_b > 0.0 else 0.0
		correlations[lag] = correlation
		best = maxf(best, correlation)
	if best < VOICED_CORRELATION:
		return 0.0
	for lag: int in range(shortest, longest + 1):
		if correlations[lag] >= best * 0.9 and _is_peak(correlations, lag, longest):
			return float(ANALYSIS_RATE) / lag
	return 0.0


static func _is_peak(values: PackedFloat32Array, index: int, last: int) -> bool:
	var left := values[index - 1] if index > 0 else -1.0
	var right := values[index + 1] if index < last else -1.0
	return values[index] >= left and values[index] >= right
