extends "res://tests/test_case.gd"

const GameReport := preload("res://src/game/game_report.gd")
const GameState := preload("res://src/game/game_state.gd")

const DEVICE := {
	"platform": "web",
	"screen": Vector2i(720, 1280),
	"scale": 2.0,
	"renderer": "gl_compatibility",
	"gpu": "Test GPU",
	"model": "Test Phone",
	"browser": "TestBrowser/1.0",
}
const FRAMES := {
	"median_ms": 16.7,
	"slowest_ms": 48.2,
	"slow_count": 3,
	"slowest_ever_ms": 250.0,
	"slowest_ever_turn": 4,
}


func test_the_text_holds_the_state_of_the_game() -> void:
	var game := GameState.new_game(42, false)
	game.turn = 27
	var kind: String = game.event_types.keys()[0]
	game.events = [{"event_id": kind, "start_turn": 26, "end_turn": 28, "regions": [1, 2]}]
	game.pending_choice = GameState.NO_CHOICE
	var rival: Dictionary = game.rivals[0]
	rival["populations"] = {3: 500, 4: 700}
	var report := GameReport.take(game, _place(26236))
	var text := GameReport.text(report)
	assert_true(text.begins_with("## What went wrong?\n\n"), text)
	for part: String in [
		"build: abc1234 (2026-12-23 10:00 UTC)",
		"platform: web",
		"seed: 42, mild: no, year: 26,236, turn: 27, speed: 5×",
		"zoom: hex radius 64 px, middle hex: 12",
		"species: %d regions" % game.populations.size(),
		"traits: %s" % ", ".join(game.unlocked),
		"rival %s: 2 regions, population 1,200" % rival["name"],
		"event %s: turns 26 to 28, 2 regions" % kind,
		"waiting choice: none",
		"median 16.7 ms, slowest 48.2 ms, 3 over 33 ms",
		"draw calls of the last frame: 120",
		"slowest frame since the start: 250.0 ms, on turn 4",
		"screen 720×1280, scale 2.00, renderer gl_compatibility, graphics Test GPU",
		"model Test Phone, browser TestBrowser/1.0",
		"regions held: %s" % _ids(game.populations.keys()),
	]:
		assert_true(text.contains(part), "%s in %s" % [part, text])
	assert_eq(GameReport.title(report), "Report: seed 42, year 26,236")


func test_the_url_opens_a_new_issue_with_the_report() -> void:
	var report := GameReport.take(GameState.new_game(42, false), _place(1000))
	var url := GameReport.url(report)
	var start := "https://github.com/colla69/seedborn/issues/new?title="
	assert_true(url.begins_with(start), url)
	assert_true(url.contains("&body=" + GameReport.text(report).uri_encode()), url)


## Hundreds of regions, every trait and many rivals: the link leaves parts out in order.
func test_a_big_game_fits_the_url_and_says_what_was_left_out() -> void:
	var game := _big_game()
	var report := GameReport.take(game, _place(500000))
	var url := GameReport.url(report)
	assert_true(url.length() <= GameReport.MAX_URL_LENGTH, "url is %d long" % url.length())
	var body := url.get_slice("&body=", 1).uri_decode()
	assert_true(body.contains("regions held: (left out)"), body)
	assert_true(body.contains("smaller rivals: (left out)"), body)
	assert_eq(body.count("- rival "), GameReport.KEPT_RIVALS, "the five biggest rivals stay")
	assert_true(body.contains("seed: 42"), body)


func test_the_copied_text_is_complete() -> void:
	var game := _big_game()
	var text := GameReport.text(GameReport.take(game, _place(500000)))
	assert_true(not text.contains(GameReport.LEFT_OUT), "nothing left out")
	assert_eq(text.count("- rival "), game.rivals.size())
	assert_true(text.contains("regions held: %s" % _ids(game.populations.keys())), "all region ids")
	assert_true(text.contains(", ".join(game.unlocked)), "all trait ids")


func test_a_missing_build_file_gives_local() -> void:
	assert_eq(GameReport.build("res://tests/game/no_such_build.json"), "local")


func test_a_build_file_gives_its_commit_and_date() -> void:
	var path := "user://test_build.json"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"commit": "abc1234", "date": "2026-12-23 10:00 UTC"}')
	file.close()
	assert_eq(GameReport.build(path), "abc1234 (2026-12-23 10:00 UTC)")
	DirAccess.remove_absolute(path)


static func _ids(ids: Array) -> String:
	var sorted := ids.duplicate()
	sorted.sort()
	return ".".join(sorted.map(func(id: int) -> String: return str(id)))


func _big_game() -> RefCounted:
	var game := GameState.new_game(42, false)
	for region: Dictionary in game.region_map.regions:
		game.populations[region["id"]] = 1000
	game.unlocked.clear()
	for entry: Dictionary in game.tree:
		game.unlocked.append(entry["id"])
	game.rivals.clear()
	for index: int in 40:
		(
			game
			. rivals
			. append(
				{
					"name": "Made-up rival number %d" % index,
					"traits": [],
					"home": index,
					"populations": {index: 100 + index},
				}
			)
		)
	return game


func test_the_report_names_the_kind_of_game() -> void:
	var three := GameReport.take(GameState.new_game(4, true), _place(10))
	# Old tree: goes with its code
	var old := GameReport.take(GameState.new_game(4, true, false), _place(10))
	assert_eq(three["evolution"], GameReport.THREE_TREES)
	assert_eq(old["evolution"], GameReport.OLD_TREE)
	assert_true(GameReport.text(three).contains("- evolution: three trees"))
	assert_true(GameReport.text(old).contains("- evolution: old tree"))


func test_on_the_three_trees_the_report_shows_the_trees_and_each_group() -> void:
	var game := GameState.new_game(4, true, true)
	game.evolution_points = 10000
	var step := ""
	for offer: Dictionary in game.three.open_now(game):
		if offer["biome"] == "" and offer["id"] != "spark_of_mind":
			step = offer["id"]
			game.unlock(step, "")
			break
	var home: String = game.region_map.regions[game.start_region]["biome"]
	var answer: String = game.three.groups.free_answers(home)[0]
	game.three.groups.give(home, answer)
	var text := GameReport.text(GameReport.take(game, _place(10)))
	var tree_id: String = preload("res://src/evolution/three_trees.gd").trait_by_id(step)["tree"]
	assert_true(text.contains("- tree %s: %s" % [tree_id, step]), text)
	assert_true(text.contains("- group %s: answers %s" % [home, answer]), text)
	# Old tree: goes with its code
	var old_game := GameState.new_game(4, true, false)
	var old := GameReport.text(GameReport.take(old_game, _place(10)))
	assert_true(not old.contains("- tree "), "the old tree has no tree lines")


func _place(year: int) -> Dictionary:
	return {
		"year": year,
		"speed": 5,
		"zoom": 64.0,
		"middle_hex": 12,
		"frames": FRAMES,
		"draw_calls": 120,
		"device": DEVICE,
		"build": "abc1234 (2026-12-23 10:00 UTC)",
	}
