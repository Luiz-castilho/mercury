class_name CaveExit
extends Area2D
## Saída da caverna (fim da fase). Só abre quando NENHUM nó do grupo "must_kill" estiver vivo
## (os monstros do piso 3 marcados com "required_kill"). Ao abrir, emite `activated`.

signal activated

var _used: bool = false
var _warn_cooldown: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2


func _physics_process(delta: float) -> void:
	_warn_cooldown -= delta
	if _used:
		return
	for body in get_overlapping_bodies():
		if body is PlayerPlatformer:
			_try_activate()


func _try_activate() -> void:
	if get_tree().get_nodes_in_group(&"must_kill").size() > 0:
		if _warn_cooldown <= 0.0:
			EventBus.toast_requested.emit("Derrote todos os inimigos antes de sair!")
			_warn_cooldown = 2.5
		return
	_used = true
	activated.emit()
