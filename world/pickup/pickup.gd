class_name Pickup
extends Area2D
## Item que o herói pega encostando: "hook" (gancho) ou "sword" (espada de gelo).

@export_enum("hook", "sword") var kind: String = "hook"
@export var message: String = "Item obtido!"


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	var hero := body as PlayerPlatformer
	if hero == null:
		return
	match kind:
		"hook":
			hero.has_hook = true
		"sword":
			hero.has_sword = true
	EventBus.toast_requested.emit(message)
	queue_free()
