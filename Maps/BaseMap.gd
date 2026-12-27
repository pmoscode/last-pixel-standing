extends Node2D

signal map_finished
signal exit_is_visible
signal map_unresolvable(ammo: String)

const ItemChest := preload("res://Ressources/Items/Item chest.tscn")
const HIDDEN := Vector2(-100, -100)

@export var map_name := "Map"
## One line shown below the map name while the countdown runs.
@export var flavour := ""
@export_enum("dungeon", "crypt", "forge") var biome := "dungeon"

var _exit_origin: Vector2
var _wake_timer := 0.0
var _ammo_timer := 1.0

@onready var player_marker: Marker2D = $PlayerMarker
@onready var camera_limit: Marker2D = $CameraLimit
@onready var enemies: Node2D = $Enemies
@onready var items: Node2D = $Items
@onready var traps: Node2D = $Traps
@onready var exit: Area2D = $Items/Exit


func setup_map() -> void:
	for enemy in enemies.get_children():
		_adopt(enemy)
		enemy.sleep()
	_exit_origin = exit.position
	exit.position = HIDDEN
	set_physics_process(false)


## Called when the countdown is over.
func start_hunt() -> void:
	for i in Global.rules.hunters:
		_wake_nearest()
	set_physics_process(true)


## Keeps the number of hunters up and wakes everybody the hero gets too close to.
func _physics_process(delta: float) -> void:
	if Global.player == null:
		return
	_ammo_timer -= delta
	if _ammo_timer <= 0.0: # also notices a last item that was wasted
		_ammo_timer = 1.0
		check_environment_state()
	var hunters := 0
	for enemy in enemies.get_children():
		if enemy.is_dead:
			continue
		if enemy.asleep and enemy.global_position.distance_to(Global.player.global_position) < enemy.wake_distance:
			enemy.wake()
		hunters += int(not enemy.asleep)
	if hunters >= Global.rules.hunters:
		_wake_timer = Global.rules.wake_delay
		return
	_wake_timer -= delta
	if _wake_timer <= 0.0:
		_wake_nearest()
		_wake_timer = Global.rules.wake_delay


func _wake_nearest() -> void:
	var nearest: Node2D = null
	var best := INF
	for enemy in enemies.get_children():
		var distance: float = enemy.global_position.distance_to(Global.player.global_position)
		if enemy.asleep and not enemy.ambushes and not enemy.is_dead and distance < best:
			best = distance
			nearest = enemy
	if nearest != null:
		nearest.wake()


## The pixel flares up when the hero is hit and survives.
func repel_enemies(from: Vector2, radius: float) -> void:
	for enemy in enemies.get_children():
		if not enemy.is_dead and enemy.global_position.distance_to(from) < radius:
			enemy.repel(from)


func _on_enemy_died() -> void:
	check_environment_state()
	if get_alive_enemies("enemy") == 0:
		show_exit()


func show_exit() -> void:
	exit.position = _exit_origin
	exit.reset_physics_interpolation()
	Fx.light_flash(self, exit.global_position, Color(1.0, 0.85, 0.5), 2.0, 3.0, 1.2)
	exit_is_visible.emit()


## Tells the game when an enemy is left that nothing on the map can hurt any more.
func check_environment_state() -> void:
	if items.get_child_count() > 1: # the exit is always there
		return
	for enemy in enemies.get_children():
		if not enemy.is_dead and not enemy.self_destructs and not _can_be_hurt(enemy):
			map_unresolvable.emit(enemy.ammo)
			return


func _can_be_hurt(enemy: Node2D) -> bool:
	for trap in traps.get_children():
		if enemy.is_hurt_by(trap.kind) and (not trap.has_method("trap_is_active") or trap.trap_is_active()):
			return true
	return Global.ITEMS.any(func(item: String) -> bool:
		return Global.has_player_item(item) and enemy.is_hurt_by(Global.ITEM_KIND[item]))


func get_alive_enemies(group: String) -> int:
	return enemies.get_children().filter(func(enemy: Node) -> bool:
		return enemy.is_in_group(group) and not enemy.is_enemy_dead()).size()


func spawn_ammo(item: String) -> void:
	spawn_chest.call_deferred(item, to_global(player_marker.position))


func spawn_chest(item: String, at: Vector2) -> void:
	var chest := ItemChest.instantiate()
	chest.weapon_type = item
	items.add_child(chest)
	chest.global_position = at


## For enemies that join later.
func add_enemy(enemy: Node2D, at: Vector2, push := Vector2.ZERO) -> void:
	enemies.add_child(enemy)
	enemy.global_position = at
	enemy.reset_physics_interpolation()
	_adopt(enemy)
	enemy.velocity = push
	enemy.daze(0.5)


func _adopt(enemy: Node2D) -> void:
	enemy.map = self
	enemy.max_speed += Global.rules.speed - Global.rules.mercy * mini(Global.defeats, Global.MERCY_STEPS)
	# Deferred: a dying enemy may leave others or a chest behind
	enemy.enemy_died.connect(_on_enemy_died, CONNECT_DEFERRED)
	enemy.enemy_hurt.connect(check_environment_state)


func _on_exit_player_exited() -> void:
	map_finished.emit()
