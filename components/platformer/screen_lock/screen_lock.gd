class_name ScreenLock
extends Camera2D
## Câmera presa à zona do piso + vento nos limites que NÃO têm parede.
##
## A câmera segue o herói livremente (pode voltar), mas nunca sai da região do piso.
## Nas bordas da zona marcadas com vento (FloorZone.wind_left / wind_right), um vento
## empurra o herói de volta; bem na borda ele não passa mais.

@export var target: Node2D
## Distância da borda (px) em que o vento começa a soprar.
@export var wind_margin: float = 180.0
## Força máxima do vento (px/s²). Precisa ser maior que a aceleração do herói.
@export var wind_accel: float = 9000.0

const HARD_MARGIN: float = 24.0     # o herói nunca passa daqui

var zone_rect: Rect2 = Rect2()
var wind_left: bool = false
var wind_right: bool = false

var _has_zone: bool = false
var _shake_amount: float = 0.0
var _shake_left: float = 0.0
var _shake_total: float = 0.1


func _ready() -> void:
	add_to_group(&"screen_lock")
	snap_to_target()


## Coloca a câmera em cima do herói na hora (início da fase).
func snap_to_target() -> void:
	if target == null:
		return
	global_position = target.global_position
	reset_smoothing()


## Chamado pela FloorZone quando o herói entra num piso.
func enter_zone(zone: FloorZone) -> void:
	zone_rect = zone.get_world_rect()
	wind_left = zone.wind_left
	wind_right = zone.wind_right
	_has_zone = true
	
	if target != null:
		var half := get_viewport_rect().size / zoom / 2.0
		var center := target.global_position
		center.x = _clamp_center(center.x, zone_rect.position.x + half.x, zone_rect.end.x - half.x)
		center.y = _clamp_center(center.y, zone_rect.position.y + half.y, zone_rect.end.y - half.y)
		global_position = center
		reset_smoothing()
		



## Treme a tela por "duration" segundos (gêiseres, golpes).
func shake(amount: float, duration: float) -> void:
	_shake_amount = maxf(_shake_amount, amount)
	_shake_left = maxf(_shake_left, duration)
	_shake_total = maxf(duration, 0.05)


func _physics_process(delta: float) -> void:
	_update_shake(delta)
	if target == null:
		return
	var half := get_viewport_rect().size / zoom / 2.0
	var center := target.global_position
	if _has_zone:
		center.x = _clamp_center(center.x, zone_rect.position.x + half.x, zone_rect.end.x - half.x)
		center.y = _clamp_center(center.y, zone_rect.position.y + half.y, zone_rect.end.y - half.y)
	global_position = center
	if _has_zone:
		_apply_wind()


func _apply_wind() -> void:
	var x := target.global_position.x
	var push := 0.0
	if wind_left:
		var inside := x - zone_rect.position.x          # distância até a borda esquerda
		if inside < wind_margin:
			push += clampf(1.0 - inside / wind_margin, 0.0, 1.5) * wind_accel    # sopra para a direita
		if inside < HARD_MARGIN:
			target.global_position.x = zone_rect.position.x + HARD_MARGIN
	if wind_right:
		var inside_r := zone_rect.end.x - x             # distância até a borda direita
		if inside_r < wind_margin:
			push -= clampf(1.0 - inside_r / wind_margin, 0.0, 1.5) * wind_accel  # sopra para a esquerda
		if inside_r < HARD_MARGIN:
			target.global_position.x = zone_rect.end.x - HARD_MARGIN
	target.set(&"wind_push", push)


func _clamp_center(value: float, low: float, high: float) -> float:
	if low > high:
		return (low + high) / 2.0       # região menor que a tela: centraliza
	return clampf(value, low, high)


func _update_shake(delta: float) -> void:
	if _shake_left > 0.0:
		_shake_left -= delta
		var strength := _shake_amount * clampf(_shake_left / _shake_total, 0.0, 1.0)
		offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength
	elif offset != Vector2.ZERO:
		offset = Vector2.ZERO
		_shake_amount = 0.0
