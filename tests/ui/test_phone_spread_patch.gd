## The Spread button of a spread that settles a patch, as a phone shows it.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const PatchGame := preload("res://tests/game/patch_game.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")


func test_the_spread_button_names_the_hexes_of_the_patch() -> void:
	var game := PatchGame.make()
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var board: Control = screen.get_node("%Board")
	board.region_tapped.emit(PatchGame.source())
	board.region_tapped.emit(PatchGame.target())
	await Phone.lay_out()
	var spread: Button = screen.get_node("%SpreadChoice")
	var first_line := spread.text.split("\n")[1]
	assert_eq(first_line, "600 go, 600 arrive, 600 stay · into 3 hexes")
	var found := Phone.problems(phone)
	assert_true(found.is_empty(), "; ".join(found.slice(0, 3)))
	phone.free()
