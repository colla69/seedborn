extends RefCounted
## A report of the game in progress, for an issue on GitHub that the player opens from the
## Debug screen. Plain code: it reads the values it is given and builds the text and the
## link, and opens nothing. A report holds data about the game and the device, never about
## the player.
##
##   var report := GameReport.take(game, {"year": 26236, "speed": 1, ...})
##   OS.shell_open(GameReport.url(report))
##   DisplayServer.clipboard_set(GameReport.text(report))

## The parts left out of the link while it is too long, in this order.
enum Cut { NONE, REGION_IDS, SMALL_RIVALS, TRAIT_IDS }

const GameState := preload("res://src/game/game_state.gd")
const ChoiceAnswers := preload("res://src/game/choice_answers.gd")
const FrameLog := preload("res://src/ui/frame_log.gd")
const ThreeTrees := preload("res://src/evolution/three_trees.gd")
const ThreeTreeGame := preload("res://src/game/three_tree_game.gd")

const NEW_ISSUE_URL := "https://github.com/colla69/seedborn/issues/new?title=%s&body=%s"
## Longer links fail in some browsers and on GitHub.
const MAX_URL_LENGTH := 6000
const BUILD_PATH := "res://data/build.json"
const LOCAL_BUILD := "local"
const LEFT_OUT := "(left out)"
## The rivals kept when the link is too long: the biggest ones.
const KEPT_RIVALS := 5
const SLOW_FRAME_MS := FrameLog.SLOW_FRAME_MS
const QUESTION := "## What went wrong?"
const NO_CHOICE := "none"
## The evolution the game runs on, as the report names it.
const THREE_TREES := "three trees"
const PART_TREES := "part trees"


## The report of game, as plain values. place holds what the game alone does not know:
## "year", "speed", "zoom" (hex radius in px), "middle_hex", "frames" (from FrameLog.stats()),
## "draw_calls", "device" (from device()) and "build" (from build()).
static func take(game: RefCounted, place: Dictionary) -> Dictionary:
	var held: Array[int] = []
	for region_id: int in game.populations:
		held.append(region_id)
	held.sort()
	var card := ChoiceAnswers.card(game)
	var report := {
		"seed": game.world_seed,
		"mild": game.mild,
		"evolution": PART_TREES if ThreeTreeGame.has_parts(game.three) else THREE_TREES,
		"turn": game.turn,
		"population": game.total_population(),
		"points": game.evolution_points,
		"traits": game.unlocked.duplicate(),
		"rivals": _rivals(game),
		"events": _events(game),
		"choice": card.get("title", NO_CHOICE),
		"regions_held": held,
	}
	report["trees"] = _trees(game)
	if ThreeTreeGame.has_parts(game.three):
		report["plan"] = game.three.growth.body_plan()
		report["parts"] = _parts(game)
	report["groups"] = _groups(game)
	report.merge(place)
	return report


## Tree id → the ids of the steps it has taken, in order.
static func _trees(game: RefCounted) -> Dictionary:
	var trees := {}
	for tree: Dictionary in ThreeTrees.trees():
		trees[tree["id"]] = []
	for trait_id: String in game.three.growth.held():
		var tree_id: String = game.three.growth.trait_of(trait_id).get("tree", "")
		if trees.has(tree_id):
			trees[tree_id].append(trait_id)
	return trees


## Part id → the ids of the traits held on it, replaced traits left out. Part trees only.
static func _parts(game: RefCounted) -> Dictionary:
	var parts := {}
	for trait_id: String in game.three.growth.held():
		var part: String = game.three.growth.part_of(trait_id)
		if part == "":
			continue
		if not parts.has(part):
			parts[part] = []
		parts[part].append(trait_id)
	return parts


## Each group as {"biome", "answers", "offers"}: the ids of the answers it holds, and of
## those it is offered.
static func _groups(game: RefCounted) -> Array[Dictionary]:
	var groups: Array[Dictionary] = []
	for biome: String in game.three.held_biomes(game):
		var answers: Array[String] = []
		for answer: Dictionary in ThreeTrees.answers():
			var level: int = game.three.groups.held_level(biome, answer["danger"], answer["tree"])
			if level == int(answer["level"]):
				answers.append(answer["id"])
		var offers: Array[String] = []
		for offer: Dictionary in game.three.groups.offers(biome):
			offers.append(offer["trait"])
		groups.append({"biome": biome, "answers": answers, "offers": offers})
	return groups


## The full text of the report, which Copy report copies.
static func text(report: Dictionary) -> String:
	return _text(report, Cut.NONE)


## The title of the issue, such as "Report: seed 42, year 26,236".
static func title(report: Dictionary) -> String:
	return "Report: seed %d, year %s" % [report["seed"], GameState.grouped(report["year"])]


## The link that opens a new issue with the report filled in, at most MAX_URL_LENGTH long.
## Parts are left out, whole lines in the order of Cut, until it fits.
static func url(report: Dictionary) -> String:
	var link := ""
	for cut: int in [Cut.NONE, Cut.REGION_IDS, Cut.SMALL_RIVALS, Cut.TRAIT_IDS]:
		link = NEW_ISSUE_URL % [title(report).uri_encode(), _text(report, cut).uri_encode()]
		if link.length() <= MAX_URL_LENGTH:
			return link
	return link


## The build from BUILD_PATH, which scripts/export.sh writes, such as "abc1234 (2026-12-23
## 10:00 UTC)", or LOCAL_BUILD without the file.
static func build(path: String = BUILD_PATH) -> String:
	if not FileAccess.file_exists(path):
		return LOCAL_BUILD
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		return LOCAL_BUILD
	var built: Dictionary = parsed
	return "%s (%s)" % [built.get("commit", "?"), built.get("date", "?")]


