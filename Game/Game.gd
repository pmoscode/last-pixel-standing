extends Node2D

const DROPPABLE := {
	"dynamite": preload("res://Ressources/Items/Dynamite.tscn"),
	"bear_trap": preload("res://Ressources/Items/BaerTrap.tscn"),
	"salt": preload("res://Ressources/Items/Salt.tscn"),
	"flare": preload("res://Ressources/Items/Flare.tscn"),
	"water": preload("res://Ressources/Items/Water.tscn"),
}
const DROP_DISTANCE := 45.0
const DROP_CORRECTION := Vector2(-12, -15)
const REPEL_RADIUS := 170.0
const MENU := "res://UI/MainMenu.tscn"
const STORY := "res://Game/Story.tscn"

var game_started := false
var _map: Node2D
var _losing := false

@onready var player: CharacterBody2D = $Player
@onready var camera: Camera2D = $Camera2D
@onready var countdown_timer: Timer = $CountdownTimer
@onready var no_ammo_timer: Timer = $NoAmmoTimer
@onready var countdown_ui: Control = $CanvasLayer/Countdown
@onready var map_label: Label = $CanvasLayer/Countdown/VBox/MapName
@onready var flavour_label: Label = $CanvasLayer/Countdown/VBox/Flavour
@onready var countdown_label: Label = $CanvasLayer/Countdown/VBox/Number
@onready var message: Label = $CanvasLayer/Message
@onready var fader: ColorRect = $CanvasLayer/Fader
@onready var pause_menu: Control = $CanvasLayer/PauseMenu


func _ready() -> void:
	Global.player = player
	Global.reset_player_items()
	Global.update_player_items_in_ui()
	player.player_repelled.connect(_on_player_repelled)
	setup_map(_first_map())


func _process(_delta: float) -> void:
	if game_started and Input.is_action_just_pressed("ui_cancel"):
		_set_paused(not get_tree().paused)


func _first_map() -> int:
	if Global.test_map:
		return Global.TEST_MAP
	if Global.is_preselected_map():
		return Global.preselected_map
	if Global.current_map > 0:
		return Global.current_map
	return 1 if Global.difficulty in [0, 2] else Global.TUTORIAL_MAPS + 1


func setup_map(map: int) -> void:
	Global.current_map = map
	if _map != null:
		_map.queue_free()
		remove_child(_map)
	_map = load("res://Maps/Map_%d.tscn" % map).instantiate()
	_map.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_map)
	_map.setup_map()
	Global.special_item = Global.SPECIAL_ITEMS[_map.biome] if map >= Global.FIRST_SPECIAL_MAP and map != Global.TEST_MAP else ""
	_map.map_finished.connect(change_map)
	_map.exit_is_visible.connect($AudioExitVisible.play)
	_map.map_unresolvable.connect(check_level_state)

	get_tree().paused = true
	player.set_state_static()
	player.position = _map.player_marker.position
	player.reset_physics_interpolation()
	map_label.text = _map.map_name
	flavour_label.text = _map.flavour
	_limit_camera(_map.camera_limit.position)
	Global.reach_map(map)
	Music.play(_map.biome)
	await _fade(0.0)
	_start_countdown()


## Maps smaller than the screen are centered.
func _limit_camera(limit: Vector2) -> void:
	var view := get_viewport_rect().size
	var margin := ((view - limit) / 2.0).max(Vector2.ZERO)
	camera.limit_left = int(-margin.x)
	camera.limit_top = int(-margin.y)
	camera.limit_right = int(limit.x + margin.x)
	camera.limit_bottom = int(limit.y + margin.y)
	camera.reset_smoothing()


func _start_countdown() -> void:
	countdown_ui.show()
	for number in [3, 2, 1]:
		countdown_label.text = str(number)
		countdown_label.pivot_offset = countdown_label.size / 2.0
		countdown_label.scale = Vector2(1.8, 1.8)
		create_tween().tween_property(countdown_label, "scale", Vector2.ONE, 0.3) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		countdown_timer.start()
		await countdown_timer.timeout
	countdown_ui.hide()
	get_tree().paused = false
	player.set_state_dynamic()
	_map.start_hunt()
	game_started = true


func change_map() -> void:
	if not game_started:
		return
	_stop_game()
	$AudioLevelComplete.play()
	Global.defeats = 0
	if Global.rules.refill:
		Global.init_player_current_lifes()
	var next := Global.current_map + 1
	if Global.is_preselected_map() or Global.test_map:
		_show_message("Map cleared!")
		await get_tree().create_timer(2.0).timeout
		await _leave(MENU)
	elif next > Global.MAP_COUNT:
		Global.story = "ending"
		await _leave(STORY)
	elif Global.CHAPTERS.has(next):
		Global.current_map = next
		Global.story = Global.CHAPTERS[next]
		await _leave(STORY)
	else:
		await _fade(1.0)
		Global.reset_player_items()
		setup_map(next)


func _on_player_dying() -> void:
	# The life is taken after the sound ended
	_show_message("Game Over" if Global.player_current_lifes <= 1 and not Global.rules.hearts_absorb else "Battle lost")


func _on_player_died() -> void:
	if _losing or not game_started:
		return
	_losing = true
	Global.player_current_lifes -= 1
	Global.defeats += 1
	_stop_game()
	$AudioGameOver.play()
	if Global.player_current_lifes <= 0 and not Global.rules.hearts_absorb:
		await _leave(MENU)
	else:
		await _fade(1.0)
		if Global.rules.hearts_absorb:
			Global.init_player_current_lifes()
		get_tree().reload_current_scene()


func _on_player_repelled() -> void:
	_map.repel_enemies(player.global_position, REPEL_RADIUS)


func _stop_game() -> void:
	game_started = false
	pause_menu.hide()
	get_tree().paused = true
	player.set_state_static()


func _leave(scene: String) -> void:
	await _fade(1.0)
	get_tree().paused = false
	Global.player = null
	if scene == MENU:
		Global.preselected_map = -1
		Global.test_map = false
	get_tree().change_scene_to_file(scene)


func _fade(alpha: float) -> void:
	await create_tween().tween_property(fader, "color:a", alpha, 1.2).finished


func _show_message(text: String) -> void:
	message.text = text
	message.show()


func _set_paused(paused: bool) -> void:
	get_tree().paused = paused
	pause_menu.visible = paused
	if paused:
		player.set_state_static()
		pause_menu.focus()
	else:
		player.set_state_dynamic()


func _on_player_dropped_item(item: String) -> void:
	if not Global.has_player_item(item):
		return
	# Items land behind the running hero. Standing still means: on your own feet!
	var at := player.global_position + DROP_CORRECTION - player.velocity.normalized() * DROP_DISTANCE
	if _is_blocked(at + Vector2(5, 5)):
		return
	var trap: Node2D = DROPPABLE[item].instantiate()
	trap.position = _map.traps.to_local(at + Vector2(3, 2))
	_map.traps.add_child(trap)
	Global.remove_item_from_player(item)


func _is_blocked(at: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = at
	var hits := get_world_2d().direct_space_state.intersect_point(query)
	if hits.size() == 1:
		var body: Node = hits[0].collider
		return not (body.is_in_group("enemy") or body.is_in_group("player"))
	return not hits.is_empty()


func check_level_state(ammo: String) -> void:
	if not no_ammo_timer.is_stopped():
		return
	if Global.rules.new_ammo:
		_map.spawn_ammo(ammo)
	else:
		_show_message("No ammo left")
		no_ammo_timer.start()
