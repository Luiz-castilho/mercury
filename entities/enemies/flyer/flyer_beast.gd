class_name FlyerBeast
extends CharacterBody2D
## Monstro voador de Vênus (asas de lava). Paira perto do ponto de origem e, quando vê o astronauta, ataca:
##  1) INVESTIDA AÉREA: avisa (asas para trás), mergulha rápido na direção dele e depois sobe de volta.
##  2) RAJADA DE VENTO: bate as asas e EMPURRA o astronauta para longe (pode empurrá-lo para os espinhos!).
## Morre com 3 de vida (laser tira 1, lança tira 2) e cai no chão.

enum State { HOVER, WINDUP, DIVE, RECOVER, GUST_WARN, GUST, COOLDOWN, HURT, DEAD, STUN }

@export var hover_speed: float = 200.0
@export var dive_speed: float = 860.0
@export var windup_time: float = 0.55
@export var gust_warn_time: float = 0.45
@export var gust_time: float = 1.1
@export var gust_push: float = 430.0            ## velocidade extra (px/s) que empurra o herói
@export var gust_range: float = 520.0
@export var sight_range: float = 700.0
@export var attack_cooldown: float = 2.0
@export var contact_damage: int = 1
@export var points: int = 150

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var _visual: Node2D = $Visual
@onready var _sprite: AnimatedSprite2D = $Visual/Sprite
@onready var _contact: Area2D = $ContactZone

var _state: State = State.HOVER
var _home: Vector2
var _timer: float = 0.0
var _cooldown: float = 1.0
var _dir: float = 1.0
var _time: float = 0.0
var _dive_target: Vector2
var _hero: PlayerPlatformer


func _ready() -> void:
	_home = global_position
	health.died.connect(_on_died)
	hurtbox.hit.connect(_on_hit)
	_time = randf() * TAU
	add_to_group(&"stunnable")


func _physics_process(delta: float) -> void:
	_time += delta
	_timer -= delta
	_cooldown -= delta
	if _hero == null or not is_instance_valid(_hero):
		_hero = get_tree().get_first_node_in_group(&"player") as PlayerPlatformer
	if _state == State.DEAD:
		velocity.y = minf(velocity.y + 2200.0 * delta, 1400.0)
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		move_and_slide()
		return
	match _state:
		State.HOVER: _do_hover(delta)
		State.WINDUP: _do_windup()
		State.DIVE: _do_dive()
		State.RECOVER: _do_recover(delta)
		State.GUST_WARN: _do_gust_warn()
		State.GUST: _do_gust()
		State.COOLDOWN: _do_cooldown(delta)
		State.HURT: _do_hurt(delta)
		State.STUN: _do_stun(delta)
	move_and_slide()
	_check_contact()
	_update_visual()
	queue_redraw()


# ----------------------------------------------------------------- estados
func _do_hover(delta: float) -> void:
	var target := _home + Vector2(sin(_time * 1.3) * 170.0, sin(_time * 2.2) * 45.0)
	_steer_to(target, hover_speed, delta)
	if _hero_visible():
		_face_hero()
		if _cooldown <= 0.0:
			if randf() < 0.6:
				_begin(State.WINDUP, windup_time)
			else:
				_begin(State.GUST_WARN, gust_warn_time)
	elif absf(velocity.x) > 20.0:
		_dir = signf(velocity.x)


func _do_windup() -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 1800.0 * get_physics_process_delta_time())
	_face_hero()
	if _timer <= 0.0 and _hero != null:
		_dive_target = _hero.global_position + Vector2(0.0, -30.0)
		velocity = (_dive_target - global_position).normalized() * dive_speed
		_begin(State.DIVE, 0.9)


func _do_dive() -> void:
	# mergulha até o ponto marcado (ou bate em algo / acaba o tempo) e depois sobe
	if global_position.distance_to(_dive_target) < 40.0 or _timer <= 0.0 or get_slide_collision_count() > 0:
		_begin(State.RECOVER, 1.4)


func _do_recover(delta: float) -> void:
	_steer_to(_home, 320.0, delta)
	if global_position.distance_to(_home) < 60.0 or _timer <= 0.0:
		_cooldown = attack_cooldown
		_begin(State.COOLDOWN, 0.5)


func _do_gust_warn() -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 1500.0 * get_physics_process_delta_time())
	_face_hero()
	if _timer <= 0.0:
		_begin(State.GUST, gust_time)


