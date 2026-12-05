class_name LavaWave
extends Area2D
## Onda de lava do "soco sísmico": corre pelo chão até sair da arena. Pule por cima!

var direction: float = 1.0
var speed: float = 470.0
var min_x: float = 0.0
var max_x: float = 2000.0


func _ready() -> void:
	add_to_group(BossHazards.GROUP)
	collision_layer = 0
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(80.0, 110.0)
	shape.shape = rect
	shape.position = Vector2(0.0, -55.0)
	add_child(shape)
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = (load(BossHazards.BURST_FRAMES) as SpriteFrames).duplicate()
	sprite.centered = false
	sprite.offset = Vector2(-320.0, -424.0)
	sprite.scale = Vector2(0.9, 0.9)
	sprite.animation = &"burst"
	sprite.sprite_frames.set_animation_loop(&"burst", true)
	sprite.play(&"burst")
	add_child(sprite)


func _physics_process(delta: float) -> void:
	position.x += direction * speed * delta
	if position.x < min_x - 150.0 or position.x > max_x + 150.0:
		queue_free()
		return
	for body in get_overlapping_bodies():
		var hero := body as PlayerPlatformer
		if hero != null:
			hero.take_hit(1, global_position.x)
