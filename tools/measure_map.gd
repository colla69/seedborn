## Measures how spreading, events, rivals and EP fit the map, for tuning them to its size
## (issue #351): the scripted play of tools/scripted_play.gd on seeds 1–50 for 40 skips,
## 40,000 years. Prints a row per seed and the medians: years until the species holds 5%,
## 10% and 25% of the map, the mean share of the map a regional event hits, the steps from
## the start region to the nearest rival's home at the start, years until the species first
## borders a rival, EP earned per 1,000 years, and whether the species died out. A dash is
## a mark the game never reached.
##   ./scripts/godot.sh --headless --path . --script res://tools/measure_map.gd
## Arguments after "--", such as "-- 5", measure seeds 1 to that number.
extends SceneTree

const GameState := preload("res://src/game/game_state.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const EventCatalog := preload("res://src/world/event_catalog.gd")
const SEEDS := 50
const TURNS := 40
const HELD_PERCENTS: Array[int] = [5, 10, 25]
const NOT_REACHED := -1
const COLUMNS: Array[String] = [
	"seed", "5%", "10%", "25%", "event %", "rival steps", "met", "EP/1000", "died"
]


func _initialize() -> void:
	var seeds := SEEDS
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		seeds = int(args[0])
	print(table(seeds))
	quit()


## The measurement as a Markdown table: one row per seed, then the medians.
static func table(seeds: int) -> String:
	var rows: Array[Dictionary] = []
	for world_seed: int in range(1, seeds + 1):
		rows.append(measure_seed(world_seed))
	var lines: Array[String] = [
		_row(COLUMNS), _row(COLUMNS.map(func(_c: String) -> String: return "---"))
	]
	for row: Dictionary in rows:
		lines.append(_row(_cells(str(row["seed"]), row)))
	var medians := {}
	for key: String in ["held_5", "held_10", "held_25", "event_share", "rival_steps", "met", "ep"]:
		medians[key] = median(rows.map(func(row: Dictionary) -> float: return row[key]))
	var died := rows.filter(func(row: Dictionary) -> bool: return row["died"]).size()
	medians["died"] = "%d/%d" % [died, rows.size()]
	lines.append(_row(_cells("median", medians)))
	return "\n".join(lines)


## One seed's numbers: {"seed", "held_5", "held_10", "held_25", "event_share",
## "rival_steps", "met", "ep", "died"}, years and steps NOT_REACHED when never reached.
static func measure_seed(world_seed: int) -> Dictionary:
	var game := GameState.new_game(world_seed, true)
	var size: int = game.region_map.regions.size()
	var row := {
		"seed": world_seed,
		"event_share": event_share(game),
		"rival_steps": rival_steps(game),
		"met": NOT_REACHED,
		"died": false,
	}
	for percent: int in HELD_PERCENTS:
		row["held_%d" % percent] = NOT_REACHED
	var earned := 0
	var played := 0
	for turn: int in TURNS:
		ScriptedPlay.act(game)
		var before: int = game.evolution_points
		game.end_turn()
		earned += game.evolution_points - before
		played += 1
		var years := (turn + 1) * GameState.SKIP_YEARS
		for percent: int in HELD_PERCENTS:
			var key := "held_%d" % percent
			if row[key] == NOT_REACHED and game.populations.size() * 100 >= size * percent:
				row[key] = years
		if row["met"] == NOT_REACHED and _borders_rival(game):
			row["met"] = years
		if game.populations.is_empty():
			row["died"] = true
			break
	row["ep"] = earned * 1000.0 / (played * GameState.SKIP_YEARS)
	return row


## The mean share of the map, in percent, that the regional events of the first TURNS
## skips hit.
static func event_share(game: RefCounted) -> float:
	var size: int = game.region_map.regions.size()
	var shares: Array[float] = []
	for event: Dictionary in game.events:
		var scope: String = game.event_types[event["event_id"]]["scope"]
		if scope == EventCatalog.REGIONAL and event["start_turn"] <= TURNS:
			shares.append(event["regions"].size() * 100.0 / size)
	if shares.is_empty():
		return NOT_REACHED
	var total := 0.0
	for share: float in shares:
		total += share
	return total / shares.size()


## The fewest steps over neighbors from the start region to a rival's home, NOT_REACHED
## when the planet has no rival.
static func rival_steps(game: RefCounted) -> int:
	var homes := {}
	for rival: Dictionary in game.rivals:
		homes[rival["home"]] = true
	if homes.is_empty():
		return NOT_REACHED
	var steps := {game.start_region: 0}
	var queue: Array[int] = [game.start_region]
	var index := 0
	while index < queue.size():
		var id := queue[index]
		index += 1
		if homes.has(id):
			return steps[id]
		for other: int in game.region_map.regions[id]["neighbors"]:
			if not steps.has(other):
				steps[other] = steps[id] + 1
				queue.append(other)
	return NOT_REACHED


## The median of values, leaving out NOT_REACHED; NOT_REACHED when none is left.
static func median(values: Array) -> float:
	var reached: Array[float] = []
	for value: float in values:
		if value != NOT_REACHED:
			reached.append(value)
	if reached.is_empty():
		return NOT_REACHED
	reached.sort()
	var middle := floori(reached.size() / 2.0)
	if reached.size() % 2 == 1:
		return reached[middle]
	return (reached[middle - 1] + reached[middle]) / 2.0


static func _borders_rival(game: RefCounted) -> bool:
	for index: int in game.rivals.size():
		if not game.contact.borders(game, index).is_empty():
			return true
	return false


static func _cells(first: String, row: Dictionary) -> Array[String]:
	var died: Variant = row["died"]
	return [
		first,
		_number(row["held_5"]),
		_number(row["held_10"]),
		_number(row["held_25"]),
		"%.2f" % row["event_share"] if row["event_share"] != NOT_REACHED else "-",
		_number(row["rival_steps"]),
		_number(row["met"]),
		"%.1f" % row["ep"],
		died if died is String else ("yes" if died else "no"),
	]


static func _number(value: float) -> String:
	return "-" if value == NOT_REACHED else str(roundi(value))


static func _row(cells: Array) -> String:
	return "| %s |" % " | ".join(cells)
