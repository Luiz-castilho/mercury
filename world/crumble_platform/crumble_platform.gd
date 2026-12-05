class_name CrumblePlatform
extends StaticBody2D
## Plataforma que "desintegra ao pisar": treme por warn_time e some.
## Com fall_instead = true cai inteira (usado no chão que desaba, "buraco 4").
## respawn_time > 0 faz ela voltar depois de N segundos.

@export var warn_time: float = 0.6
@export var fall_instead: bool = false
@export var respawn_time: float = 0.0

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _trigger: Area2D = $Trigger
@onready var _visual: Node2D = $Visual

var _warn_left: float = 0.0
var _active: bool = false


func _ready() -> void:
	_trigger.collision_layer = 0
	_trigger.collision_mask = 2
	_trigger.body_entered.connect(_on_trigger_body_entered)


func _process(delta: float) -> void:
	if _warn_left > 0.0:
		_warn_left -= delta
		_visual.position.x = sin(_warn_left * 70.0) * 5.0
		if _warn_left <= 0.0:
			_visual.position.x = 0.0
			_break()


func _on_trigger_body_entered(body: Node2D) -> void:
	if body is PlayerPlatformer and not _active:
		_active = true
		_warn_left = warn_time


func _break() -> void:
	_shape.set_deferred("disabled", true)          # o herói passa a cair
	var tween := create_tween()
	if fall_instead:
		tween.tween_property(_visual, "position:y", 1400.0, 1.2)
	tween.parallel().tween_property(_visual, "modulate:a", 0.0, 0.8)
	await tween.finished
	_visual.visible = false
	if respawn_time > 0.0:
		await get_tree().create_timer(respawn_time).timeout
		_visual.position = Vector2.ZERO
		_visual.modulate.a = 1.0
		_visual.visible = true
		_shape.set_deferred("disabled", false)
		_active = false
