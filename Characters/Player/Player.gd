extends CharacterBody2D

signal player_died
signal player_dying
signal player_dropped_item(item: String)

enum State { DYNAMIC, STATIC }

@export var acceleration := 500.0
@export var max_speed := 100.0
@export var friction := 500.0

var walk_direction := 0.0
var state := State.DYNAMIC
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
	for i in Global.ITEMS.size():
		if Input.is_action_just_pressed("ui_item_%d" % (i + 1)):
			player_dropped_item.emit(Global.ITEMS[i])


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
	Global.add_item_to_player(item)


func hurt(_hit_points: int) -> void:
	hurtbox.create_hit_effect(sprite.position, walk_direction)
	sound.play()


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
