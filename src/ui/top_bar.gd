## The bar at the top of the map and the tree screens: the year, the evolution points and
## how the species survives, each after its icon. A tap on the values sends stats_pressed,
## which opens and closes the Species sheet. A screen adds its own buttons to the bar, such
## as Back.
##
##   bar.stats_pressed.connect(_on_stats_pressed)
##   bar.take_taps_on(%ValuesPanel)
##   bar.show_game(game, clock.years_into_skip())
extends HBoxContainer

signal stats_pressed

const GameState := preload("res://src/game/game_state.gd")
const LOSS_COLOR := Color(1, 0.35, 0.3)


func _ready() -> void:
	take_taps_on(%Values)


## A tap on area, such as a panel around the bar, also sends stats_pressed.
func take_taps_on(area: Control) -> void:
	area.tooltip_text = %Values.tooltip_text
	area.gui_input.connect(_on_values_input)


## All three values of game, years_into_skip years into the running skip.
func show_game(game: RefCounted, years_into_skip: float) -> void:
	show_year(game, years_into_skip)
	show_points(game.evolution_points)
	show_survival(game)


## points as the bar shows them, which on the map lag behind the game's while they fly in.
func show_points(points: int) -> void:
	%Points.text = "%d EP" % points


func show_year(game: RefCounted, years_into_skip: float) -> void:
	var years: int = (game.turn - 1) * GameState.SKIP_YEARS + floori(years_into_skip)
	%Turn.text = "Year %s" % GameState.grouped(years)


## How the species is doing, in red when the last skip cost it population.
func show_survival(game: RefCounted) -> void:
	var survival: Label = %Survival
	var regions: int = game.populations.size()
	survival.text = (
		"Life: %s in %d %s"
		% [
			GameState.grouped(game.total_population()),
			regions,
			"region" if regions == 1 else "regions",
		]
	)
	var change: int = game.last_population_change
	# The font has no arrow glyphs, so the change is a signed number.
	if change != 0:
		survival.text += " %s%s" % ["+" if change > 0 else "", GameState.grouped(change)]
	if change < 0:
		survival.add_theme_color_override("font_color", LOSS_COLOR)
	else:
		survival.remove_theme_color_override("font_color")


func _on_values_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
		stats_pressed.emit()
