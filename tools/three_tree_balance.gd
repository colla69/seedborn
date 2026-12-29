## Measures the balance of the part trees (issues #631 and #688): plays seeds 1 to 60 for
## 200 turns with four simple players, and prints for each player the median and the
## earliest turn of the Spark, how many games died out before turn DEAD_TURN, and in how
## many games two or more traits could be paid for at some turn before EARLY_TURN; then for
## each trait held in at least MIN_HELD games how many of them died out before DEAD_TURN,
## against the average of all games.
##
## Each turn every player spreads and answers events as tools/scripted_play.gd does, and
## takes every answer of a group it can pay for. Then it grows traits: "cheapest" the
## cheapest open trait, drawn at random among the cheapest; "body" and "metabolism" the
## cheapest of their own tree, and of any tree when theirs has none; "dangers" first a trait
## that helps against the trouble of its biggest region (remedies.gd), then the next trait
## on the way to the Spark's first unmet need. Once the needs of the trees are met, a player
## grows nothing until it also has the points. A game stops once it has the Spark and has
## passed DEAD_TURN.
##   ./scripts/godot.sh --headless --path . --script res://tools/three_tree_balance.gd
## The players can play in four processes at once, each writing its games to a file, and a
## last run prints the tables of the files:
##   ... --script res://tools/three_tree_balance.gd -- player=body out=build/body.json
##   ... --script res://tools/three_tree_balance.gd -- from=build/cheapest.json,build/body.json
extends SceneTree

const GameState := preload("res://src/game/game_state.gd")
const ScriptedPlay := preload("res://tools/scripted_play.gd")
const SeedRng := preload("res://src/core/seed_rng.gd")
const HeldTraits := preload("res://src/evolution/held_traits.gd")
const PartTraits := preload("res://src/evolution/part_traits.gd")
const PartGrowth := preload("res://src/evolution/part_growth.gd")
const Remedies := preload("res://src/game/remedies.gd")
const EndInfo := preload("res://src/game/end_info.gd")
const Bond := preload("res://src/game/bond.gd")
const Lifespan := preload("res://src/game/lifespan.gd")

const FIRST_SEED := 1
const LAST_SEED := 60
const TURNS := 200
const DEAD_TURN := 100
const EARLY_TURN := 15
const MIN_HELD := 10
const LANDS_BEFORE := 10
## The stats of the death table, each with its short name there.
const STAT_SHORT := {
	"toughness": "T",
	"hardiness": "H",
	"fertility": "F",
	"strength": "St",
	"speed": "Sp",
	"stealth": "Sl",
	"cunning": "C",
	"senses": "Se",
}
const SENSES := "senses"
const METABOLISM := "metabolism"
const CHEAPEST := "cheapest"
const DANGERS := "dangers"
const PLAYERS: Array[String] = [CHEAPEST, "body", "metabolism", DANGERS]
const ABILITY_NEEDS: Array[String] = [
	PartGrowth.HOLD, "", PartGrowth.LATE_SENSE, PartGrowth.LATE_ENERGY
]
const TREE_NEEDS := 4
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
	lines.append_array(_player_table(games))
	lines.append_array(_trait_table(games))
	lines.append_array(_death_table(games))
	return "\n".join(lines)


## One line for each game that died before DEAD_TURN: player, seed, turn and _death().
static func _death_table(games: Array[Dictionary]) -> Array[String]:
	var lines: Array[String] = [
		"", "player | seed | died | fall | last | lands before | metabolism | stats | years"
	]
	for game: Dictionary in games:
		if game["died"] >= DEAD_TURN:
			continue
		var death: Dictionary = game["death"]
		var cells: Array[String] = [
			game["player"],
			str(game["seed"]),
			str(game["died"]),
			death["fall"],
			death["last"],
			death["lands"],
			death["metabolism"],
			death["stats"],
			str(int(death["years"])),
		]
		lines.append(" | ".join(cells))
	return lines


