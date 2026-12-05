class_name BreakableBlock
extends StaticBody2D
## Bloco que só quebra com a LANÇA ARREMESSADA (tecla I para a frente, U para cima).
## Serve para a parede trincada (esconde o gancho) e a estalactite (esconde a espada).
## Laser e golpes corpo a corpo NÃO quebram: só a lança arremessada (camada "breakable").

signal broken

@export var fall_on_break: bool = false     # estalactite: cai antes de sumir

@onready var _health: HealthComponent = $HealthComponent
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	_health.died.connect(_on_died)


func _on_died() -> void:
	broken.emit()
	_hurtbox.enabled = false
	_shape.set_deferred("disabled", true)
	var tween := create_tween()
	if fall_on_break:
		tween.tween_property(self, "position:y", position.y + 400.0, 0.6)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.6)
	tween.tween_callback(queue_free)
