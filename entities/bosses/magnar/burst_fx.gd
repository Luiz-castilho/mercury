class_name BurstFx
extends Node2D
## Explosão de fogo no chão (quadros da cartela do boss) que machuca enquanto dura.
## Use BurstFx.spawn(pai, posição_do_chão, escala, largura, altura).

var _hit_size: Vector2 = Vector2(130, 200)
var _life: float = 0.45
var _zone: Area2D


static func spawn(parent: Node, ground_pos: Vector2, scale_f: float, width: float, height: float) -> BurstFx:
	var fx := BurstFx.new()
	fx.position = ground_pos
	fx.scale = Vector2(scale_f, scale_f)
	fx._hit_size = Vector2(width, height) / scale_f
	parent.add_child(fx)
	return fx


func _ready() -> void:
	add_to_group(BossHazards.GROUP)
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = load(BossHazards.BURST_FRAMES) as SpriteFrames
	sprite.centered = false
	sprite.offset = Vector2(-320.0, -424.0)
	sprite.animation = &"burst"
	sprite.play(&"burst")
	add_child(sprite)
	_zone = Area2D.new()
	_zone.collision_layer = 0
	_zone.collision_mask = 2
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = _hit_size
	shape.shape = rect
	shape.position = Vector2(0.0, -_hit_size.y * 0.5)
	_zone.add_child(shape)
	add_child(_zone)
	sprite.animation_finished.connect(queue_free)


func _physics_process(_delta: float) -> void:
	for body in _zone.get_overlapping_bodies():
		var hero := body as PlayerPlatformer
		if hero != null:
			hero.take_hit(1, global_position.x)