## One game: "player", "traits" ever held, "died" (NEVER when it lived on), "spark", the
## turn all of the Spark's needs were first met, and "two_early", whether two or more traits
## could be paid for at some turn before EARLY_TURN.
static func play(world_seed: int, player: String, turns: int) -> Dictionary:
	var game := GameState.new_game(world_seed, true)
	var rng := SeedRng.new(SeedRng.derive(world_seed, LABEL % player))
	var record := {
		"player": player,
		"seed": world_seed,
		"traits": {},
		"died": NEVER,
		"spark": NEVER,
		"two_early": false,
		"death": {},
	}
	var lands: Array[String] = []
	for turn: int in range(1, turns + 1):
		lands.append(_lands(game))
		ScriptedPlay.spread_and_answer(game)
		if turn < EARLY_TURN and _traits(game.three.open_now(game)).size() >= 2:
			record["two_early"] = true
		_evolve(game, player, rng, record)
		if record["spark"] == NEVER and _needs_met(game, TREE_NEEDS + 1):
			record["spark"] = turn
		game.end_turn()
		if game.populations.is_empty():
			record["died"] = turn
			record["death"] = _death(game, lands[maxi(lands.size() - 1 - LANDS_BEFORE, 0)])
			break
		if record["spark"] != NEVER and turn >= DEAD_TURN:
			break
	return record


## Why a game died out: "fall", the biggest cause of decline.gd's fall() with its percent;
## "last", the biggest cause of the last turn; "lands", the lands held LANDS_BEFORE turns
## before; "metabolism", the Metabolism traits held at the end; "stats" and "years", the
## species' stats and lifespan at the end.
static func _death(game: RefCounted, lands_before: String) -> Dictionary:
	var causes: Array = game.decline.fall().get("causes", [])
	var fall := "-"
	if not causes.is_empty():
		fall = "%s %d%%" % [EndInfo.loss_name(game, causes[0]["key"]), causes[0]["percent"]]
	var last := "-"
	if not game.decline.skips.is_empty():
		var losses: Dictionary = game.decline.skips[-1]["losses"]
		var biggest := ""
		for key: String in losses:
			if biggest == "" or losses[key] > losses[biggest]:
				biggest = key
		if biggest != "":
			last = EndInfo.loss_name(game, biggest)
	var metabolism: Array[String] = []
	for id: String in game.three.growth.held():
		if PartTraits.trait_by_id(id).get("tree", "") == METABOLISM:
			metabolism.append(id)
	var stats := Bond.species_stats(game)
	var stat_texts: Array[String] = []
	for stat: String in STAT_SHORT:
		stat_texts.append("%s%d" % [STAT_SHORT[stat], stats.get(stat, 0)])
	return {
		"fall": fall,
		"last": last,
		"lands": lands_before,
		"metabolism": ",".join(metabolism),
		"stats": " ".join(stat_texts),
		"years": Lifespan.years(stats),
	}


## The biomes the species lives in, with how many regions of each: "plains 3, forest 1".
static func _lands(game: RefCounted) -> String:
	var counts := {}
	for region_id: int in game.populations:
		var biome: String = game.region_map.regions[region_id]["biome"]
		counts[biome] = counts.get(biome, 0) + 1
	var texts: Array[String] = []
	for biome: String in counts:
		texts.append("%s %d" % [biome, counts[biome]])
	return ", ".join(texts)


## A game as play() returns it, from its JSON, where numbers are floats.
static func _from_json(game: Dictionary) -> Dictionary:
	var found := game.duplicate()
	for key: String in ["seed", "died", "spark"]:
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
		if took or (record["spark"] == NEVER and _needs_met(game, TREE_NEEDS)):
			continue
		var offer := _pick(game, _traits(open), player, rng)
		if not offer.is_empty() and game.three.unlock(game, offer["id"], "", offer["part"]):
			record["traits"][offer["id"]] = true
			took = true


## Whether the first count of the Spark's needs are met.
static func _needs_met(game: RefCounted, count: int) -> bool:
	var needs: Array[Dictionary] = game.three.growth.spark_needs(game.evolution_points)
	return needs.slice(0, count).all(func(need: Dictionary) -> bool: return need["met"])


## The open traits of the trees, without the answers of groups and the Spark.
static func _traits(open: Array[Dictionary]) -> Array[Dictionary]:
	return open.filter(
		func(offer: Dictionary) -> bool:
			return offer["biome"] == "" and offer["id"] != HeldTraits.SPARK_ID
	)


static func _pick(
	game: RefCounted, offers: Array[Dictionary], player: String, rng: SeedRng
) -> Dictionary:
	if offers.is_empty():
		return {}
	if player == DANGERS:
		return _danger_or_spark(game, offers)
	var own := offers.filter(
		func(offer: Dictionary) -> bool: return PartTraits.tree_of(offer["part"]) == player
	)
	var pool: Array = own if not own.is_empty() else offers
	var cheapest: int = pool.map(func(offer: Dictionary) -> int: return offer["cost"]).min()
	return rng.pick(pool.filter(func(offer: Dictionary) -> bool: return offer["cost"] == cheapest))


