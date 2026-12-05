extends Area2D
## Saída da fase de Mercúrio, atrás da porta de saída da arena do chefe.
## Quando o herói passa por aqui, avisa a MercuryLevel, que conclui a fase pelo contrato da
## LevelBase (EventBus.level_completed). Se a arena for aberta sozinha (F6), emite o aviso direto.

var _done := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2            # detecta o herói (camada 2, player)
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if _done or not body.is_in_group("player"):
		return
	_done = true
	var level := _find_level()
	if level != null:
		level.finish_level()
	else:
		EventBus.level_completed.emit(0)


func _find_level() -> MercuryLevel:
	var node := get_parent()
	while node != null:
		if node is MercuryLevel:
			return node
		node = node.get_parent()
	return null
