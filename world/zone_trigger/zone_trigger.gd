class_name ZoneTrigger
extends Area2D
## Gatilho invisível: quando o herói entra, emite `triggered` (uma vez).
## Ligue o sinal a qualquer método (ex.: StormController.start_storm) na aba Nó > Sinais.

signal triggered

@export var one_shot: bool = true

var _done: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body is PlayerPlatformer and not (_done and one_shot):
		_done = true
		triggered.emit()
