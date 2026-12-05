class_name CloudMonster
extends Node2D
## Monstro de CO2: nuvem cinza escura que VOA até o herói, expandindo, e o sufoca.
## 8 segundos acumulados dentro dela = morte (ver SurvivalManager).
## Mate com laser ou lança/espada (4 de vida). Atravessa paredes (é gás).

@export var required_kill: bool = false
@export var chase_range: float = 1400.0
@export var chase_speed: float = 120.0
@export var min_scale: float = 1.0
@export var max_scale: float = 2.4
@export var expand_time: float = 6.0

@onready var _health: HealthComponent = $HealthComponent
@onready var _body_area: Area2D = $BodyArea

var _hero: PlayerPlatformer
var _expand_t: float = 0.0


func _ready() -> void:
	add_to_group(&"enemies")
	if required_kill:
		add_to_group(&"must_kill")
	_body_area.collision_layer = 0
	_body_area.collision_mask = 2
	_health.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	if _hero == null or not is_instance_valid(_hero):
		_hero = get_tree().get_first_node_in_group(&"hero") as PlayerPlatformer
		if _hero == null:
			return
	var to_hero := _hero.global_position - global_position
	if _hero.is_alive() and to_hero.length() < chase_range:
		global_position += to_hero.normalized() * chase_speed * delta
		_expand_t = minf(_expand_t + delta, expand_time)         # vai inchando
	else:
		_expand_t = maxf(0.0, _expand_t - delta)
	scale = Vector2.ONE * lerpf(min_scale, max_scale, _expand_t / expand_time)

	var engulfing := false
	for body in _body_area.get_overlapping_bodies():
		if body is PlayerPlatformer and (body as PlayerPlatformer).survival != null:
			(body as PlayerPlatformer).survival.suffocate(delta)
			engulfing = true
	_update_anim(to_hero, engulfing)


## ARTE: paira (longe), voa (perseguindo, vira para o lado do herói) ou engolfa (herói dentro).
func _update_anim(to_hero: Vector2, engulfing: bool) -> void:
	var v = get_node_or_null("Visual")
	if v == null or not v.has_method("play_anim"):
		return
	if engulfing:
		v.play_anim(&"engulf")
	elif _hero.is_alive() and to_hero.length() < chase_range:
		v.play_anim(&"fly")
		if absf(to_hero.x) > 10.0:
			v.scale.x = signf(to_hero.x)
	else:
		v.play_anim(&"float")


func _on_died() -> void:
	MonsterSprite.spawn_death(get_node_or_null("Visual"), get_parent())    # ARTE
	EventBus.enemy_killed.emit(global_position, 0)
	queue_free()
