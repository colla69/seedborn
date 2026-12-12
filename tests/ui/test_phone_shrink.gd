## The map screen with a shrinking region, as a phone shows it. Beside
## test_phone_screens.gd, which is at the line limit lint allows.
extends "res://tests/test_case.gd"

const Phone := preload("res://tests/ui/phone.gd")
const GameState := preload("res://src/game/game_state.gd")
const MapScreenScene := preload("res://src/game/map_screen.tscn")


## A held region losing to every cause at once: the longest shrink text, its mark inside
## the hex, and the screen still fits.
func test_the_map_screen_with_a_long_shrink_text_fits_a_phone() -> void:
	var game := GameState.new_game(42, true)
	game.stay()
	var region_id: int = game.populations.keys()[0]
	game.last_births = {region_id: 10}
	game.last_deaths = {
		region_id:
		{
			GameState.DEATH_AGE: 900,
			GameState.DEATH_HUNGER: 4200,
			GameState.DEATH_EVENTS: 1300,
			GameState.DEATH_PREDATORS: 800,
			GameState.DEATH_RIVALS: 600,
			GameState.DEATH_TRAVEL: 400,
		}
	}
	var phone := Phone.open(MapScreenScene, func(screen: Control) -> void: screen.start_with(game))
	await Phone.lay_out()
	var screen := Phone.screen_of(phone)
	var board: Control = screen.get_node("%Board")
	assert_eq(board.shrinking, [region_id] as Array[int])
	assert_true(board.hex_rect(region_id).encloses(board.shrink_rect(region_id)), "in its hex")
	board.region_tapped.emit(region_id)
	await Phone.lay_out()
	var info: String = screen.get_node("%Info").text
	assert_true(info.contains("Lost on the way here: 400. Moving costs fewer with: "), info)
	var found := Phone.problems(phone)
	assert_true(found.is_empty(), "; ".join(found.slice(0, 3)))
	phone.free()
