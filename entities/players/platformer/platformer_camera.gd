class_name PlatformerCamera
extends Camera2D
## Câmera da fase de plataforma: suavizada, olha um pouco à frente do herói,
## "olha para cima/baixo" se você segurar ↑/↓ parado (como em Hollow Knight) e treme (shake) em impactos.
## Os limites (limit_*) são ajustados pela fase.

@export var look_ahead: float = 140.0
@export var look_speed: float = 3.5
@export var look_vertical: float = 280.0
@export var look_delay: float = 0.5

var _hero: PlayerPlatformer
var _base_offset: Vector2 = Vector2.ZERO
var _hold: float = 0.0
var _shake_left: float = 0.0
var _shake_power: float = 0.0
var _shake_total: float = 0.25


func _ready() -> void:
	_hero = get_parent() as PlayerPlatformer
	position_smoothing_enabled = true
	position_smoothing_speed = 7.0
	limit_smoothed = true
	make_current()


func _physics_process(delta: float) -> void:
	var target := Vector2.ZERO
	if _hero != null:
		target.x = _hero.facing * look_ahead * clampf(absf(_hero.velocity.x) / 300.0, 0.35, 1.0)
		var v := Input.get_axis(&"move_up", &"move_down")
		if _hero.is_on_floor() and absf(_hero.velocity.x) < 5.0 and v != 0.0:
			_hold += delta
			if _hold > look_delay:
				target.y = v * look_vertical
		else:
			_hold = 0.0
	_base_offset = _base_offset.lerp(target, clampf(look_speed * delta, 0.0, 1.0))
	offset = _base_offset
	if _shake_left > 0.0:
		_shake_left -= delta
		offset += Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake_power * clampf(_shake_left / _shake_total, 0.0, 1.0)


func shake(power: float = 8.0, duration: float = 0.2) -> void:
	_shake_power = power * Settings.shake_scale
	_shake_left = maxf(duration, 0.01)
	_shake_total = _shake_left
