class_name MudMonster
extends CharacterBody2D
## Monstro de lama / poeira eletrostática.
## Fica ESCONDIDO no chão. Quando o herói chega perto: SURGE do solo, RASTEJA até ele,
## faz um DASH e AGARRA. Preso, o herói perde 1 de vida por segundo.
## ESCAPE: apertar PULAR 8 vezes em 1 segundo (valores no herói: escape_presses / escape_window).
## A origem do nó fica nos PÉS do monstro.

enum State { HIDDEN, EMERGE, CRAWL, WINDUP, DASH, RECOVER, HOLD, STUNNED }

@export var required_kill: bool = false         # o piso 3 exige matar todos antes de sair
@export var trigger_range: float = 800.0
@export var crawl_speed: float = 140.0
@export var dash_range: float = 420.0
@export var dash_speed: float = 760.0
@export var emerge_time: float = 0.7
@export var windup_time: float = 0.4
@export var dash_time: float = 0.5
@export var recover_time: float = 1.0
@export var stun_time: float = 1.0
@export var hold_damage: int = 1
@export var hold_tick: float = 1.0
@export var gravity: float = 1800.0

@onready var _health: HealthComponent = $HealthComponent
@onready var _hurtbox: Hurtbox = $Hurtbox
@onready var _grab: Area2D = $GrabArea
@onready var _visual = $Visual     # sem tipo: pode ser MonsterSprite ou o ShapeVisual antigo

var _state: State = State.HIDDEN
var _t: float = 0.0
var _dir: float = 1.0
var _hold_t: float = 0.0
var _hero: PlayerPlatformer


func _ready() -> void:
	add_to_group(&"enemies")
	if required_kill:
		add_to_group(&"must_kill")
	_grab.collision_layer = 0
	_grab.collision_mask = 2
	_health.died.connect(_on_died)
	_set_state(State.HIDDEN)


func _physics_process(delta: float) -> void:
	if _hero == null or not is_instance_valid(_hero):
		_hero = get_tree().get_first_node_in_group(&"hero") as PlayerPlatformer
		if _hero == null:
			return
	if not is_on_floor():
		velocity.y += gravity * delta
	var dx := _hero.global_position.x - global_position.x
	var near_y := absf(_hero.global_position.y - global_position.y) < 400.0
	_t += delta

	match _state:
		State.HIDDEN:
			velocity.x = 0.0
			if absf(dx) < trigger_range and near_y and _hero.is_alive():
				_set_state(State.EMERGE)
		State.EMERGE:
			velocity.x = 0.0
			if not _visual.has_method("play_anim"):         # com sprite a animacao "emerge" faz o papel do achatamento
				_visual.scale.y = clampf(_t / emerge_time, 0.0, 1.0)
			if _t >= emerge_time:
				_set_state(State.CRAWL)
		State.CRAWL:
			_face(dx)
			velocity.x = signf(dx) * crawl_speed
			if absf(dx) < dash_range and near_y and _hero.is_alive():
				_set_state(State.WINDUP)
		State.WINDUP:
			velocity.x = 0.0
			_dir = signf(dx) if dx != 0.0 else _dir
			_face(_dir)
			if _t >= windup_time:
				_set_state(State.DASH)
		State.DASH:
			velocity.x = _dir * dash_speed
			for body in _grab.get_overlapping_bodies():
				if body is PlayerPlatformer and (body as PlayerPlatformer).grab(self):
					_set_state(State.HOLD)
					break
			if _state == State.DASH and _t >= dash_time:
				_set_state(State.RECOVER)
		State.RECOVER:
			velocity.x = 0.0
			if _t >= recover_time:
				_set_state(State.CRAWL)
		State.HOLD:
			velocity.x = 0.0
			if _hero.held_by != self or not _hero.is_alive():
				_set_state(State.RECOVER)
			else:
				_hold_t += delta
				if _hold_t >= hold_tick:
					_hold_t -= hold_tick
					_hero.take_damage(hold_damage, true)
		State.STUNNED:
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if _t >= stun_time:
				_set_state(State.CRAWL)
	move_and_slide()


## Chamado pelo herói quando ele escapa do agarrão.
func on_escaped() -> void:
	velocity.x = -_dir * 350.0
	_set_state(State.STUNNED)


func _set_state(new_state: State) -> void:
	_state = new_state
	_t = 0.0
	match new_state:
		State.HIDDEN:
			_visual.visible = false
			_hurtbox.enabled = false
		State.EMERGE:
			_visual.visible = true
			_visual.scale.y = 1.0 if _visual.has_method("play_anim") else 0.0
		State.CRAWL:
			_hurtbox.enabled = true
			_visual.modulate = Color.WHITE
		State.WINDUP:
			_visual.modulate = Color(1.0, 0.55, 0.45)       # aviso: vai dar o dash
		State.DASH:
			_visual.modulate = Color.WHITE
		State.HOLD:
			_hold_t = 0.0
	_play_for_state(new_state)


## ARTE: escolhe a animacao do sprite conforme o estado (sem sprite, nao faz nada).
func _play_for_state(state: State) -> void:
	if not _visual.has_method("play_anim"):
		return
	match state:
		State.EMERGE:
			_visual.play_anim(&"emerge", (6.0 / 8.5) / maxf(emerge_time, 0.1))
		State.CRAWL, State.RECOVER:
			_visual.play_anim(&"crawl")
		State.WINDUP:
			_visual.play_anim(&"windup")
		State.DASH:
			_visual.play_anim(&"dash")
		State.HOLD:
			_visual.play_anim(&"hold")
		State.STUNNED:
			_visual.play_anim(&"stunned")


func _face(direction_x: float) -> void:
	if direction_x != 0.0:
		_visual.scale.x = signf(direction_x)


func _on_died() -> void:
	if _hero != null and is_instance_valid(_hero) and _hero.held_by == self:
		_hero.release_grab()
	MonsterSprite.spawn_death(_visual, get_parent())        # ARTE: animacao de morte numa copia solta
	EventBus.enemy_killed.emit(global_position + Vector2(0.0, -30.0), 0)
	queue_free()
