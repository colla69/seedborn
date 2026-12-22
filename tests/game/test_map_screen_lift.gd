## Any tapped hex pops out of the map, while a fight still starts from the species' hex.
extends "res://tests/test_case.gd"

const MapScreenScene := preload("res://src/game/map_screen.tscn")
const FightGame := preload("res://tests/game/fight_game.gd")
const Niche := preload("res://src/game/niche.gd")


func test_a_tap_lifts_a_free_a_rivals_a_closed_and_a_sea_hex() -> void:
	var game := FightGame.make(["fits"], ["fits"])
	var free := _free_hex(game)
	var closed := 5
	game.opened_by[FightGame.CLOSED] = []
	game.region_map.regions[closed]["biome"] = FightGame.CLOSED
	var sea := 6
	game.region_map.regions[sea]["biome"] = "open_sea"
	var screen := _open_screen(game)
	var board: Control = screen.get_node("%Board")
	for id: int in [free, FightGame.RIVAL_REGION, closed, sea]:
		board.region_tapped.emit(id)
		assert_eq(board.selected, id, "hex %d lifts" % id)
	screen.free()


func test_a_second_tap_puts_the_lifted_hex_down() -> void:
	var game := FightGame.make(["fits"], ["fits"])
	var screen := _open_screen(game)
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(FightGame.SPECIES_REGION)
	assert_eq(board.selected, FightGame.SPECIES_REGION)
	board.region_tapped.emit(FightGame.SPECIES_REGION)
	assert_eq(board.selected, -1)
	assert_eq(screen.get("_selected"), -1, "and the species' hex is no longer chosen")
	screen.free()


func test_a_rival_next_to_the_species_lifts_and_the_fight_starts_from_the_species() -> void:
	var game := FightGame.make(["fits"], ["fits", "never"])
	var screen := _open_screen(game)
	var board: Control = screen.get_node("%Board")
	var fight: Button = screen.get_node("%FightChoice")
	board.region_tapped.emit(FightGame.SPECIES_REGION)
	board.region_tapped.emit(FightGame.RIVAL_REGION)
	assert_eq(board.selected, FightGame.RIVAL_REGION, "the rival's hex lifts")
	assert_true(fight.visible and not fight.disabled, "Fight shows")
	fight.pressed.emit()
	assert_true(game.populations.has(FightGame.RIVAL_REGION), "the species won the hex")
	assert_eq(game.populations[FightGame.SPECIES_REGION], 1000, "half left the species' hex")
	assert_eq(board.selected, -1, "nothing is lifted after the fight")
	screen.free()


## A free hex is no hex to fight from.
func test_after_a_free_hex_a_tap_on_a_rival_shows_no_fight() -> void:
	var game := FightGame.make(["fits"], ["fits"])
	var screen := _open_screen(game)
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(FightGame.SPECIES_REGION)
	board.region_tapped.emit(_free_hex(game))
	board.region_tapped.emit(FightGame.RIVAL_REGION)
	assert_eq(board.selected, FightGame.RIVAL_REGION)
	assert_true(not screen.get_node("%ActionMenu").visible, "no menu, so no Fight")
	screen.free()


func _free_hex(game: RefCounted) -> int:
	for id: int in game.region_map.regions.size():
		if (
			game.is_open(id)
			and not game.populations.has(id)
			and not Niche.competitor_at(game, id)
		):
			return id
	return -1


func _open_screen(game: RefCounted) -> Control:
	var screen: Control = MapScreenScene.instantiate()
	screen.start_with(game)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen
