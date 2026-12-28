## The book screen: chapter 1 of the player's book, shown when the species has died out.
## The chapter scrolls up and down. New game, after the last paragraph, starts the seed
## again on a fresh map screen. It lies far from where the map's buttons were, so a tap
## meant for them cannot start a game.
extends Control

const Book := preload("res://src/story/book.gd")
const GameState := preload("res://src/game/game_state.gd")
const ScreenSwap := preload("res://src/render/screen_swap.gd")
const DragScroll := preload("res://src/ui/drag_scroll.gd")
const PlanetPalette := preload("res://src/ui/planet_palette.gd")
const TapGuard := preload("res://src/ui/tap_guard.gd")
const PartTreeSetting := preload("res://src/game/part_tree_setting.gd")
# Loaded on press, not preloaded: the map screen loads this scene too, and two preloads
# would form a cycle.
const MAP_SCREEN_PATH := "res://src/game/map_screen.tscn"

var _game: RefCounted


## Call before the screen enters the tree.
func start_with(game: RefCounted) -> void:
	_game = game


func _ready() -> void:
	var light := PlanetPalette.light_font()
	($Margin/Column/Title as Label).add_theme_font_override("font", light)
	var pages: VBoxContainer = %Pages
	for paragraph: String in Book.chapter_one(_game):
		var label := Label.new()
		label.add_theme_font_override("font", light)
		label.text = paragraph
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pages.add_child(label)
	pages.move_child(%NewGameButton, -1)
	DragScroll.attach(%BookScroll)
	%NewGameButton.pressed.connect(_on_new_game_pressed)
	TapGuard.hold(%NewGameButton)


func _on_new_game_pressed() -> void:
	var screen: Control = (load(MAP_SCREEN_PATH) as PackedScene).instantiate()
	var on_parts := PartTreeSetting.is_on(PartTreeSetting.DEFAULT_PATH)
	screen.start_with(GameState.new_game(_game.world_seed, _game.mild, on_parts))
	ScreenSwap.replace(self, screen)
