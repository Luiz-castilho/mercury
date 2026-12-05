class_name LavaBeast
extends CharacterBody2D
## Monstro vulcânico de Vênus. Patrulha, persegue ao ver o astronauta, avisa (windup) e sopra fogo.
## Toma dano do laser e da lança (Hurtbox na camada enemy) e morre com a animação de desabar.
##
## Estados: PATROL -> CHASE -> WINDUP -> FIRE -> COOLDOWN -> (CHASE/PATROL).  HURT é um empurrãozinho curto.

enum State { PATROL, CHASE, WINDUP, FIRE, COOLDOWN, HURT, DEAD, STUN }

@export var patrol_speed: float = 110.0
@export var chase_speed: float = 320.0
@export var gravity: float = 3000.0
@export var sight_range: float = 640.0
@export var fire_range: float = 380.0
@export var windup_time: float = 0.55           ## aviso antes do fogo (dá tempo de reagir)
@export var fire_time: float = 0.9
@export var cooldown_time: float = 1.5
@export var contact_damage: int = 1
@export var fire_damage: int = 1
@export var points: int = 200
@export var patrol_radius: float = 280.0       ## não se afasta mais que isso do ponto de origem (px)

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var _visual: Node2D = $Visual
@onready var _sprite: AnimatedSprite2D = $Visual/Sprite
@onready var _fire_zone: Area2D = $FireZone
@onready var _contact_zone: Area2D = $ContactZone
@onready var _ledge_ray: RayCast2D = $LedgeRay

var _state: State = State.PATROL
var _dir: float = -1.0
var _timer: float = 0.0
var _cooldown: float = 0.0
var _hero: PlayerPlatformer
var _home_x: float = 0.0


func _ready() -> void:
	_home_x = global_position.x
	add_to_group(&"stunnable")
	health.died.connect(_on_died)
	hurtbox.hit.connect(_on_hit)
	_fire_zone.monitoring = false
	_sprite.animation_finished.connect(_on_anim_finished)
	_apply_facing()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta
	if _state == State.DEAD:
		velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
		move_and_slide()
		return
	_find_hero()
	_timer -= delta
	_cooldown -= delta
	match _state:
		State.PATROL: _do_patrol()
		State.CHASE: _do_chase()
		State.WINDUP: _do_windup()
		State.FIRE: _do_fire()
		State.COOLDOWN: _do_cooldown()
		State.HURT: _do_hurt(delta)
		State.STUN: _do_stun()
	move_and_slide()
	_check_contact()
	_play(_anim_for_state())


# ----------------------------------------------------------------- estados
func _do_patrol() -> void:
	velocity.x = _dir * patrol_speed
	if is_on_wall() or not _floor_ahead():
		_turn()
	elif (global_position.x - _home_x) * _dir > patrol_radius:
		_turn()                                 # chegou ao limite da ronda: volta
	if _hero_visible():
		_state = State.CHASE


func _do_chase() -> void:
	if not _hero_visible(1.4):
		_state = State.PATROL
		return
	_face(signf(_hero.global_position.x - global_position.x))
	var dx := absf(_hero.global_position.x - global_position.x)
	if dx < fire_range and _cooldown <= 0.0:
		_begin(State.WINDUP, windup_time)
		velocity.x = 0.0
		return
	var leash := (global_position.x - _home_x) * _dir > patrol_radius + 220.0
	if dx < 90.0 or is_on_wall() or not _floor_ahead() or leash:
		velocity.x = 0.0                       # não cai da plataforma atrás do herói
	else:
		velocity.x = _dir * chase_speed


func _do_windup() -> void:
	velocity.x = 0.0
	if _hero != null:
		_face(signf(_hero.global_position.x - global_position.x))
	if _timer <= 0.0:
		_begin(State.FIRE, fire_time)
		_fire_zone.position.x = _dir * 230.0
		_fire_zone.monitoring = true


