## The game clock: runs the inner steps of GameState on real time. advance() takes the
## real seconds that passed and runs every inner step whose years have passed, in order.
## A skip runs as GameState.end_turn() does: start_skip() with its first step, then the
## steps, then finish_skip() after its last step. The clock makes no random draw, so a
## seed plays the same game at every speed and frame rate.
##
##     var clock: RefCounted = GameClock.new(game)
##     clock.speed = GameClock.SPEED_5X
##     clock.advance(delta)
##     var shown: int = clock.shown_population(region_id)
##
## A screen that goes away keeps the clock's place in the skip with saved(), and the
## next screen on the same game picks it up with restore().
extends RefCounted

const GameState := preload("res://src/game/game_state.gd")

## How many years pass in one real second at 1×: 1,000 years in 5 minutes. The only
## number that sets how fast time runs; every rate that moves with time follows it.
const YEARS_PER_SECOND := 1000.0 / 300.0
const YEARS_PER_STEP := float(GameState.SKIP_YEARS) / GameState.SKIP_STEPS

const SPEED_PAUSED := 0
const SPEED_1X := 1
const SPEED_5X := 5
const SPEED_10X := 10
const SPEEDS: Array[int] = [SPEED_PAUSED, SPEED_1X, SPEED_5X, SPEED_10X]
## The meta on the game that keeps the clock's place while another screen shows it.
const META := &"map_clock"

## The pace at 1×. The Debug screen lets the owner try others on a phone.
var years_per_second: float = YEARS_PER_SECOND

## One of SPEEDS, the multiplier of the pace.
var speed: int = SPEED_1X:
	set(value):
		assert(SPEEDS.has(value), "speed must be one of SPEEDS")
		speed = value

## How often the next population was worked out, for the tests that guard the work.
var forecasts := 0

var _game: RefCounted
## The inner step that runs next, from 0 to GameState.SKIP_STEPS - 1.
var _next_step: int = 0
## Years passed since the last inner step.
var _years: float = 0.0
## Region id → {"from": [...], "next": int}: the population the next step gives, and what
## it was worked out from. The map asks each frame, and it changes once a step.
var _foreseen: Dictionary = {}


func _init(game: RefCounted) -> void:
	_game = game


## Moves time on by delta real seconds at the current speed, and runs each inner step
## the years cover.
func advance(delta: float) -> void:
	_years += delta * years_per_second * speed
	while _years >= YEARS_PER_STEP:
		_years -= YEARS_PER_STEP
		_run_next_step()


## The way to the next inner step, from 0 just after a step to 1 when it runs.
func fraction() -> float:
	return clampf(_years / YEARS_PER_STEP, 0.0, 1.0)


## The real seconds one inner step takes at the current speed; INF while paused.
func seconds_per_step() -> float:
	if speed == SPEED_PAUSED:
		return INF
	return YEARS_PER_STEP / (years_per_second * speed)


## The years passed since the skip began, for the year the map shows.
func years_into_skip() -> float:
	return _years_at(_next_step, _years)


## The years into the skip of the clock the map left on game under META, or 0 when it
## left none, for a screen that shows the year without running the clock.
static func years_kept_on(game: RefCounted) -> float:
	var state: Dictionary = game.get_meta(META, {})
	return _years_at(state.get("next_step", 0), state.get("years", 0.0))


static func _years_at(next_step: int, years: float) -> float:
	return next_step * YEARS_PER_STEP + years


## The clock's place in the skip and its speed, for restore().
func saved() -> Dictionary:
	return {"next_step": _next_step, "years": _years, "speed": speed}


## Picks up where saved() left off, on the same game.
func restore(state: Dictionary) -> void:
	_next_step = state["next_step"]
	_years = state["years"]
	speed = state["speed"]


## The population the map shows in the region now: at fraction() 0 its value at the
## last step, at 1 the one the next step gives by the species' rules. Fights with rivals
## at the start of a skip are not foreseen.
func shown_population(region_id: int) -> int:
	var size: int = _game.populations.get(region_id, 0)
	if size <= 0:
		return 0
	return roundi(lerpf(size, _next_population(region_id, size), fraction()))


## The population the next step gives, by the same rule the step runs, as RivalTurn uses
## it. Only a step, or the player between two steps, changes what it is worked out from.
func _next_population(region_id: int, size: int) -> int:
	var cap: int = _game.cap(region_id)
	# The group's stats change with each answer it holds, so a kept mutation renews it.
	var group := GameState.Bond.group_stats(_game, region_id)
	var from: Array = [
		_game.turn, _next_step, size, cap, _game.sheets.of(_game, _game.unlocked), group
	]
	if not _foreseen.has(region_id) or _foreseen[region_id]["from"] != from:
		forecasts += 1
		var change: Dictionary = _game._next_size(
			region_id,
			size,
			_game.fit(region_id),
			_game.active_ids(),
			GameState.Bond.species_stats(_game),
			_next_step,
			cap,
			group
		)
		_foreseen[region_id] = {"from": from, "next": change["next"]}
	return _foreseen[region_id]["next"]


func _run_next_step() -> void:
	if _next_step == 0:
		_game.start_skip()
	_game.run_step(_next_step)
	_next_step += 1
	if _next_step == GameState.SKIP_STEPS:
		_game.finish_skip()
		_next_step = 0
