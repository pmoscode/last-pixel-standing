extends KinematicBody2D

export var ACCELERATION = 300
export var MAX_SPEED = 50
export var FRICTION = 200

onready var hurtbox = $Hurtbox
onready var hitbox = $Hitbox
onready var enemy_sprite = $Enemy
onready var animated_enemy_sprite = $AnimatedEnemy
onready var sound = $AudioStreamPlayer2D
onready var soft_collision = $SoftCollision

var velocity = Vector2.ZERO
var is_dead = false

signal enemy_died

func _ready():
	hurtbox.connect("hurtanimation_finished", self, "enemy_died_animation_finished")

func _physics_process(delta):
	if Global.player != null and not is_dead:
		var direction = global_position.direction_to(Global.player.global_position)
		velocity = velocity.move_toward(direction * MAX_SPEED, ACCELERATION * delta)

	if is_dead:
		velocity = Vector2.ZERO
		
	# enemy_sprite.flip_h = velocity.x < 0
	animated_enemy_sprite.flip_h = velocity.x < 0
	
	if soft_collision.is_colliding():
		velocity += soft_collision.get_push_vector() * delta * 500
	
	velocity = move_and_slide(velocity)

func hurt(hit_points):
	_on_Hurtbox_area_entered(null)

func _on_Hurtbox_area_entered(_area):
	hurtbox.create_hit_effect(enemy_sprite.position, velocity.x)
	# hurtbox.create_hit_effect(animated_enemy_sprite.position, velocity.x)
	animated_enemy_sprite.stop()
	sound.play()

func enemy_died_animation_finished():
	is_dead = true

func _on_AudioStreamPlayer2D_finished():
	emit_signal("enemy_died")
	queue_free()
