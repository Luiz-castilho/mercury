class_name LevelExit
extends Area2D
## Chegada da fase (o farol). Emite "reached" quando o herói entra.

signal reached

@export var size: Vector2 = Vector2(140, 320)
@export var texture: Texture2D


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
	if body is PlayerPlatformer:
		reached.emit()
