class_name DamageGeyser
extends Node2D
## Gêiser de dano (em rachaduras do chão). Ciclo de 10 s: quieto -> o chão TREME
## (aviso) -> jato de água branca. O jato dá 1 de dano (1/10) e LANÇA o herói para cima;
## o pouso depois da queda dá mais 1 de dano (queda).
## A origem do nó fica NA SUPERFÍCIE do chão.

@export var period: float = 10.0
@export var phase: float = 0.0           # adianta o ciclo (s)
@export var rumble_time: float = 1.5
@export var jet_time: float = 3.0
@export var damage: int = 1
@export var launch_speed: float = 700.0
@export var shake_strength: float = 7.0

@onready var _jet: Node2D = $Jet
@onready var _area: Area2D = $JetArea
@onready var _crack: Node2D = $Crack

var _t: float = 0.0
var _hit_this_jet: bool = false


func _ready() -> void:
	_area.collision_layer = 0
	_area.collision_mask = 2
	_t = fposmod(phase, period)
	_set_jet(false)


func _physics_process(delta: float) -> void:
	_t = fposmod(_t + delta, period)
	var jet_start := period - jet_time
	var rumble_start := jet_start - rumble_time
	if _t >= jet_start:
		_set_jet(true)
		_damage_hero()
	else:
		_set_jet(false)
		_crack.visible = true
		if _t >= rumble_start:
			_crack.visible = int(_t * 12.0) % 2 == 0          # rachadura piscando
			_shake_camera()


func _set_jet(on: bool) -> void:
	_jet.visible = on
	_area.monitoring = on
	if not on:
		_hit_this_jet = false


func _damage_hero() -> void:
	if _hit_this_jet:
		return
	for body in _area.get_overlapping_bodies():
		var hero := body as PlayerPlatformer
		if hero != null:
			_hit_this_jet = true
			hero.take_damage(damage)
			hero.launch(launch_speed)


func _shake_camera() -> void:
	var lock := get_tree().get_first_node_in_group(&"screen_lock") as ScreenLock
	if lock != null and global_position.distance_to(lock.global_position) < 1800.0:
		lock.shake(shake_strength, 0.15)
