class_name PlayerMars
extends CharacterBody2D
## Astronauta das fases de plataforma.
##
## CONTROLES
##   A/D ou setas ........ andar            
##   ESPAÇO / W / ↑ ...... pular (e chute de parede)
##   S / ↓ ............... agachar          
##   J ................... laser (R recarrega)
##   K ................... lança (golpe) ou CORTE da espada
##   L ................... estocada (só com a espada)
##   I / U ............... arremessar a lança para a frente / para cima
##   Q ................... gancho (precisa do item de gancho)
##
## ESCALADA (estilo Transformice): contra a parede, pule; ainda encostado, pule de novo
## (chute de parede); volte a andar contra a parede e repita.

signal died

enum Grapple { NONE, PULL, HANG }

## Física do planeta (gravidade, pulo, velocidade). Troque o .tres para outro planeta.
@export var physics: PlanetPhysics
@export var spear_throw_scene: PackedScene

@export_group("Movimento")
@export var ground_accel: float = 3200.0
@export var air_accel: float = 1400.0

@export_group("Parede")
@export var wall_slide_speed: float = 140.0
@export var wall_jump_height_ratio: float = 0.8
@export var wall_push_speed: float = 280.0
@export var wall_lock_time: float = 0.2

@export_group("Queda")
@export var fall_damage_speed: float = 650.0     # velocidade de pouso que machuca (px/s)
@export var fall_damage: int = 1                 # 1 = 1/10 da vida

@export_group("Agarrão (monstro lama)")
@export var escape_presses: int = 8              # apertões de pulo para escapar...
@export var escape_window: float = 1.0           # ...dentro deste tempo (s)

@export_group("Gancho")
@export var hook_range: float = 900.0
@export var hook_pull_speed: float = 1100.0
@export var hang_offset: float = 70.0            # quanto fica abaixo da pedra

@export_group("Outros")
@export var muzzle_reach: float = 54.0
@export var spear_throw_cooldown: float = 0.8
@export var invulnerability_time: float = 0.6

## Golpes corpo a corpo: tamanho da área, alcance, dano e duração.
const MELEE: Dictionary = {
	&"spear": {"size": Vector2(81, 22), "reach": 77.0, "damage": 2, "time": 0.15},
	&"slash": {"size": Vector2(190, 140), "reach": 120.0, "damage": 3, "time": 0.22},
	&"thrust": {"size": Vector2(280, 30), "reach": 170.0, "damage": 4, "time": 0.25},
}

@onready var laser: WeaponComponent = $LaserGun
@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var survival: SurvivalManager = $SurvivalManager
@onready var _muzzle: Marker2D = $Muzzle
@onready var _melee: Area2D = $SpearHitbox
@onready var _melee_shape: CollisionShape2D = $SpearHitbox/CollisionShape2D
@onready var _melee_visual: ShapeVisual = $SpearHitbox/Visual
@onready var _visual: Node2D = $Visual
@onready var _body_shape: CollisionShape2D = $CollisionShape2D
@onready var _hurt_shape: CollisionShape2D = $Hurtbox/CollisionShape2D
@onready var _rope: Line2D = $HookRope

# Itens e estados que outros sistemas leem/escrevem.
var has_hook: bool = false
var has_sword: bool = false
var god_mode: bool = false                  # só para testes (tecla de debug)
var wind_push: float = 0.0                  # aceleração do vento (escrita pelo ScreenLock)
var crouching: bool = false
var death_reason: String = ""
var held_by: Node = null                    # monstro que está agarrando o herói

var _alive: bool = true
var _facing: float = 1.0
var _base_scale: float = 1.0
var _body_height: float = 90.0
var _hurt_height: float = 94.0
var _was_on_floor: bool = true
var _safe_fall_zones: int = 0               # >0 = dentro de uma SafeFallZone (queda sem dano)
var _muzzle_base_y: float = 0.0
var _wall_lock_left: float = 0.0
var _invuln_left: float = 0.0
var _paralyzed_left: float = 0.0
var _melee_left: float = 0.0
var _melee_damage: int = 0
var _throw_cd: float = 0.0
var _hook_cd: float = 0.0
var _grapple: Grapple = Grapple.NONE
var _anchor: Node2D
var _pull_time: float = 0.0
var _mash_times: Array[int] = []