## The device the game runs on, as plain values for the report.
static func device() -> Dictionary:
	var web := OS.has_feature("web")
	var browser := ""
	if web:
		browser = str(JavaScriptBridge.eval("navigator.userAgent", true))
	return {
		"platform": "web" if web else ("Android" if OS.has_feature("android") else OS.get_name()),
		"screen": DisplayServer.window_get_size(),
		"scale": DisplayServer.screen_get_scale(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"gpu": RenderingServer.get_video_adapter_name(),
		"model": OS.get_model_name(),
		"browser": browser,
	}


static func _rivals(game: RefCounted) -> Array[Dictionary]:
	var rivals: Array[Dictionary] = []
	for rival: Dictionary in game.rivals:
		var populations: Dictionary = rival["populations"]
		if populations.is_empty():
			continue
		var total := 0
		for size: int in populations.values():
			total += size
		rivals.append({"name": rival["name"], "regions": populations.size(), "population": total})
	rivals.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool: return a["population"] > b["population"]
	)
	return rivals


## The events that strike now or are announced.
static func _events(game: RefCounted) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for event: Dictionary in game.active_at(game.turn) + game.upcoming(GameState.ANNOUNCE_TURNS):
		(
			events
			. append(
				{
					"id": event["event_id"],
					"first_turn": event["start_turn"],
					"last_turn": event["end_turn"],
					"regions": event["regions"].size(),
				}
			)
		)
	return events


static func _text(report: Dictionary, cut: int) -> String:
	var device_info: Dictionary = report["device"]
	var frames: Dictionary = report["frames"]
	var lines: Array[String] = [
		QUESTION,
		"",
		"",
		"## Game",
		"- build: %s" % report["build"],
		"- platform: %s" % device_info["platform"],
		(
			"- seed: %d, mild: %s, year: %s, turn: %d, speed: %d×"
			% [
				report["seed"],
				"yes" if report["mild"] else "no",
				GameState.grouped(report["year"]),
				report["turn"],
				report["speed"],
			]
		),
		"- evolution: %s" % report.get("evolution", THREE_TREES),
		"- zoom: hex radius %d px, middle hex: %d" % [report["zoom"], report["middle_hex"]],
		(
			"- species: %d regions, population %s, %d evolution points"
			% [
				report["regions_held"].size(),
				GameState.grouped(report["population"]),
				report["points"],
			]
		),
		"- traits: %s" % (LEFT_OUT if cut >= Cut.TRAIT_IDS else ", ".join(report["traits"])),
	]
	var trees: Dictionary = report.get("trees", {})
	for tree_id: String in trees:
		lines.append("- tree %s: %s" % [tree_id, ", ".join(trees[tree_id])])
	if report.has("plan"):
		lines.append("- body plan: %s" % report["plan"])
	var parts: Dictionary = report.get("parts", {})
	for part: String in parts:
		lines.append("- part %s: %s" % [part, ", ".join(parts[part])])
	for group: Dictionary in report.get("groups", []):
		lines.append(
			(
				"- group %s: answers %s; offers %s"
				% [group["biome"], ", ".join(group["answers"]), ", ".join(group["offers"])]
			)
		)
	lines.append_array(_rival_lines(report["rivals"], cut >= Cut.SMALL_RIVALS))
	for event: Dictionary in report["events"]:
		lines.append(
			(
				"- event %s: turns %d to %d, %d regions"
				% [event["id"], event["first_turn"], event["last_turn"], event["regions"]]
			)
		)
	lines.append("- waiting choice: %s" % report["choice"])
	lines.append(
		(
			(
				"- frames in the last 10 s: median %.1f ms, slowest %.1f ms, %d over %d ms;"
				% [frames["median_ms"], frames["slowest_ms"], frames["slow_count"], SLOW_FRAME_MS]
			)
			+ " draw calls of the last frame: %d" % report["draw_calls"]
		)
	)
	lines.append(
		(
			"- slowest frame since the start: %.1f ms, on turn %d"
			% [frames["slowest_ever_ms"], frames["slowest_ever_turn"]]
		)
	)
	lines.append(_device_line(device_info))
	var ids: Array = report["regions_held"].map(func(id: int) -> String: return str(id))
	lines.append("- regions held: %s" % (LEFT_OUT if cut >= Cut.REGION_IDS else ".".join(ids)))
	return "\n".join(lines) + "\n"


static func _rival_lines(rivals: Array, only_biggest: bool) -> Array[String]:
	var lines: Array[String] = []
	for index: int in rivals.size():
		if only_biggest and index == KEPT_RIVALS:
			lines.append("- %d smaller rivals: %s" % [rivals.size() - KEPT_RIVALS, LEFT_OUT])
			break
		var rival: Dictionary = rivals[index]
		lines.append(
			(
				"- rival %s: %d regions, population %s"
				% [rival["name"], rival["regions"], GameState.grouped(rival["population"])]
			)
		)
	return lines


static func _device_line(device_info: Dictionary) -> String:
	var screen: Vector2i = device_info["screen"]
	var line := (
		"- device: screen %d×%d, scale %.2f, renderer %s, graphics %s, model %s"
		% [
			screen.x,
			screen.y,
			device_info["scale"],
			device_info["renderer"],
			device_info["gpu"],
			device_info["model"],
		]
	)
	if not str(device_info["browser"]).is_empty():
		line += ", browser %s" % device_info["browser"]
	return line
