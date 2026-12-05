class_name GrappleAnchor
extends Node2D
## Bloco de ancoragem: o astronauta pode prender o gancho (tecla E) nele e balançar na corda.
## Fica pulsando para o jogador achar. A posição do nó é o ponto onde a corda prende.

@export var texture: Texture2D

var active: bool = false
var _sprite: Sprite2D
var _t: float = 0.0


func _ready() -> void:
	add_to_group(&"grapple_anchor")
	_sprite = Sprite2D.new()
	_sprite.texture = texture
	add_child(_sprite)
	_t = randf() * TAU


func _process(delta: float) -> void:
	_t += delta
	var pulse := 0.5 + 0.5 * sin(_t * 3.0)
	_sprite.modulate = Color(1, 1, 1).lerp(Color(1.4, 1.25, 1.0), 1.0 if active else pulse * 0.6)
	_sprite.scale = Vector2.ONE * (1.0 + 0.04 * pulse)