func _ready() -> void:
	add_to_group(&"hero")
	if physics == null:
		physics = PlanetPhysics.new()
	_base_scale = absf(_visual.scale.x)
	_muzzle_base_y = _muzzle.position.y
	_body_height = (_body_shape.shape as RectangleShape2D).size.y
	_hurt_height = (_hurt_shape.shape as RectangleShape2D).size.y
	_melee.area_entered.connect(_on_melee_area_entered)
	_melee_visual.visible = false
	_rope.visible = false
	hurtbox.hit.connect(_on_hurtbox_hit)
	health.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	if not _alive:
		return
	_tick_timers(delta)

	if _grapple != Grapple.NONE:
		_process_grapple(delta)
		_handle_attacks(delta)
		return

	var incapacitated := held_by != null or _paralyzed_left > 0.0
	if incapacitated:
		_process_incapacitated(delta)
	else:
		_handle_crouch()
		_apply_gravity(delta)
		_apply_horizontal(delta)
		_handle_jump()

	var vy_before := velocity.y
	move_and_slide()
	_check_landing(vy_before)

	if _paralyzed_left <= 0.0:
		_handle_attacks(delta)
	if not incapacitated and Input.is_action_just_pressed(&"hook"):
		_try_hook()


# ================================================================ API para outros sistemas
func is_alive() -> bool:
	return _alive


## Pendurado numa pedra pelo gancho: imune à rajada do golem.
func is_anchored() -> bool:
	return _grapple == Grapple.HANG


## Parado = no chão OU pendurado no gancho, sem andar, sem agachar. (Conta para o frio.)
## Obs.: no chão o traje rompe aos 15 s, antes dos 30 s do frio; por isso o frio só é
## alcançável pendurado no gancho (ex.: se esconder do golem e esquecer de descer).
func is_standing_still() -> bool:
	return (is_on_floor() or _grapple == Grapple.HANG) and not crouching \
		and held_by == null and _paralyzed_left <= 0.0 and absf(velocity.x) < 20.0


## Zonas "sem dano de queda" (SafeFallZone) avisam o herói ao entrar/sair.
func enter_safe_fall_zone() -> void:
	_safe_fall_zones += 1


func exit_safe_fall_zone() -> void:
	_safe_fall_zones = maxi(0, _safe_fall_zones - 1)


## Dano com invulnerabilidade curta. bypass = ignora a invulnerabilidade (queda, veneno contínuo).
func take_damage(amount: int, bypass: bool = false) -> bool:
	if not _alive or god_mode:
		return false
	if _invuln_left > 0.0 and not bypass:
		return false
	health.take_damage(amount)
	if not bypass:
		_invuln_left = invulnerability_time
	EventBus.player_hit.emit(global_position)
	return true


func paralyze(seconds: float) -> void:
	_paralyzed_left = maxf(_paralyzed_left, seconds)
	_release_hook(false)


## Monstro lama agarra o herói. Devolve false se ele já estiver preso/pendurado.
func grab(by: Node) -> bool:
	if held_by != null or _grapple == Grapple.HANG or not _alive:
		return false
	held_by = by
	_mash_times.clear()
	return true


func release_grab() -> void:
	held_by = null


func apply_push(speed_x: float) -> void:
	velocity.x += speed_x


## Lançado para cima (gêiser).
func launch(speed_y: float) -> void:
	_release_hook(false)
	velocity.y = -absf(speed_y)


func die_from(reason: String) -> void:
	if death_reason == "":
		death_reason = reason
	kill()


func kill() -> void:
	if death_reason == "":
		death_reason = "QUEDA FATAL"
	health.take_damage(health.max_health)


# ================================================================ movimento
func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		return
	velocity.y += physics.gravity_px() * delta
	if is_on_wall_only() and velocity.y > wall_slide_speed:
		velocity.y = wall_slide_speed            # colado na parede: desliza devagar


