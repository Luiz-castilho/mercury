class_name ScreenOverlays
extends CanvasLayer
## Camadas de cor sobre o jogo: tempestade (avermelhado), frio (azulado) e o branco do fim.
## Fica ABAIXO do HUD (layer 4). A artista pode trocar os ColorRect por imagens com transparência.

@export var storm_max_alpha: float = 0.45
@export var cold_max_alpha: float = 0.55

@onready var _storm: ColorRect = %StormTint
@onready var _cold: ColorRect = %ColdTint
@onready var _white: ColorRect = %WhiteFade
@onready var _sand: CPUParticles2D = %SandStreaks

var _storm_tween: Tween


func _ready() -> void:
	add_to_group(&"screen_overlays")
	_storm.color.a = 0.0
	_cold.color.a = 0.0
	_white.color.a = 0.0
	_sand.emitting = false


## Liga/desliga a tempestade (céu escuro avermelhado + rajadas de areia).
func set_storm(on: bool, fade_time: float = 3.0) -> void:
	if _storm_tween != null:
		_storm_tween.kill()
	_storm_tween = create_tween()
	_storm_tween.tween_property(_storm, "color:a", storm_max_alpha if on else 0.0, fade_time)
	_sand.emitting = on


## strength 0..1: quão azulada fica a tela (frio / aviso de agachar).
func set_cold(strength: float) -> void:
	_cold.color.a = clampf(strength, 0.0, 1.0) * cold_max_alpha


## Clareia a tela até o branco total (final da fase).
func fade_to_white(duration: float) -> void:
	create_tween().tween_property(_white, "color:a", 1.0, duration)
