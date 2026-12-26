extends Node
## Session state shared by all scenes: difficulty, lifes, items and the savegame.

signal player_item_changed(item: String, new_value: int)
signal player_lifes_changed

const GAME_DATA_PATH := "user://last-pixel-standing.save"
const GAME_DATA_PASS := "pmoscodeLPS"

const DIFFICULTIES: Array[String] = [
	"Easy (with tutorial)",
	"Easy (without tutorial)",
	"Normal (with tutorial)",
	"Normal (without tutorial)",
	"Hard",
	"Nightmare",
]
const INITIAL_LIFES: Array[int] = [4, 4, 3, 3, 2, 1]
const ITEMS: Array[String] = ["dynamite", "bear_trap"]

const TEST_MAP := 90
const TUTORIAL_MAPS := 3 # Maps 1, 2, 3 are training levels
const MAP_COUNT := 21
## First map of each chapter -> story shown before it starts.
const CHAPTERS := {14: "crypt", 18: "forge"}
const MAP_NAMES := {
	4: "An easy one", 5: "Equality", 6: "Double hit", 7: "Hiding", 8: "Last resort",
	9: "Flying Circus", 10: "Surrounded", 11: "Round around", 12: "Follow me", 13: "Final",
	14: "Wet feet", 15: "The Sluice", 16: "Choir of Skulls", 17: "Drowned Hall",
	18: "Kindling", 19: "Bellows", 20: "Anvil", 21: "The Source",
}

var difficulty := 2
var player: CharacterBody2D = null
var player_items := {}
var player_current_lifes := 3:
	set(value):
		player_current_lifes = value
		player_lifes_changed.emit()
var preselected_map := -1
var current_map := 0
var test_map := false
var story := "intro"
var game_data := {"max_map": 1}
var save_enabled := true # switched off by the tests


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_game_data()
	_fit_window()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fullscreen"):
		var window := get_window()
		window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN


## Uses the largest whole-number scale that fits the screen, so pixels stay square.
func _fit_window() -> void:
	if DisplayServer.get_name() == "headless" or Engine.is_embedded_in_editor():
		return
	var window := get_window()
	var base := Vector2i(window.content_scale_size)
	var usable := DisplayServer.screen_get_usable_rect(window.current_screen)
	var factor := maxi(1, mini(usable.size.x / base.x, (usable.size.y - 40) / base.y))
	window.size = base * factor
	window.position = usable.position + (usable.size - window.size) / 2


func init_player_current_lifes() -> void:
	player_current_lifes = INITIAL_LIFES[difficulty]


func add_item_to_player(item: String) -> void:
	_set_item(item, player_items.get(item, 0) + 1)


func remove_item_from_player(item: String) -> void:
	if has_player_item(item):
		_set_item(item, player_items[item] - 1)


func has_player_item(item: String) -> bool:
	return player_items.get(item, 0) > 0


func update_player_items_in_ui() -> void:
	for item: String in player_items:
		player_item_changed.emit(item, player_items[item])


## Items are only carried over to the next map on Easy and Normal, after the tutorial.
func reset_player_items() -> void:
	if difficulty >= 4 or current_map <= TUTORIAL_MAPS:
		player_items.clear()
		for item in ITEMS:
			player_item_changed.emit(item, 0)


func is_preselected_map() -> bool:
	return preselected_map > -1


func reach_map(map: int) -> void:
	if map <= MAP_COUNT and game_data.max_map < map:
		game_data.max_map = map
		save_game_data()


func save_game_data() -> void:
	if not save_enabled:
		return
	var file := FileAccess.open_encrypted_with_pass(GAME_DATA_PATH, FileAccess.WRITE, GAME_DATA_PASS)
	if file == null:
		push_warning("Could not write savegame: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_line(JSON.stringify(game_data))


func load_game_data() -> void:
	if not FileAccess.file_exists(GAME_DATA_PATH):
		return
	var file := FileAccess.open_encrypted_with_pass(GAME_DATA_PATH, FileAccess.READ, GAME_DATA_PASS)
	if file == null:
		push_warning("Savegame is not readable, starting fresh.")
		return
	var data: Variant = JSON.parse_string(file.get_line())
	if data is Dictionary and data.has("max_map"):
		game_data.max_map = clampi(int(data.max_map), 1, MAP_COUNT)


func _set_item(item: String, amount: int) -> void:
	player_items[item] = amount
	player_item_changed.emit(item, amount)
