class_name FloorZone
extends Area2D
## Marca a região de UM piso. A câmera (ScreenLock) fica presa dentro dela, e as
## bordas marcadas com vento empurram o herói de volta.
##
## Regra de projeto: use vento SÓ onde não existe um limite "de verdade" (parede,
## penhasco). Onde há parede, deixe o vento desligado.
## Ex.: piso 1 = vento à esquerda da nave | piso 2 = vento à direita (onde se cai)
##      e parede à esquerda | piso 3 = definir quando o mapa estiver pronto.
##
## Montagem: Area2D + CollisionShape2D (retângulo cobrindo o piso inteiro).

@export var floor_index: int = 1
@export var wind_left: bool = false     # vento na borda ESQUERDA da zona
@export var wind_right: bool = false    # vento na borda DIREITA da zona


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2          # detecta corpos da camada "player"
	body_entered.connect(_on_body_entered)


## Retângulo da zona em coordenadas do mundo.
func get_world_rect() -> Rect2:
	var shape := ($CollisionShape2D as CollisionShape2D).shape as RectangleShape2D
	return Rect2(global_position - shape.size / 2.0, shape.size)


func _on_body_entered(body: Node2D) -> void:
	if body is PlayerPlatformer:
		var lock := get_tree().get_first_node_in_group(&"screen_lock") as ScreenLock
		if lock != null:
			lock.enter_zone(self)
