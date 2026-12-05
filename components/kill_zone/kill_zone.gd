class_name KillZone
extends Area2D
## Zona de morte instantânea (buracos, abismos). Qualquer corpo da camada
## "player" que tiver o método kill() morre ao entrar.


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body.has_method(&"kill"):
		body.call(&"kill")
