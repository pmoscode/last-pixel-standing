class_name Fx
## Small one-shot effects. Purely cosmetic, never touches gameplay state.

const DISSOLVE := preload("res://Effects/dissolve.gdshader")
const LIGHT := preload("res://Effects/light.tres")


## Square pixels flying apart.
static func burst(source: Node, at: Vector2, color: Color, amount := 20, speed := 80.0) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = 0.8
	p.spread = 180.0
	p.gravity = Vector2(0, 60)
	p.initial_velocity_min = speed * 0.25
	p.initial_velocity_max = speed
	p.damping_min = speed * 0.6
	p.damping_max = speed * 0.9
	p.scale_amount_min = 1.0
	p.scale_amount_max = 4.0
	p.color = color * 1.6
	p.color_ramp = fade_ramp()
	p.material = unshaded()
	_spawn(source, p, at)
	p.emitting = true
	p.finished.connect(p.queue_free)


static func light_flash(source: Node, at: Vector2, color: Color, size := 1.0, energy := 3.0, time := 0.5) -> void:
	var l := PointLight2D.new()
	l.texture = LIGHT
	l.texture_scale = size
	l.color = color
	l.energy = energy
	_spawn(source, l, at)
	var tween := l.create_tween()
	tween.tween_property(l, "energy", 0.0, time)
	tween.tween_callback(l.queue_free)


static func flash(sprite: Sprite2D) -> void:
	sprite.modulate = Color(5, 5, 5)
	sprite.create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.25)


static func dissolve(sprite: Sprite2D, color: Color, time := 0.6) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = DISSOLVE
	mat.set_shader_parameter("edge_color", color * 2.0)
	sprite.material = mat
	sprite.create_tween().tween_method(
		func(v: float) -> void: mat.set_shader_parameter("progress", v), 0.0, 1.0, time)


static func shake(source: Node, strength: float) -> void:
	source.get_tree().call_group("shake_camera", "shake", strength)


static func fade_ramp() -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	return g


static func unshaded() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return m


static func _spawn(source: Node, node: Node2D, at: Vector2) -> void:
	node.z_index = 4
	source.get_tree().current_scene.add_child(node)
	node.global_position = at
	node.reset_physics_interpolation()