func _apply_horizontal(delta: float) -> void:
	var axis := Input.get_axis(&"move_left", &"move_right")
	if axis != 0.0:
		_facing = signf(axis)
		_muzzle.position.x = muzzle_reach * _facing
		_update_visual_scale()
	var target_speed := 0.0 if crouching else axis * physics.walk_speed_px()
	var accel := ground_accel if is_on_floor() else air_accel
	if _wall_lock_left > 0.0:
		_wall_lock_left -= delta
		accel = 200.0
	velocity.x = move_toward(velocity.x, target_speed, accel * delta)
	velocity.x += wind_push * delta


func _handle_jump() -> void:
	if not Input.is_action_just_pressed(&"jump"):
		return
	if is_on_floor():
		velocity.y = -physics.jump_velocity_px()
	elif is_on_wall_only():
		velocity.y = -physics.jump_velocity_px() * wall_jump_height_ratio
		velocity.x = get_wall_normal().x * wall_push_speed
		_wall_lock_left = wall_lock_time


func _handle_crouch() -> void:
	_set_crouch(Input.is_action_pressed(&"crouch") and is_on_floor())


func _set_crouch(on: bool) -> void:
	if on == crouching:
		return
	crouching = on
	var squash := 0.55 if on else 1.0
	var shift := _body_height * (1.0 - squash) / 2.0
	(_body_shape.shape as RectangleShape2D).size.y = _body_height * squash
	(_hurt_shape.shape as RectangleShape2D).size.y = _hurt_height * squash
	_body_shape.position.y = shift
	_hurt_shape.position.y = shift
	_visual.position.y = shift
	_muzzle.position.y = _muzzle_base_y + shift      # laser sai mais baixo agachado
	_update_visual_scale()


func _update_visual_scale() -> void:
	var squash := 0.55 if crouching else 1.0
	_visual.scale = Vector2(_base_scale * _facing, _base_scale * squash)


func _process_incapacitated(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, ground_accel * delta)
	if not is_on_floor():
		velocity.y += physics.gravity_px() * delta
	if held_by != null:
		velocity.x = 0.0
		if Input.is_action_just_pressed(&"jump"):
			_register_mash()


func _register_mash() -> void:
	var now := Time.get_ticks_msec()
	_mash_times.append(now)
	while not _mash_times.is_empty() and now - _mash_times[0] > int(escape_window * 1000.0):
		_mash_times.pop_front()
	if _mash_times.size() >= escape_presses:
		var monster := held_by
		held_by = null
		_mash_times.clear()
		if monster != null and monster.has_method(&"on_escaped"):
			monster.call(&"on_escaped")


func _check_landing(vy_before: float) -> void:
	if is_on_floor() and not _was_on_floor and vy_before >= fall_damage_speed \
			and _safe_fall_zones <= 0:
		take_damage(fall_damage, true)
	_was_on_floor = is_on_floor()


func _tick_timers(delta: float) -> void:
	_invuln_left = maxf(0.0, _invuln_left - delta)
	_paralyzed_left = maxf(0.0, _paralyzed_left - delta)
	_throw_cd = maxf(0.0, _throw_cd - delta)
	_hook_cd = maxf(0.0, _hook_cd - delta)
	hurtbox.enabled = _invuln_left <= 0.0
	_visual.visible = _invuln_left <= 0.0 or int(_invuln_left * 12.0) % 2 == 0   # pisca
	_visual.modulate = Color(0.6, 0.8, 1.0) if _paralyzed_left > 0.0 else Color.WHITE


# ================================================================ gancho
func _try_hook() -> void:
	if not has_hook or _hook_cd > 0.0:
		return
	var best: Node2D = null
	var best_dist := hook_range
	for node in get_tree().get_nodes_in_group(&"hook_anchors"):
		var anchor := node as Node2D
		var dist := global_position.distance_to(anchor.global_position)
		if dist < best_dist and anchor.global_position.y < global_position.y + 80.0:
			best = anchor
			best_dist = dist
	if best == null:
		return
	_anchor = best
	_grapple = Grapple.PULL
	_pull_time = 0.0
	_rope.visible = true
	velocity = Vector2.ZERO
	_set_crouch(false)


