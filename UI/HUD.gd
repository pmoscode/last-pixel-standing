extends Control

const SPECIAL_ICONS := {
	"salt": preload("res://Ressources/Items/Salt/salt.png"),
	"flare": preload("res://Ressources/Items/Flare/flare.png"),
	"water": preload("res://Ressources/Items/Water/water.png"),
}

@onready var _counters := {
	"dynamite": $Items/HBox/DynamiteCount,
	"bear_trap": $Items/HBox/BearTrapCount,
	"special": $Items/HBox/SpecialCount,
}


func _ready() -> void:
	Global.player_item_changed.connect(_on_player_item_changed)
	Global.player_lifes_changed.connect(_update_lifes)
	Global.special_item_changed.connect(_update_special)
	_update_special()
	_update_lifes()


func _on_player_item_changed(item: String, new_value: int) -> void:
	if item == Global.special_item:
		item = "special"
	if not _counters.has(item):
		return
	var label: Label = _counters[item]
	label.text = str(new_value)
	label.modulate = Color(2, 1.6, 0.6)
	create_tween().tween_property(label, "modulate", Color.WHITE, 0.4)


func _update_special() -> void:
	var item := Global.special_item
	for node: Control in [$Items/HBox/SpecialKey, $Items/HBox/Special, $Items/HBox/SpecialCount]:
		node.visible = item != ""
	$Items.reset_size()
	if item != "":
		$Items/HBox/Special.texture = SPECIAL_ICONS[item]
		_counters.special.text = str(Global.player_items.get(item, 0))


func _update_lifes() -> void:
	var lifes := Global.player_current_lifes
	$Lifes/HBox/Full.visible = lifes > 0
	$Lifes/HBox/Full.custom_minimum_size.x = lifes * 30
	$Lifes/HBox/Empty.visible = lifes < 4
	$Lifes/HBox/Empty.custom_minimum_size.x = (4 - lifes) * 30
