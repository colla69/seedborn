extends "res://tests/test_case.gd"

const FrameLog := preload("res://src/ui/frame_log.gd")


func test_median_slowest_and_slow_count_of_given_times() -> void:
	var frames := FrameLog.new()
	for seconds: float in [0.016, 0.050, 0.010, 0.040, 0.020]:
		frames.add(seconds, 3)
	var stats := frames.stats()
	assert_true(is_equal_approx(stats["median_ms"], 20.0), str(stats))
	assert_true(is_equal_approx(stats["slowest_ms"], 50.0), str(stats))
	assert_eq(stats["slow_count"], 2)
	assert_true(is_equal_approx(stats["slowest_ever_ms"], 50.0), str(stats))
	assert_eq(stats["slowest_ever_turn"], 3)
	frames.free()


func test_times_older_than_ten_seconds_drop_out() -> void:
	var frames := FrameLog.new()
	frames.add(0.5, 1)
	for _frame: int in 700:
		frames.add(1.0 / 60.0, 2)
	var stats := frames.stats()
	assert_true(stats["slowest_ms"] < 17.0, str(stats))
	assert_eq(stats["slow_count"], 0)
	assert_true(is_equal_approx(stats["slowest_ever_ms"], 500.0), "the slowest ever stays")
	assert_eq(stats["slowest_ever_turn"], 1)
	frames.free()


## The first frame on the map holds the build of the screen, which is not the game.
func test_the_first_frame_after_entering_the_tree_does_not_count() -> void:
	var frames := FrameLog.new()
	var root := (Engine.get_main_loop() as SceneTree).root
	root.add_child(frames)
	frames._process(0.5)
	frames._process(0.016)
	var stats := frames.stats()
	assert_true(is_equal_approx(stats["slowest_ever_ms"], 16.0), str(stats))
	frames.free()


func test_an_empty_log_gives_zeros() -> void:
	var frames := FrameLog.new()
	assert_eq(
		frames.stats(),
		{
			"median_ms": 0.0,
			"slowest_ms": 0.0,
			"slow_count": 0,
			"slowest_ever_ms": 0.0,
			"slowest_ever_turn": 0,
		}
	)
	frames.free()
