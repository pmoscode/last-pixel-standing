extends KinematicBody2D

export var ACCELERATION = 300
export var MAX_SPEED = 50
export var FRICTION = 200

onready var hurtbox = $Hurtbox
onready var hitbox = $Hitbox
onready var enemy_sprite = $Enemy

var player_data = PlayerData
var velocity = Vector2.ZERO

signal enemy_died

func _ready():
	hurtbox.connect("hurtanimation_finished", self, "enemy_died_animation_finished")

func _physics_process(delta):
	if player_data.player != null:
		var direction = global_position.direction_to(player_data.player.global_position)
		velocity = velocity.move_toward(direction * MAX_SPEED, ACCELERATION * delta)

	enemy_sprite.flip_h = velocity.x < 0
	
	velocity = move_and_slide(velocity)

func hurt(hit_points):
	_on_Hurtbox_area_entered(null)

func _on_Hurtbox_area_entered(area):
	hurtbox.create_hit_effect(enemy_sprite.position, velocity.x)

func enemy_died_animation_finished():
	emit_signal("enemy_died")
	queue_free()
