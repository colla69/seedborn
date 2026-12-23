extends Node
## The frame times of the last WINDOW_SECONDS, for the report on the Debug screen, and the
## slowest frame since the start. A ring of fixed size, so a frame allocates nothing.
##
##   var log := FrameLog.new(game)
##   add_child(log)
##   var stats := log.stats()  # {"median_ms", "slowest_ms", "slow_count", ...}

const WINDOW_SECONDS := 10.0
## Enough for 10 seconds at 144 frames a second. Older frames are overwritten.
const CAPACITY := 1440
const SLOW_FRAME_MS := 33.0
const MS_PER_SECOND := 1000.0

## The meta on the game that keeps the slowest frame while another screen shows the game.
const SLOWEST_META := &"slowest_frame"

## The slowest frame since the game started, in ms, and the turn it fell on.
var slowest_ever_ms := 0.0
var slowest_ever_turn := 0

var _game: RefCounted
var _seconds := PackedFloat64Array()
## When each frame ended, in seconds since the log started.
var _ends := PackedFloat64Array()
var _next := 0
var _count := 0
var _now := 0.0
var _entered := false


## game gives the turn of the slowest frame, and keeps the slowest frame from one map
## screen to the next; null leaves the turn at 0.
func _init(game: RefCounted = null) -> void:
	_game = game
	_seconds.resize(CAPACITY)
	_ends.resize(CAPACITY)
	if _game != null:
		var slowest: Array = _game.get_meta(SLOWEST_META, [0.0, 0])
		slowest_ever_ms = slowest[0]
		slowest_ever_turn = slowest[1]


func _exit_tree() -> void:
	if _game != null:
		_game.set_meta(SLOWEST_META, [slowest_ever_ms, slowest_ever_turn])


func _enter_tree() -> void:
	_entered = true


func _process(delta: float) -> void:
	# The first frame holds the build of the screen, not the game.
	if _entered:
		_entered = false
		return
	add(delta, 0 if _game == null else _game.turn)


## Logs a frame of this many seconds, on this turn.
func add(seconds: float, turn: int) -> void:
	_now += seconds
	_seconds[_next] = seconds
	_ends[_next] = _now
	_next = (_next + 1) % CAPACITY
	_count = mini(_count + 1, CAPACITY)
	var ms := seconds * MS_PER_SECOND
	if ms > slowest_ever_ms:
		slowest_ever_ms = ms
		slowest_ever_turn = turn


## The frames of the last WINDOW_SECONDS: {"median_ms", "slowest_ms", "slow_count"
## (frames over SLOW_FRAME_MS)}, with "slowest_ever_ms" and "slowest_ever_turn". Zeros
## when the window holds no frame.
func stats() -> Dictionary:
	var window: Array[float] = []
	for back: int in _count:
		var index := posmod(_next - 1 - back, CAPACITY)
		if _ends[index] <= _now - WINDOW_SECONDS:
			break
		window.append(_seconds[index] * MS_PER_SECOND)
	window.sort()
	var slow := 0
	for ms: float in window:
		if ms > SLOW_FRAME_MS:
			slow += 1
	return {
		"median_ms": 0.0 if window.is_empty() else _median(window),
		"slowest_ms": 0.0 if window.is_empty() else window[-1],
		"slow_count": slow,
		"slowest_ever_ms": slowest_ever_ms,
		"slowest_ever_turn": slowest_ever_turn,
	}


static func _median(sorted: Array[float]) -> float:
	var middle := floori(sorted.size() / 2.0)
	if sorted.size() % 2 == 1:
		return sorted[middle]
	return (sorted[middle - 1] + sorted[middle]) / 2.0
