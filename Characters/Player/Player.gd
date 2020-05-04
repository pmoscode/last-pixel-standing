extends KinematicBody2D

export var ACCELERATION = 500
export var MAX_SPEED = 100
export var ROLL_SPEED = 120
export var FRICTION = 500

signal player_died
signal player_dying
signal player_dropped_item(item)

onready var animationPlayer = $AnimationPlayer
onready var animationTree = $AnimationTree
onready var animationState = animationTree.get("parameters/playback")
onready var hurtbox = $Hurtbox
onready var sprite = $Player
onready var sound = $AudioStreamPlayer2D

var walk_direction = 0
var velocity = Vector2.ZERO
var playerData = PlayerData
var is_dead = false

func _ready():
	hurtbox.get_node("CollisionShape2D").disabled = false
	animationTree.active = true
	hurtbox.connect("hurtanimation_finished", self, "player_died_animation_finished")

func _physics_process(delta):
	
	if is_dead:
		velocity = Vector2.ZERO
		animationState.travel("Idle")
		return
	
	var input_vector = Vector2.ZERO
	input_vector.x = Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
	input_vector.y = Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
	input_vector = input_vector.normalized()
	
	check_item_drop()
	
	if input_vector != Vector2.ZERO:
		animationTree.set("parameters/Idle/blend_position", input_vector)
		animationTree.set("parameters/Run/blend_position", input_vector)

		animationState.travel("Run")
		walk_direction = -input_vector.x
		velocity = velocity.move_toward(input_vector * MAX_SPEED, ACCELERATION * delta)
	else:
		animationState.travel("Idle")
		velocity = velocity.move_toward(Vector2.ZERO, FRICTION * delta)
	
	velocity = move_and_slide(velocity)

func add_item(item: String):
	playerData.add_item(item)

func check_item_drop():
	if Input.is_action_just_pressed("ui_item_1"):
		emit_signal("player_dropped_item", "dynamite")

	if Input.is_action_just_pressed("ui_item_2"):
		emit_signal("player_dropped_item", "bear_trap")

func die():
	hurtbox.create_hit_effect(sprite.position, walk_direction)
	sound.play()

func _on_Hurtbox_area_entered(area):
	die()

func player_died_animation_finished():
	hurtbox.get_node("CollisionShape2D").disabled = true
	is_dead = true
	emit_signal("player_dying")

func _on_AudioStreamPlayer2D_finished():
	emit_signal("player_died")