## A trait that helps the biggest region in trouble, else the next one on the way to the
## first unmet need of the Spark, else nothing: the player saves its points.
static func _danger_or_spark(game: RefCounted, offers: Array[Dictionary]) -> Dictionary:
	var trouble := Remedies.for_species(game)
	for remedy: Dictionary in trouble.get("remedies", []):
		var entry: Dictionary = remedy["entry"]
		if remedy["short"] == 0 and entry["biome"] == "":
			return entry
	var needs: Array[Dictionary] = game.three.growth.spark_needs(game.evolution_points)
	for index: int in ABILITY_NEEDS.size():
		if needs[index]["met"]:
			continue
		var found := (
			_cheapest_sense(offers)
			if ABILITY_NEEDS[index] == ""
			else _first_on_way(game, offers, ABILITY_NEEDS[index])
		)
		if not found.is_empty():
			return found
	return {}


## The cheapest open trait of the senses tree, or {}.
static func _cheapest_sense(offers: Array[Dictionary]) -> Dictionary:
	var open := offers.filter(
		func(offer: Dictionary) -> bool: return PartTraits.tree_of(offer["part"]) == SENSES
	)
	if open.is_empty():
		return {}
	var cheapest: int = open.map(func(offer: Dictionary) -> int: return offer["cost"]).min()
	return open.filter(func(offer: Dictionary) -> bool: return offer["cost"] == cheapest)[0]


## The open offer that starts the way to the ability, or {}.
static func _first_on_way(
	game: RefCounted, offers: Array[Dictionary], ability: String
) -> Dictionary:
	var way: Array[String] = game.three.growth.way_to([ability] as Array[String])
	for offer: Dictionary in offers:
		if not way.is_empty() and offer["id"] == way[0]:
			return offer
	return {}


static func _player_table(games: Array[Dictionary]) -> Array[String]:
	var header: Array = ["player", "spark", "first", "dead<%d" % DEAD_TURN, "2 by %d" % EARLY_TURN]
	var lines: Array[String] = ["", _row(header)]
	for player: String in PLAYERS:
		var mine := games.filter(func(game: Dictionary) -> bool: return game["player"] == player)
		var sparks: Array = mine.map(func(g: Dictionary) -> int: return g["spark"])
		var reached := sparks.filter(func(turn: int) -> bool: return turn != NEVER)
		var dead := mine.filter(func(g: Dictionary) -> bool: return g["died"] < DEAD_TURN)
		var early := mine.filter(func(g: Dictionary) -> bool: return g["two_early"])
		(
			lines
			. append(
				_row(
					[
						player,
						_median_reached(sparks),
						"-" if reached.is_empty() else str(reached.min()),
						"%d/%d" % [dead.size(), mine.size()],
						"%d/%d" % [early.size(), mine.size()],
					]
				)
			)
		)
	return lines


## For each trait held in at least MIN_HELD games, in how many games, and how many of them
## died before DEAD_TURN, with the share against the share of all games ("x1.4").
static func _trait_table(games: Array[Dictionary]) -> Array[String]:
	var all_dead := games.filter(func(g: Dictionary) -> bool: return g["died"] < DEAD_TURN)
	var average := all_dead.size() / maxf(games.size(), 1.0)
	var lines: Array[String] = ["", _row(["trait", "held", "dead", "vs all"])]
	lines.append(_row(["(all games)", games.size(), all_dead.size(), "x1.0"]))
	var ids := {}
	for game: Dictionary in games:
		for id: String in game["traits"]:
			ids[id] = true
	var sorted: Array = ids.keys()
	sorted.sort()
	for id: String in sorted:
		var holding := games.filter(func(game: Dictionary) -> bool: return game["traits"].has(id))
		if holding.size() < MIN_HELD:
			continue
		var dead := holding.filter(func(g: Dictionary) -> bool: return g["died"] < DEAD_TURN)
		var share := dead.size() / float(holding.size())
		var ratio := "-" if average == 0.0 else "x%.1f" % (share / average)
		lines.append(_row([id, holding.size(), dead.size(), ratio]))
	return lines


## The median of the turns that were reached, with how many were: "57 (40)".
static func _median_reached(turns: Array) -> String:
	var reached: Array[int] = []
	for turn: int in turns:
		if turn != NEVER:
			reached.append(turn)
	if reached.is_empty():
		return "- (0)"
	reached.sort()
	return "%d (%d)" % [reached[floori(reached.size() / 2.0)], reached.size()]


static func _row(cells: Array) -> String:
	var texts: Array[String] = [str(cells[0]).rpad(22)]
	for cell: Variant in cells.slice(1):
		texts.append(str(cell).lpad(10))
	return " ".join(texts)
