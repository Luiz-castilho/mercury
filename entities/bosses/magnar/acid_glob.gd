class_name AcidGlob
extends Area2D
## Bola de ácido cuspida pelo MAGNAR: faz arco, cai na marca verde do chão e deixa uma poça tóxica.

const GRAVITY := 1500.0

var velocity: Vector2 = Vector2.ZERO
var ground_y: float = 900.0
var puddle_life: float = 7.0
var _t: float = 0.0


static func launch(parent: Node, from: Vector2, target_x: float, ground: float, fury: bool) -> AcidGlob:
	var glob := AcidGlob.new()
	glob.position = from
	glob.ground_y = ground
	glob.puddle_life = 9.0 if fury else 7.0
	var vy := -820.0
	var t := (-vy + sqrt(vy * vy + 2.0 * GRAVITY * (ground - from.y))) / GRAVITY
	glob.velocity = Vector2((target_x - from.x) / t, vy)
	parent.add_child(glob)
	var marker := GroundMarker.new()
	marker.position = Vector2(target_x, ground)
	marker.life = t
	marker.radius = 70.0
	marker.tint = Color(0.5, 1.0, 0.2)
	parent.add_child(marker)
	return glob


func _ready() -> void:
	add_to_group(BossHazards.GROUP)
	collision_layer = 0
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 24.0
	shape.shape = circle
	add_child(shape)


func _physics_process(delta: float) -> void:
	_t += delta
	velocity.y += GRAVITY * delta
	position += velocity * delta
	queue_redraw()
	for body in get_overlapping_bodies():
		var hero := body as PlayerPlatformer
		if hero != null:
			hero.take_hit(1, global_position.x)
	if position.y >= ground_y - 8.0 and velocity.y > 0.0:
		AcidPuddle.spawn(get_parent(), position.x, ground_y, puddle_life)
		queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 28.0, Color(0.5, 1.0, 0.2, 0.3))
	draw_circle(Vector2.ZERO, 22.0, Color(0.35, 0.85, 0.1))
	draw_circle(Vector2(-6.0, -7.0), 8.0, Color(0.85, 1.0, 0.5))
	draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 24, Color(0.1, 0.35, 0.05), 3.0)
	for i in 3:                                              # pingos de rastro
		draw_circle(-velocity.normalized() * (22.0 + i * 14.0), 8.0 - i * 2.0, Color(0.4, 0.9, 0.15, 0.7))
