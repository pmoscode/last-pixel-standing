extends Node
## Session state shared by all scenes: difficulty, lifes, items and the savegame.

signal player_item_changed(item: String, new_value: int)
signal player_lifes_changed
signal special_item_changed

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
## What the difficulties change, in the order Easy, Normal, Hard, Nightmare:
##   text           shown in the difficulty dialog
##   lifes          hearts at the start
##   hearts_absorb  a hit only costs a heart, the map restarts (with full hearts) after the last one
##   refill         hearts are full again on every new map
##   hunters        enemies chasing the hero at the same time, the others sleep
##   wake_delay     seconds until the next sleeper replaces a dead hunter
##   speed          added to the speed of all enemies
##   mercy          speed taken away per defeat on the same map (up to MERCY_STEPS times)
##   chest_ammo     items per chest
##   new_ammo       a new chest appears when nothing is left to hurt the enemies with
##   keep_items     unused items are carried over to the next map
const RULES: Array[Dictionary] = [
	{
		"text": "Two enemies hunt you at a time, the others sleep until you come close. A hit costs a heart and throws them back. No game over: maps restart with full hearts and get easier with every defeat. Chests hold two items.",
		"lifes": 4, "hearts_absorb": true, "refill": true, "hunters": 2, "wake_delay": 3.0,
		"speed": -15.0, "mercy": 4.0, "chest_ammo": 2, "new_ammo": true, "keep_items": true,
	},
	{
		"text": "Up to four enemies hunt you at a time. One hit loses the battle, but you have three tries for every map.",
		"lifes": 3, "hearts_absorb": false, "refill": true, "hunters": 4, "wake_delay": 1.5,
		"speed": 0.0, "mercy": 0.0, "chest_ammo": 1, "new_ammo": true, "keep_items": true,
	},
	{
		"text": "All enemies hunt you at once and run faster. Two lifes for the whole journey, no extra ammo, and items are lost after every map.",
		"lifes": 2, "hearts_absorb": false, "refill": false, "hunters": 99, "wake_delay": 0.0,
		"speed": 8.0, "mercy": 0.0, "chest_ammo": 1, "new_ammo": false, "keep_items": false,
	},
	{
		"text": "Like Hard, but even faster. And there is only one life.",
		"lifes": 1, "hearts_absorb": false, "refill": false, "hunters": 99, "wake_delay": 0.0,
		"speed": 15.0, "mercy": 0.0, "chest_ammo": 1, "new_ammo": false, "keep_items": false,
	},
]
const RULES_OF_DIFFICULTY: Array[int] = [0, 0, 1, 1, 2, 3]
const MERCY_STEPS := 3
const ITEMS: Array[String] = ["dynamite", "bear_trap", "salt", "flare", "water"]
## What an item does to enemies, see GenericEnemy.is_hurt_by().
const ITEM_KIND := {"dynamite": "blast", "bear_trap": "spike", "salt": "salt", "flare": "light", "water": "water"}
const SPECIAL_KINDS := ["salt", "light", "water"]
## Every chapter has its own weapon in the third slot.
const SPECIAL_ITEMS := {"dungeon": "salt", "crypt": "flare", "forge": "water"}
const FIRST_SPECIAL_MAP := 8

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
var rules: Dictionary:
	get:
		return RULES[RULES_OF_DIFFICULTY[difficulty]]
var defeats := 0 # on the current map
var player: CharacterBody2D = null
var player_items := {}
var player_current_lifes := 3:
	set(value):
		player_current_lifes = value
		player_lifes_changed.emit()
var special_item := "": # empty = the third slot is not in use
	set(value):
		special_item = value
		special_item_changed.emit()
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
	player_current_lifes = rules.lifes


func add_item_to_player(item: String) -> void:
	_set_item(item, player_items.get(item, 0) + 1)


func remove_item_from_player(item: String) -> void:
	if has_player_item(item):
		_set_item(item, player_items[item] - 1)


func get_item_slots() -> Array[String]:
	var slots: Array[String] = ["dynamite", "bear_trap"]
	if special_item != "":
		slots.append(special_item)
	return slots


func can_hurt(target: Node, kind: String) -> bool:
	return target.has_method("hurt") and (not target.has_method("is_hurt_by") or target.is_hurt_by(kind))


func has_player_item(item: String) -> bool:
	return player_items.get(item, 0) > 0


func update_player_items_in_ui() -> void:
	for item: String in player_items:
		player_item_changed.emit(item, player_items[item])


func reset_player_items() -> void:
	if not rules.keep_items or current_map <= TUTORIAL_MAPS:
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
