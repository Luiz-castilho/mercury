extends Area2D
## Zona SEM dano de queda. Enquanto o herói estiver dentro, o pouso não machuca.
## Fora dela a regra normal continua (fall_damage_speed do herói).
## Uso: Area2D + CollisionShape2D cobrindo o trecho de queda (ex.: piso 1 -> piso 2).

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2            # só enxerga o herói (camada 2)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if body.has_method(&"enter_safe_fall_zone"):
		body.call(&"enter_safe_fall_zone")


func _on_body_exited(body: Node2D) -> void:
	if body.has_method(&"exit_safe_fall_zone"):
		body.call(&"exit_safe_fall_zone")
