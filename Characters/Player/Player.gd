extends CharacterBody2D

signal player_died
signal player_repelled # hit, but a heart was left
signal player_dying
signal player_dropped_item(item: String)

const INVULNERABLE_SECONDS := 2.0

enum State { DYNAMIC, STATIC }

@export var acceleration := 500.0
@export var max_speed := 100.0
@export var friction := 500.0

var walk_direction := 0.0
var state := State.DYNAMIC
var _invulnerable := false
var is_dead := false:
	set(value):
		is_dead = value
		hurtbox_shape.set_deferred("disabled", value)

@onready var animation_tree: AnimationTree = $AnimationTree
@onready var animation_state: AnimationNodeStateMachinePlayback = animation_tree.get("parameters/playback")
@onready var hurtbox: Area2D = $Hurtbox
@onready var hurtbox_shape: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var sprite: Sprite2D = $Player
@onready var sound: AudioStreamPlayer2D = $AudioStreamPlayer2D
@onready var dust: CPUParticles2D = $Dust
@onready var light: PointLight2D = $Light


func _ready() -> void:
	animation_tree.active = true
	hurtbox.hurtanimation_finished.connect(_on_hurtanimation_finished)


func _process(_delta: float) -> void:
	light.energy = 1.25 + 0.06 * sin(Time.get_ticks_msec() * 0.004)


func _physics_process(delta: float) -> void:
	if is_dead or state == State.STATIC:
		velocity = Vector2.ZERO
		animation_state.travel("Idle")
		dust.emitting = false
		return
	_move(delta)
	var slots := Global.get_item_slots()
	for i in slots.size():
		if Input.is_action_just_pressed("ui_item_%d" % (i + 1)):
			player_dropped_item.emit(slots[i])


func _move(delta: float) -> void:
	var input := Vector2(
		Input.get_axis("ui_left", "ui_right"),
		Input.get_axis("ui_up", "ui_down")).normalized()
	dust.emitting = input != Vector2.ZERO
	if input != Vector2.ZERO:
		animation_tree.set("parameters/Idle/blend_position", input)
		animation_tree.set("parameters/Run/blend_position", input)
		animation_state.travel("Run")
		walk_direction = -input.x
		velocity = velocity.move_toward(input * max_speed, acceleration * delta)
	else:
		animation_state.travel("Idle")
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	move_and_slide()


func set_state_dynamic() -> void:
	state = State.DYNAMIC


func set_state_static() -> void:
	state = State.STATIC


func add_item(item: String) -> void:
	for i in Global.rules.chest_ammo:
		Global.add_item_to_player(item)


func hurt(_hit_points: int, _kind := "") -> void:
	if _invulnerable:
		return
	if Global.rules.hearts_absorb and not is_dead and Global.player_current_lifes > 1:
		_absorb_hit()
		return
	hurtbox.create_hit_effect(sprite.position, walk_direction)
	sound.play()


## Explosions that do not use a hitbox.
func hit_by_blast() -> void:
	if not is_dead and not hurtbox_shape.disabled:
		hurt(1, "blast")


func _absorb_hit() -> void:
	_invulnerable = true
	Global.player_current_lifes -= 1
	hurtbox_shape.set_deferred("disabled", true)
	Fx.light_flash(self, global_position, Color(0.7, 0.95, 1.0), 2.0, 3.0, 0.6)
	Fx.burst(self, global_position + Vector2(0, -16), Color(0.7, 0.95, 1.0), 30, 150.0)
	Fx.shake(self, 5.0)
	player_repelled.emit()
	var blink := create_tween().set_loops(int(INVULNERABLE_SECONDS / 0.2))
	blink.tween_property(sprite, "modulate:a", 0.3, 0.1)
	blink.tween_property(sprite, "modulate:a", 1.0, 0.1)
	await blink.finished
	_invulnerable = false
	hurtbox_shape.set_deferred("disabled", false) # enemies still touching the hero hit again


func _on_hurtanimation_finished() -> void:
	if is_dead:
		return
	is_dead = true
	Fx.dissolve(sprite, Color(0.6, 0.9, 1.0))
	Fx.burst(self, global_position + Vector2(0, -16), Color(0.7, 0.95, 1.0), 40, 90.0)
	create_tween().tween_property(light, "texture_scale", 0.05, 1.2)
	player_dying.emit()


func _on_audio_finished() -> void:
	player_died.emit()
