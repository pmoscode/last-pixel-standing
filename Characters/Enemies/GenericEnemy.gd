extends CharacterBody2D

signal enemy_died
signal enemy_hurt

@export var acceleration := 300.0
@export var max_speed := 50.0
@export var max_health := 1
## Kinds of damage it does not care about: fire, blast, spike, pit
@export var immune_to: PackedStringArray
## The special weapon that finishes it at once: salt, light, water
@export var weak_to := ""
## Item that is handed out when nothing is left to hurt it with
@export_enum("dynamite", "bear_trap", "salt", "flare", "water") var ammo := "bear_trap"
## Needs no trap, it takes care of itself
@export var self_destructs := false
## Never joins the hunt on its own, only wakes up when the hero is close
@export var ambushes := false
@export var wake_distance := 75.0
@export_group("Look")
@export var glow_color := Color(0.4, 1.0, 0.4)
## Hovering enemies float, all others waddle.
@export var hovers := false

var is_dead := false
var asleep := false
var slowed := 0 # number of salt and water patches it stands in
var map: Node2D # set by the map
var _stunned := 0.0
var _time := randf() * TAU
var _sprite_origin: Vector2
var _facing := 1.0

@onready var health := max_health
@onready var hurtbox: Area2D = $Hurtbox
@onready var soft_collision: Area2D = $SoftCollision
@onready var sprite: Sprite2D = $Sprite
@onready var glow: PointLight2D = $Glow
@onready var shadow: Sprite2D = $Shadow
@onready var sound: AudioStreamPlayer2D = $AudioStreamPlayer2D
@onready var health_indicator: ProgressBar = $TopLevelPosition/HealthIndicator


func _ready() -> void:
	_sprite_origin = sprite.position
	glow.color = glow_color
	health_indicator.max_value = max_health
	health_indicator.value = health
	health_indicator.visible = max_health > 1


func _physics_process(delta: float) -> void:
	if is_dead:
		velocity = Vector2.ZERO
	elif asleep:
		velocity = velocity.move_toward(Vector2.ZERO, acceleration * delta)
	elif _stunned > 0.0:
		_stunned -= delta
		velocity = velocity.move_toward(Vector2.ZERO, 350.0 * delta)
	elif Global.player != null:
		var direction := global_position.direction_to(Global.player.global_position)
		velocity = velocity.move_toward(direction * max_speed * (0.45 if slowed > 0 else 1.0), acceleration * delta)
	velocity += soft_collision.get_push_vector() * delta * 500.0
	move_and_slide()
	_animate(delta)


func _animate(delta: float) -> void:
	if is_dead:
		return
	if Global.player != null: # whoever stands further down is drawn in front
		z_index = 2 if global_position.y > Global.player.global_position.y else 0
	if absf(velocity.x) > 2.0:
		_facing = signf(velocity.x)
	sprite.flip_h = _facing < 0.0
	if hovers:
		_time += delta * (1.5 if asleep else 4.0)
		sprite.position.y = _sprite_origin.y + sin(_time) * 3.0
		sprite.rotation = velocity.x * 0.002
		shadow.modulate.a = 0.75 + 0.2 * sin(_time)
	elif asleep: # only breathing
		_time += delta * 2.0
		var breath := sin(_time) * 0.025
		sprite.position.y = _sprite_origin.y
		sprite.rotation = 0.0
		sprite.scale = Vector2(1.0 - breath, 1.0 + breath)
	else:
		_time += delta * (4.0 + velocity.length() * 0.14)
		var step := absf(sin(_time))
		sprite.position.y = _sprite_origin.y - step * 3.0
		sprite.rotation = sin(_time) * 0.09
		sprite.scale = Vector2(1.04 - step * 0.06, 0.96 + step * 0.06)


func sleep() -> void:
	asleep = true
	sprite.modulate = Color(0.5, 0.5, 0.65)
	glow.energy = 0.25


func wake() -> void:
	if not asleep:
		return
	asleep = false
	var tween := create_tween().set_parallel()
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.3)
	tween.tween_property(glow, "energy", 0.9, 0.3)
	Fx.burst(self, global_position + _sprite_origin, glow_color, 8, 50.0)


## Thrown back and dazed for a moment.
func repel(from: Vector2) -> void:
	if asleep and ambushes:
		return
	wake()
	daze(1.1)
	velocity = from.direction_to(global_position) * 260.0


func daze(seconds: float) -> void:
	if not asleep:
		_stunned = maxf(_stunned, seconds)


func is_hurt_by(kind: String) -> bool:
	if kind in Global.SPECIAL_KINDS:
		return kind == weak_to
	if kind in ["spike", "pit"] and is_in_group("enemy_air"):
		return false
	return not kind in immune_to


func hurt(hit_points: int, kind := "") -> void:
	if is_dead or not is_hurt_by(kind):
		return
	wake()
	health -= health if kind != "" and kind == weak_to else hit_points
	health_indicator.value = maxi(health, 0)
	max_speed = maxf(max_speed - 20.0, 15.0)
	acceleration -= 50.0
	Fx.flash(sprite)
	if health > 0:
		Fx.burst(self, global_position + _sprite_origin, glow_color, 10, 60.0)
		enemy_hurt.emit()
		return
	_die(kind)


func _die(_kind: String) -> void:
	is_dead = true
	hurtbox.create_hit_effect(_sprite_origin, velocity.x)
	Fx.dissolve(sprite, glow_color)
	Fx.burst(self, global_position + _sprite_origin, glow_color, 36, 110.0)
	create_tween().tween_property(glow, "energy", 0.0, 0.5)
	health_indicator.hide()
	sound.play()
	enemy_died.emit()


func is_enemy_dead() -> bool:
	return is_dead


func _on_audio_finished() -> void:
	queue_free()


func _on_hitbox_area_entered(area: Area2D) -> void:
	var target := area.get_parent()
	if target.has_method("hurt"):
		target.hurt(1)
