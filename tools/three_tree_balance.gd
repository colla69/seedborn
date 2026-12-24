## Measures the balance of the three trees (issue #631): plays seeds 1 to 60 for 200 turns
## on the three trees with four simple players, and prints for each path trait, each path
## and each answer in how many games it was held, the median turn the species died out in
## those games (TURNS when it lived on) and the median number of lands it held at turn
## LANDS_TURN; then for each player the median turn of steps 2 to 5 and of the Spark's
## needs, and how many games died out before turn LANDS_TURN.
##
## Each turn every player spreads and answers events as tools/scripted_play.gd does, takes
## every answer it can pay for, then a step: "random" the cheapest open step, drawn at
## random among the cheapest; the others the cheapest open step of their own tree, and of
## any tree when theirs has none. Once the Spark's needs of the trees are met, a player
## takes no step until it also has the points, so the turn of all three needs is measured.
##   ./scripts/godot.sh --headless --path . --script res://tools/three_tree_balance.gd
## One run takes about half an hour, so the players can play in four processes at once,
## each writing its games to a file, and a last run prints the tables of the files:
##   ... --script res://tools/three_tree_balance.gd -- player=body out=build/body.json
##   ... --script res://tools/three_tree_balance.gd -- from=build/random.json,build/body.json
extends SceneTree

const GameState := preload("res://src/game/game_state.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
const TraitCatalog := preload("res://src/evolution/trait_catalog.gd")

const FIRST_SEED := 1
const LAST_SEED := 60
const TURNS := 200
const LANDS_TURN := 100
const RANDOM := "random"
const PLAYERS: Array[String] = [RANDOM, "body", "senses", "metabolism"]
const STEPS: Array[int] = [2, 3, 4, 5]
const NEVER := 1_000_000
const LABEL := "balance:%s"


func _initialize() -> void:
	var options := {}
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.split("=", true, 1)
		options[parts[0]] = parts[1] if parts.size() > 1 else ""
	if options.has("player"):
		var games := play_all([options["player"]], FIRST_SEED, LAST_SEED, TURNS)
		var file := FileAccess.open(options["out"], FileAccess.WRITE)
		file.store_string(JSON.stringify(games))
	elif options.has("from"):
		var games: Array[Dictionary] = []
		for path: String in String(options["from"]).split(","):
			for game: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(path)):
				games.append(_from_json(game))
		print(tables(games))
	else:
		print(measure(FIRST_SEED, LAST_SEED, TURNS))
	quit()


## The tables of the measurement over the seeds first to last, each played for turns.
static func measure(first: int, last: int, turns: int) -> String:
	return tables(play_all(PLAYERS, first, last, turns))


static func play_all(
	players: Array[String], first: int, last: int, turns: int
) -> Array[Dictionary]:
	var games: Array[Dictionary] = []
	for player: String in players:
		for world_seed: int in range(first, last + 1):
			games.append(play(world_seed, player, turns))
	return games


static func tables(games: Array[Dictionary]) -> String:
	var lines: Array[String] = []
	lines.append_array(_held_table("path trait", _path_trait_ids(), games, "traits"))
	lines.append_array(_held_table("path", _path_ids(), games, "paths"))
	lines.append_array(_held_table("answer", _answer_ids(), games, "traits"))
	lines.append_array(_player_table(games))
	lines.append_array(_stat_table())
	return "\n".join(lines)


## One game: "player", "traits" and "paths" ever held, "died" (NEVER when it lived on),
## "lands" at LANDS_TURN, "steps" as tallest step → first turn, and "spark", the turn
## all of the Spark's needs were first met.
static func play(world_seed: int, player: String, turns: int) -> Dictionary:
	var game := GameState.new_game(world_seed, true, true)
	var rng := SeedRng.new(SeedRng.derive(world_seed, LABEL % player))
	var record := {
		"player": player,
		"traits": {},
		"paths": {},
		"died": NEVER,
		"lands": 0,
		"steps": {},
		"spark": NEVER,
	}
	for turn: int in range(1, turns + 1):
		ScriptedPlay.spread_and_answer(game)
		_evolve(game, player, rng, record)
		_note(game, turn, record)
		game.end_turn()
		if turn == LANDS_TURN:
			record["lands"] = game.three.held_biomes(game).size()
		if game.populations.is_empty():
			record["died"] = turn
			break
	return record


## A game as play() returns it, from its JSON, where numbers are floats and keys strings.
static func _from_json(game: Dictionary) -> Dictionary:
	var steps := {}
	for step: String in game["steps"]:
		steps[int(step)] = int(game["steps"][step])
	var found := game.duplicate()
	found["steps"] = steps
	for key: String in ["died", "lands", "spark"]:
		found[key] = int(game[key])
	return found


static func _evolve(game: RefCounted, player: String, rng: SeedRng, record: Dictionary) -> void:
	var took := true
	while took:
		took = false
		var open: Array[Dictionary] = game.three.open_now(game)
		for offer: Dictionary in open:
			if offer["biome"] != "" and game.unlock(offer["id"], offer["biome"]):
				record["traits"][offer["id"]] = true
				took = true
		if took or _saves_for_spark(game, record):
			continue
		var step := _pick(_steps(open), player, rng)
		if not step.is_empty() and game.unlock(step["id"]):
			record["traits"][step["id"]] = true
			record["paths"][ThreeTrees.trait_by_id(step["id"])["path"]] = true
			took = true


