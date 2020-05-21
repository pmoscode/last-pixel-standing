extends Node

var difficulty_options = {
	"ewt": "Easy (with tutorial)",
	"ewot": "Easy (without tutorial)",
	"nwt": "Normal (with tutorial)",
	"nwot": "Normal (without tutorial)",
	"h": "Hard",
	"n": "Nightmare"	
}

var difficulty: int = 2
var player = null setget set_player
var player_items = {}
var map_count = 7

signal player_item_changed(item, new_value)

func get_difficulty_of_menu_index(index: int):
	var keys = difficulty_options.keys()
	
	return keys[index]

func set_player(value):
	player = value

func add_item_to_player(item):
	if not player_items.has(item):
		player_items[item] = 1
	else:
		player_items[item] += 1
	
	emit_signal("player_item_changed", item, player_items[item])

func remove_item_from_player(item):
	if has_player_item(item):
		player_items[item] -= 1
		emit_signal("player_item_changed", item, player_items[item])

func has_player_item(item):
	return player_items.has(item) and player_items[item] > 0
	
func reset_player_items():
	var nodes = get_tree().get_nodes_in_group("item_count")
	for node in nodes:
		node.text = "0"
	player_items = {}
