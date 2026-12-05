class_name MagmaBall
extends Area2D
## Bola de magma da "chuva de magma": sobe, faz arco e cai no ponto avisado pela marca no chão.

const GRAVITY := 1500.0

var velocity: Vector2 = Vector2.ZERO
var ground_y: float = 900.0
var _sprite: Sprite2D
var _meteor: Array[Texture2D] = []
var _t: float = 0.0


## Lança de 'from' para cair em target_x (calcula o tempo de voo para acertar a marca).
static func launch(parent: Node, from: Vector2, target_x: float, ground: float) -> MagmaBall:
	var ball := MagmaBall.new()
	ball.position = from
	ball.ground_y = ground
	var vy := -1150.0
	var t := (-vy + sqrt(vy * vy + 2.0 * GRAVITY * (ground - from.y))) / GRAVITY
	ball.velocity = Vector2((target_x - from.x) / t, vy)
	parent.add_child(ball)
	var marker := GroundMarker.new()
	marker.position = Vector2(target_x, ground)
	marker.life = t
	marker.radius = 60.0
	parent.add_child(marker)
	return ball


func _ready() -> void:
	add_to_group(BossHazards.GROUP)
	collision_layer = 0
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 30.0
	shape.shape = circle
	add_child(shape)
	_sprite = Sprite2D.new()
	for i in 5:
		_meteor.append(load("res://assets/characters/bosses/magnar/meteor_%d.png" % i) as Texture2D)
	_sprite.texture = _meteor[0]
	_sprite.scale = Vector2(0.85, 0.85)
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	velocity.y += GRAVITY * delta
	position += velocity * delta
	_t += delta
	_sprite.texture = _meteor[int(_t * 14.0) % _meteor.size()]
	_sprite.rotation = velocity.angle() - deg_to_rad(135.0)     # o desenho aponta para baixo-esquerda
	for body in get_overlapping_bodies():
		var hero := body as PlayerPlatformer
		if hero != null:
			hero.take_hit(1, global_position.x)
	if position.y >= ground_y - 20.0 and velocity.y > 0.0:
		BurstFx.spawn(get_parent(), Vector2(position.x, ground_y), 0.7, 90.0, 110.0)
		queue_free()