static func _note(game: RefCounted, turn: int, record: Dictionary) -> void:
	var tallest := 0
	for tree: Dictionary in ThreeTrees.trees():
		tallest = maxi(tallest, game.three.growth.height(tree["id"]))
	for step: int in STEPS:
		if tallest >= step and not record["steps"].has(step):
			record["steps"][step] = turn
	if record["spark"] == NEVER and _spark_needs_met(game, 3):
		record["spark"] = turn


## Whether the needs of the trees are met but not yet the points.
static func _saves_for_spark(game: RefCounted, record: Dictionary) -> bool:
	return record["spark"] == NEVER and _spark_needs_met(game, 2)


## Whether the first count of the Spark's needs are met.
static func _spark_needs_met(game: RefCounted, count: int) -> bool:
	var needs: Array[Dictionary] = game.three.growth.spark_needs(game.evolution_points)
	return needs.slice(0, count).all(func(need: Dictionary) -> bool: return need["met"])


static func _steps(open: Array[Dictionary]) -> Array[Dictionary]:
	return open.filter(
		func(offer: Dictionary) -> bool:
			return offer["biome"] == "" and offer["id"] != TraitCatalog.SPARK_ID
	)


static func _pick(steps: Array[Dictionary], player: String, rng: SeedRng) -> Dictionary:
	var own := steps.filter(
		func(offer: Dictionary) -> bool:
			return ThreeTrees.trait_by_id(offer["id"])["tree"] == player
	)
	var pool: Array = own if not own.is_empty() else steps
	if pool.is_empty():
		return {}
	var cheapest: int = pool.map(func(offer: Dictionary) -> int: return offer["cost"]).min()
	return rng.pick(pool.filter(func(offer: Dictionary) -> bool: return offer["cost"] == cheapest))


static func _held_table(
	title: String, ids: Array[String], games: Array[Dictionary], key: String
) -> Array[String]:
	var lines: Array[String] = ["", _row([title, "held", "lived", "died", "lands"])]
	for id: String in ids:
		var holding := games.filter(func(game: Dictionary) -> bool: return game[key].has(id))
		var lived: Array[int] = []
		var lands: Array[int] = []
		for game: Dictionary in holding:
			lived.append(mini(game["died"], TURNS))
			lands.append(game["lands"])
		var died := lived.filter(func(turn: int) -> bool: return turn < TURNS).size()
		lines.append(_row([id, holding.size(), _median(lived), died, _median(lands)]))
	return lines


static func _player_table(games: Array[Dictionary]) -> Array[String]:
	var header: Array = ["player"]
	for step: int in STEPS:
		header.append("step %d" % step)
	header.append_array(["spark", "dead<%d" % LANDS_TURN])
	var lines: Array[String] = ["", _row(header)]
	for player: String in PLAYERS:
		var mine := games.filter(func(game: Dictionary) -> bool: return game["player"] == player)
		var cells: Array = [player]
		for step: int in STEPS:
			cells.append(
				_median_reached(
					mine.map(func(g: Dictionary) -> int: return g["steps"].get(step, NEVER))
				)
			)
		cells.append(_median_reached(mine.map(func(g: Dictionary) -> int: return g["spark"])))
		var dead := mine.filter(func(g: Dictionary) -> bool: return g["died"] < LANDS_TURN)
		cells.append("%d/%d" % [dead.size(), mine.size()])
		lines.append(_row(cells))
	return lines


## For each stat, how many path traits raise it as "up", as "also", and lower it, and the
## points all path traits together raise and lower it by.
static func _stat_table() -> Array[String]:
	var counts := {}
	for id: String in _path_trait_ids():
		var found := ThreeTrees.trait_by_id(id)
		for key: String in ["up", "also", "down"]:
			if not counts.has(found[key]):
				counts[found[key]] = {"up": 0, "also": 0, "down": 0, "raised": 0, "lowered": 0}
			counts[found[key]][key] += 1
		var changes := ThreeTrees.stats(id)
		for stat: String in changes:
			counts[stat]["raised" if changes[stat] > 0 else "lowered"] += absi(changes[stat])
	var columns: Array[String] = ["up", "also", "down", "raised", "lowered"]
	var lines: Array[String] = ["", _row(["stat"] + columns)]
	var stats: Array = counts.keys()
	stats.sort()
	for stat: String in stats:
		var cells: Array = [stat]
		for column: String in columns:
			cells.append(counts[stat][column])
		lines.append(_row(cells))
	return lines


static func _path_trait_ids() -> Array[String]:
	var ids: Array[String] = []
	for tree: Dictionary in ThreeTrees.trees():
		for path: Dictionary in tree["paths"]:
			for entry: Dictionary in path["traits"]:
				ids.append(entry["id"])
	return ids


static func _path_ids() -> Array[String]:
	var ids: Array[String] = []
	for tree: Dictionary in ThreeTrees.trees():
		for path: Dictionary in tree["paths"]:
			ids.append(path["id"])
	return ids


static func _answer_ids() -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in ThreeTrees.answers():
		ids.append(entry["id"])
	return ids


## The median of the turns that were reached, with how many were: "57 (40)".
static func _median_reached(turns: Array) -> String:
	var reached: Array[int] = []
	for turn: int in turns:
		if turn != NEVER:
			reached.append(turn)
	if reached.is_empty():
		return "- (0)"
	return "%s (%d)" % [_median(reached), reached.size()]


## The middle of values, or "-" when there are none.
static func _median(values: Array[int]) -> String:
	if values.is_empty():
		return "-"
	values.sort()
	return str(values[floori(values.size() / 2.0)])


static func _row(cells: Array) -> String:
	var texts: Array[String] = [str(cells[0]).rpad(22)]
	for cell: Variant in cells.slice(1):
		texts.append(str(cell).lpad(10))
	return " ".join(texts)
