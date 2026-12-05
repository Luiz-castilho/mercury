class_name HazardZone
extends Area2D
## Zona de perigo (espinhos de cristal). Tira 1 de vida e devolve o herói ao último ponto seguro.

@export var size: Vector2 = Vector2(64, 32)
@export var damage: int = 1


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	add_child(shape)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	var hero := body as PlayerPlatformer
	if hero != null:
		hero.take_hit(damage, global_position.x, true)