func _process_grapple(delta: float) -> void:
	if not is_instance_valid(_anchor):
		_release_hook(false)
		return
	var target := _anchor.global_position + Vector2(0.0, hang_offset)
	var to_target := target - global_position
	if _grapple == Grapple.PULL:
		_pull_time += delta
		if to_target.length() < 24.0:
			_grapple = Grapple.HANG
			velocity = Vector2.ZERO
		elif _pull_time > 2.0:
			_release_hook(false)
			return
		else:
			velocity = to_target.normalized() * hook_pull_speed
	else:
		global_position = global_position.lerp(target, 0.25)
		velocity = Vector2.ZERO
	move_and_slide()
	_rope.points = PackedVector2Array([Vector2(0, -30), to_local(_anchor.global_position)])
	if Input.is_action_just_pressed(&"jump") or Input.is_action_just_pressed(&"hook"):
		_release_hook(true)


## boost = true: solta com impulso para a frente e para cima (atravessar o buraco).
func _release_hook(boost: bool) -> void:
	if _grapple == Grapple.NONE:
		return
	_grapple = Grapple.NONE
	_rope.visible = false
	_hook_cd = 0.35
	if boost:
		var axis := Input.get_axis(&"move_left", &"move_right")
		var dir := axis if axis != 0.0 else _facing
		velocity = Vector2(dir * physics.walk_speed_px() * 1.15, -physics.jump_velocity_px() * 0.6)


# ================================================================ ataques
func _handle_attacks(delta: float) -> void:
	if Input.is_action_pressed(&"attack_laser"):
		laser.try_fire(_muzzle.global_position, Vector2(_facing, 0.0))
	if Input.is_action_just_pressed(&"reload"):
		laser.start_reload()
	if Input.is_action_just_pressed(&"attack_spear"):
		_start_melee(&"slash" if has_sword else &"spear")
	if has_sword and Input.is_action_just_pressed(&"attack_thrust"):
		_start_melee(&"thrust")
	if Input.is_action_just_pressed(&"throw_spear"):
		_throw_spear(Vector2(_facing, 0.0))
	if Input.is_action_just_pressed(&"throw_spear_up"):
		_throw_spear(Vector2.UP)
	if _melee_left > 0.0:
		_melee_left -= delta
		if _melee_left <= 0.0:
			_melee.monitoring = false
			_melee_visual.visible = false


func _start_melee(kind: StringName) -> void:
	if _melee_left > 0.0:
		return
	var data: Dictionary = MELEE[kind]
	var size: Vector2 = data["size"]
	_melee_damage = data["damage"]
	_melee_left = data["time"]
	(_melee_shape.shape as RectangleShape2D).size = size
	var melee_y := -4.0
	if crouching:
		melee_y = _body_height * 0.5 - 4.0 - size.y * 0.5     # agachado: golpe rente ao chão (aranhas)
	_melee.position = Vector2(data["reach"] * _facing, melee_y)
	_melee.scale.x = _facing
	var h := size / 2.0
	_melee_visual.points = PackedVector2Array([
		Vector2(-h.x, -h.y * 0.3), Vector2(h.x * 0.75, -h.y * 0.3), Vector2(h.x, 0.0),
		Vector2(h.x * 0.75, h.y * 0.3), Vector2(-h.x, h.y * 0.3)])
	_melee_visual.fill_color = Color(0.6, 0.85, 1.0) if kind != &"spear" else Color(0.95, 0.85, 0.5)
	_melee.monitoring = true
	_melee_visual.visible = true


func _on_melee_area_entered(area: Area2D) -> void:
	var target := area as Hurtbox
	if target != null:
		target.receive_hit(_melee_damage)


func _throw_spear(direction: Vector2) -> void:
	if _throw_cd > 0.0 or spear_throw_scene == null:
		return
	_throw_cd = spear_throw_cooldown
	var offset := Vector2(0.0, -60.0) if direction == Vector2.UP else Vector2(_facing * 40.0, -8.0)
	Projectile.spawn(spear_throw_scene, get_tree(), global_position + offset, direction)


# ================================================================ dano e morte
func _on_hurtbox_hit(damage: int) -> void:
	take_damage(damage)


func _on_died() -> void:
	_alive = false
	_release_hook(false)
	held_by = null
	hurtbox.enabled = false
	if death_reason == "":
		death_reason = "SEM VIDA"
	hide()
	died.emit()
