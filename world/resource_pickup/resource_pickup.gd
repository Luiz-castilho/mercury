class_name ResourcePickup
extends Area2D
## Recurso coletável (cristal verde). Flutua e brilha; some ao ser tocado pelo astronauta.

signal collected

@export var texture: Texture2D

var _sprite: Sprite2D
var _t: float = 0.0
var _taken: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 30.0
	shape.shape = circle
	add_child(shape)
	_sprite = Sprite2D.new()
	_sprite.texture = texture
	_sprite.scale = Vector2(0.8, 0.8)
	add_child(_sprite)
	_t = randf() * TAU
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_t += delta
	_sprite.position.y = sin(_t * 2.2) * 7.0
	_sprite.modulate = Color(1, 1, 1).lerp(Color(1.35, 1.35, 1.35), 0.5 + 0.5 * sin(_t * 4.0))


func _on_body_entered(body: Node) -> void:
	if _taken or not body is PlayerPlatformer:
		return
	_taken = true
	collected.emit()
	set_deferred(&"monitoring", false)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_sprite, "scale", Vector2(1.6, 1.6), 0.2)
	tween.tween_property(_sprite, "modulate:a", 0.0, 0.2)
	tween.chain().tween_callback(queue_free)