func _do_gust() -> void:
	velocity = Vector2(0.0, sin(_time * 14.0) * 20.0)
	if _hero != null:
		var d := _hero.global_position - global_position
		if absf(d.x) < gust_range and absf(d.y) < 300.0:
			_hero.push_x = signf(d.x) * gust_push
	if _timer <= 0.0:
		_cooldown = attack_cooldown
		_begin(State.COOLDOWN, 0.4)


func _do_cooldown(delta: float) -> void:
	_steer_to(_home, hover_speed, delta)
	if _timer <= 0.0:
		_state = State.HOVER


func _do_hurt(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 1400.0 * delta)
	if _timer <= 0.0:
		_cooldown = 0.6
		_state = State.HOVER


# ----------------------------------------------------------------- atordoamento (pulso eletromagnético)
func stun(seconds: float) -> void:
	if _state == State.DEAD:
		return
	_begin(State.STUN, seconds)
	_sprite.modulate = Color(0.6, 0.85, 1.7)


func _do_stun(delta: float) -> void:
	velocity = velocity.move_toward(Vector2(0.0, 60.0), 1800.0 * delta)      # fica meio "pendurado", caindo devagar
	if _timer <= 0.0:
		_sprite.modulate = Color.WHITE
		_cooldown = 0.8
		_state = State.HOVER


# ----------------------------------------------------------------- reações
func _on_hit(_damage: int) -> void:
	if _state == State.DEAD:
		return
	_sprite.modulate = Color(2.2, 2.2, 2.2)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.15)
	if _hero != null:
		velocity = Vector2(signf(global_position.x - _hero.global_position.x) * 260.0, -120.0)
	_begin(State.HURT, 0.3)


func _on_died() -> void:
	_state = State.DEAD
	hurtbox.enabled = false
	_contact.set_deferred(&"monitoring", false)
	velocity = Vector2(velocity.x * 0.3, -150.0)
	_sprite.play(&"die")
	EventBus.enemy_killed.emit(global_position, points)
	_sprite.animation_finished.connect(_on_die_anim_done, CONNECT_ONE_SHOT)


func _on_die_anim_done() -> void:
	var tween := create_tween()
	tween.tween_interval(1.0)
	tween.tween_property(_sprite, "modulate:a", 0.0, 0.6)
	tween.tween_callback(queue_free)


func _check_contact() -> void:
	if _state == State.HURT or _state == State.STUN:
		return
	for body in _contact.get_overlapping_bodies():
		var hero := body as PlayerPlatformer
		if hero != null:
			hero.take_hit(contact_damage, global_position.x)


# ----------------------------------------------------------------- utilidades
func _begin(new_state: State, duration: float) -> void:
	_state = new_state
	_timer = duration


func _steer_to(target: Vector2, speed: float, delta: float) -> void:
	var to := target - global_position
	var desired := to.limit_length(speed) * minf(1.0, to.length() / 80.0 + 0.3)
	velocity = velocity.lerp(desired, clampf(5.0 * delta, 0.0, 1.0))


func _hero_visible() -> bool:
	if _hero == null:
		return false
	return global_position.distance_to(_hero.global_position) < sight_range


func _face_hero() -> void:
	if _hero != null:
		var s := signf(_hero.global_position.x - global_position.x)
		if s != 0.0:
			_dir = s


func _update_visual() -> void:
	_visual.scale.x = _dir                      # os desenhos olham para a DIREITA
	var anim: StringName = &"fly"
	match _state:
		State.WINDUP: anim = &"windup"
		State.DIVE: anim = &"dive"
		State.GUST_WARN, State.GUST: anim = &"gust"
		State.HURT: anim = &"hurt"
	if _sprite.animation != anim:
		_sprite.play(anim)
	# aviso visual da investida: pisca em vermelho
	if _state == State.WINDUP:
		_sprite.modulate = Color(1.5, 0.75, 0.6) if int(_time * 14.0) % 2 == 0 else Color.WHITE
	elif _state != State.HURT and _state != State.STUN and _sprite.modulate != Color.WHITE and _state != State.DEAD:
		_sprite.modulate = Color.WHITE


func _draw() -> void:
	if _state != State.GUST:
		return
	for i in 7:                                  # riscos de vento saindo das asas
		var y := -50.0 + float(i) * 18.0
		var x0 := _dir * (60.0 + fposmod(_time * 520.0 + i * 70.0, 360.0))
		draw_line(Vector2(x0, y), Vector2(x0 + _dir * 70.0, y), Color(1.0, 0.9, 0.7, 0.55), 3.0)
