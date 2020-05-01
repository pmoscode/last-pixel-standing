extends KinematicBody2D

export var ACCELERATION = 500
export var MAX_SPEED = 100
export var ROLL_SPEED = 120
export var FRICTION = 500

signal player_died

onready var animationPlayer = $AnimationPlayer
onready var animationTree = $AnimationTree
onready var animationState = animationTree.get("parameters/playback")
onready var hurtbox = $Hurtbox
onready var sprite = $Player

var walk_direction = 0
var velocity = Vector2.ZERO

var items = {}

func _ready():
	animationTree.active = true

func _physics_process(delta):
	var input_vector = Vector2.ZERO
	input_vector.x = Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
	input_vector.y = Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
	input_vector = input_vector.normalized()
	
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

func add_item(item):
	if not items.has(item):
		items[item] = 1
	else:
		items[item] += 1
	
	print(items)

func _on_Hurtbox_area_entered(area):
	hurtbox.create_hit_effect(sprite.position, walk_direction)
	print("player died")
	hurtbox.connect("hurtanimation_finished", self, "player_died_animation_finished")

func player_died_animation_finished():
	emit_signal("player_died")
