class_name SpiderGeyser
extends Node2D
## Gêiser que CUSPE aranhas de água e gelo quando o herói chega perto (uma vez só).

@export var spider_scene: PackedScene
@export var count: int = 3
@export var spawn_interval: float = 0.9

@onready var _trigger: Area2D = $Trigger
@onready var _jet: Node2D = $Jet

var _done: bool = false


func _ready() -> void:
	_trigger.collision_layer = 0
	_trigger.collision_mask = 2
	_trigger.body_entered.connect(_on_body_entered)
	_jet.visible = false


func _on_body_entered(body: Node2D) -> void:
	if body is PlayerPlatformer and not _done:
		_done = true
		_spawn_all()


func _spawn_all() -> void:
	for i in count:
		_jet.visible = true
		var spider := spider_scene.instantiate() as Spider
		get_tree().current_scene.add_child(spider)
		spider.global_position = global_position + Vector2(0.0, -40.0)
		spider.velocity = Vector2(randf_range(-350.0, 350.0), -650.0)     # cuspida para cima
		await get_tree().create_timer(spawn_interval).timeout
	_jet.visible = false