func _do_fire() -> void:
	velocity.x = 0.0
	for body in _fire_zone.get_overlapping_bodies():
		var hero := body as PlayerPlatformer
		if hero != null:
			hero.take_hit(fire_damage, global_position.x)
	if _timer <= 0.0:
		_fire_zone.monitoring = false
		_cooldown = cooldown_time
		_begin(State.COOLDOWN, cooldown_time)


func _do_cooldown() -> void:
	velocity.x = move_toward(velocity.x, 0.0, 1500.0 * get_physics_process_delta_time())
	if _timer <= 0.0:
		_state = State.CHASE if _hero_visible() else State.PATROL


func _do_hurt(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 1800.0 * delta)
	if _timer <= 0.0:
		_state = State.CHASE


# ----------------------------------------------------------------- atordoamento (pulso eletromagnético)
func stun(seconds: float) -> void:
	if _state == State.DEAD:
		return
	_fire_zone.monitoring = false
	velocity.x = 0.0
	_begin(State.STUN, seconds)
	_sprite.modulate = Color(0.6, 0.85, 1.7)


func _do_stun() -> void:
	velocity.x = 0.0
	if _timer <= 0.0:
		_sprite.modulate = Color.WHITE
		_cooldown = 0.8
		_state = State.CHASE


# ----------------------------------------------------------------- reações
func _on_hit(_damage: int) -> void:
	if _state == State.DEAD:
		return
	_sprite.modulate = Color(2.2, 2.2, 2.2)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.15)
	if _state == State.FIRE or _state == State.WINDUP or _state == State.STUN:
		return                                  # "armadura" enquanto ataca (ou atordoado): só pisca
	if _hero != null:
		_face(signf(_hero.global_position.x - global_position.x))
	velocity.x = -_dir * 180.0
	_begin(State.HURT, 0.22)


func _on_died() -> void:
	_state = State.DEAD
	hurtbox.enabled = false
	_fire_zone.set_deferred(&"monitoring", false)
	_contact_zone.set_deferred(&"monitoring", false)
	_play(&"die")
	EventBus.enemy_killed.emit(global_position, points)


func _on_anim_finished() -> void:
	if _state != State.DEAD:
		return
	var tween := create_tween()
	tween.tween_interval(0.8)
	tween.tween_property(_sprite, "modulate:a", 0.0, 0.6)
	tween.tween_callback(queue_free)


func _check_contact() -> void:
	if _state == State.DEAD:
		return
	for body in _contact_zone.get_overlapping_bodies():
		var hero := body as PlayerPlatformer
		if hero != null:
			hero.take_hit(contact_damage, global_position.x)


# ----------------------------------------------------------------- utilidades
func _begin(new_state: State, duration: float) -> void:
	_state = new_state
	_timer = duration


func _find_hero() -> void:
	if _hero == null or not is_instance_valid(_hero):
		_hero = get_tree().get_first_node_in_group(&"player") as PlayerPlatformer


func _hero_visible(factor: float = 1.0) -> bool:
	if _hero == null:
		return false
	var d := _hero.global_position - global_position
	return absf(d.x) < sight_range * factor and absf(d.y) < 220.0


func _floor_ahead() -> bool:
	_ledge_ray.force_raycast_update()
	return _ledge_ray.is_colliding()


func _turn() -> void:
	_face(-_dir)


func _face(direction: float) -> void:
	if direction == 0.0 or direction == _dir:
		return
	_dir = direction
	_apply_facing()


func _apply_facing() -> void:
	_visual.scale.x = _dir                      # os desenhos olham para a DIREITA
	_ledge_ray.position.x = _dir * 80.0


func _anim_for_state() -> StringName:
	match _state:
		State.PATROL: return &"walk"
		State.CHASE: return &"run" if absf(velocity.x) > 20.0 else &"idle"
		State.WINDUP: return &"windup"
		State.FIRE: return &"fire"
		State.COOLDOWN: return &"idle"
		State.HURT: return &"hurt"
		State.STUN: return &"idle"
	return &"die"


func _play(anim: StringName) -> void:
	if _sprite.animation != anim:
		_sprite.play(anim)
