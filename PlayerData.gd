extends Node2D

var player = null setget set_player
var items = {}

signal item_changed(item, new_value)

func set_player(value):
	player = value

func add_item(item):
	if not items.has(item):
		items[item] = 1
	else:
		items[item] += 1
	
	emit_signal("item_changed", item, items[item])

func remove_item(item):
	if has_item(item):
		items[item] -= 1
		emit_signal("item_changed", item, items[item])

func has_item(item):
	return items.has(item) and items[item] > 0
