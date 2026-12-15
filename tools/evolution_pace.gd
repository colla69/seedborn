## Measures the pace of evolution, for tuning the tier costs and the upkeep (issue #481):
## the scripted play of tools/scripted_play.gd on seeds 1–30 for 200 turns. Prints per seed
## the first turn the species holds a trait of tier 2, 3, 4 and 5, its upkeep and how much
## that upkeep lowers growth at turns 50, 100 and 200, and the turn it died out, then the
## median of each column over the seeds that reached it, and how many did. A dash is a turn
## never reached, mostly because the species died out before it.
##   ./scripts/godot.sh --headless --path . --script res://tools/evolution_pace.gd
extends SceneTree

const GameState := preload("res://src/game/game_state.gd")
const Forms := preload("res://src/game/forms.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const FIRST_SEED := 1
const LAST_SEED := 30
const TURNS := 200
const TIERS: Array[int] = [2, 3, 4, 5]
const UPKEEP_TURNS: Array[int] = [50, 100, 200]
const NEVER := 1_000_000


func _initialize() -> void:
	print(measure())
	quit()


## The table of the measurement, one row per seed and a last row of medians.
static func measure() -> String:
	var rows: Array[Array] = []
	for world_seed: int in range(FIRST_SEED, LAST_SEED + 1):
		rows.append(_play(world_seed))
	var lines: Array[String] = [_header()]
	for row: Array in rows:
		lines.append(_line(str(row[0]), row.slice(1)))
	var medians: Array = []
	var reached: Array = []
	for column: int in range(1, rows[0].size()):
		var values: Array[int] = []
		for row: Array in rows:
			if row[column] != NEVER:
				values.append(row[column])
		medians.append(_median(values))
		reached.append(str(values.size()))
	lines.append(_line("median", medians))
	lines.append(_line("reached", reached))
	var dead := rows.filter(func(row: Array) -> bool: return row[-1] != NEVER).size()
	lines.append("died out: %d of %d" % [dead, rows.size()])
	return "\n".join(lines)


## seed, first turn of each tier, upkeep at each of UPKEEP_TURNS, turn it died out.
static func _play(world_seed: int) -> Array:
	var game := GameState.new_game(world_seed, true)
	var tier_of := {}
	for entry: Dictionary in game.tree:
		tier_of[entry["id"]] = int(entry["tier"])
	var first := {}
	var upkeep := {}
	var died := NEVER
	for turn: int in range(1, TURNS + 1):
		ScriptedPlay.play_turn(game)
		for id: String in game.unlocked:
			var tier: int = tier_of.get(id, 0)
			if not first.has(tier):
				first[tier] = turn
		if UPKEEP_TURNS.has(turn):
			upkeep[turn] = game.upkeep()
		if game.populations.is_empty():
			died = turn
			break
	var row: Array = [world_seed]
	for tier: int in TIERS:
		row.append(first.get(tier, NEVER))
	for turn: int in UPKEEP_TURNS:
		row.append(upkeep.get(turn, NEVER))
	row.append(died)
	return row


static func _header() -> String:
	var names: Array = []
	for tier: int in TIERS:
		names.append("tier %d" % tier)
	for turn: int in UPKEEP_TURNS:
		names.append("upkeep %d" % turn)
	names.append("died")
	return _line("seed", names)


static func _line(label: String, values: Array) -> String:
	var cells: Array[String] = [label.rpad(7)]
	for index: int in values.size():
		var value: Variant = values[index]
		var text := str(value)
		if value is int and value == NEVER:
			text = "-"
		elif value is int and _is_upkeep_column(index):
			text = "%d (-%d%%)" % [value, _growth_cut(value)]
		cells.append(text.lpad(11))
	return " ".join(cells)


static func _is_upkeep_column(index: int) -> bool:
	return index >= TIERS.size() and index < TIERS.size() + UPKEEP_TURNS.size()


## How many percent this upkeep lowers growth by.
static func _growth_cut(upkeep_points: int) -> int:
	return roundi(100.0 * (1.0 - Forms.growth_factor(upkeep_points)))


## The middle of values, or NEVER when there are none.
static func _median(values: Array[int]) -> int:
	if values.is_empty():
		return NEVER
	values.sort()
	return values[floori(values.size() / 2.0)]
