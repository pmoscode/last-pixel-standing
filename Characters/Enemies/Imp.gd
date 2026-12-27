extends "res://Characters/Enemies/GenericEnemy.gd"
## Runs up to the hero, lights its bomb and takes everybody around with it.

const FUSE_DISTANCE := 46.0
const FUSE_SECONDS := 0.9
const BLAST_RADIUS := 62.0
const BLAST_DAMAGE := 2

var _fuse := 0.0


func _ready() -> void:
	super()
	$Hitbox.set_deferred("monitoring", false) # only the bomb hurts


func _physics_process(delta: float) -> void:
	if _fuse <= 0.0 or is_dead:
		super(delta)
		if not is_dead and not asleep and _stunned <= 0.0 and _reaches_hero(FUSE_DISTANCE):
			_fuse = FUSE_SECONDS
		return
	_fuse -= delta
	velocity = Vector2.ZERO
	var blink := fmod(_fuse, 0.2) < 0.1
	sprite.modulate = Color(3, 2.2, 1.4) if blink else Color.WHITE
	sprite.scale = Vector2.ONE * (1.0 + 0.25 * (1.0 - _fuse / FUSE_SECONDS))
	if _fuse <= 0.0:
		hurt(health)


func _die(kind: String) -> void:
	super(kind)
	var center := global_position + Vector2(0, -8)
	Fx.light_flash(self, center, Color(1.0, 0.6, 0.25), 1.6, 3.5, 0.9)
	Fx.burst(self, center, Color(1.0, 0.55, 0.15), 60, 200.0)
	Fx.burst(self, center, Color(1.0, 0.9, 0.5), 30, 110.0)
	Fx.shake(self, 8.0)
	for enemy in map.enemies.get_children():
		if enemy != self and enemy.global_position.distance_to(global_position) < BLAST_RADIUS:
			enemy.hurt.call_deferred(BLAST_DAMAGE, "blast")
	if _reaches_hero(BLAST_RADIUS):
		Global.player.hit_by_blast()


## Neither the imp nor its bomb gets through walls.
func _reaches_hero(distance: float) -> bool:
	var hero := Global.player
	if hero == null or hero.global_position.distance_to(global_position) > distance:
		return false
	var ray := PhysicsRayQueryParameters2D.create(global_position, hero.global_position, 1)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()
