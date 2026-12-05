class_name PlayerPlatformer
extends CharacterBody2D
## O astronauta de TODAS as fases de plataforma (Mercúrio, Vênus e Marte).
## Juntou os três heróis antigos (o de Vênus, o PlayerMars e o PlayerMercury) num só.
##
## O JEITO de se mover é o mesmo em todo planeta ("pegada" de Hollow Knight): resposta rápida, coyote time,
## buffer de pulo, pulo de altura variável (solte o botão para pular baixo), deslizar e pular na parede,
## dash, gancho com balanço. Os NÚMEROS (gravidade, altura do pulo, velocidade) vêm do PlanetPhysics
## do planeta (campo "physics"; ver data/physics/).
##
## Teclas (autoload Controls, remapeáveis):
##   A/D ou setas = andar | ESPAÇO/W/↑ = pular (no ar: pulo duplo*; na parede: pulo de parede)
##   S/↓ = agachar (no chão) | ↓ + pular = descer de plataforma fina | SHIFT = dash*
##   J = laser (R recarrega) | K = golpe (↓ + K no ar = golpe para baixo que quica)
##   L = estocada* | I / U = arremessar a lança para a frente / para cima | E = gancho
##   Q / F / C = pulso / escudo / canhão (poderes ganhos nas viagens; ver hero_specials.gd)
## * melhorias: "double_jump", "dash" e "sword" (espada: golpe vira corte, libera a estocada).
##   Ficam no GameState e valem para o resto do jogo (achadas no mapa ou entregues pelo planeta).
##
## Quem fala com o herói (API usada por inimigos, objetos e fases dos três planetas):
##   take_hit(dano, x_origem, voltar_ao_seguro)  take_damage(dano, bypass_ou_posição)  heal(n)
##   paralyze(s)  launch(vy)  apply_push(vx)  grab(monstro)/release_grab()  kill()/die_from(motivo)
##   set_wind(fonte, força)  wind_x / push_x / wind_push  set_checkpoint(pos)  return_to_safe_position()
##   is_alive()  is_anchored()  is_standing_still()  is_stunned()  enter/exit_safe_fall_zone()
##   refresh_upgrades()  shake(força, duração)
## Camadas (etapa 2): corpo na 2 (player), colide com 1 (world) e 6 (oneway); golpes enxergam 3 (enemy) e 7 (breakable).

signal died
signal landed(impact: float)

const WORLD_LAYER := 1
const ONEWAY_LAYER := 32
const BREAKABLE_LAYER := 64
## Gancho: grupos de pontos de ancoragem dos três planetas (Vênus, Mercúrio, Marte).
const ANCHOR_GROUPS: Array[StringName] = [&"grapple_anchor", &"grapple_point", &"hook_anchors"]

## Golpes corpo a corpo: tamanho da área, alcance (x à frente; y no golpe para baixo), dano e duração.
const MELEE: Dictionary = {
	&"spear": {"size": Vector2(90, 24), "reach": 85.0, "damage": 2, "time": 0.15},
	&"slash": {"size": Vector2(210, 155), "reach": 132.0, "damage": 3, "time": 0.22},
	&"thrust": {"size": Vector2(310, 33), "reach": 187.0, "damage": 4, "time": 0.25},
	&"down": {"size": Vector2(80, 70), "reach": 85.0, "damage": 2, "time": 0.18},
}

## Física do planeta. Vazio = padrão (Vênus).
@export var physics: PlanetPhysics
@export var spear_throw_scene: PackedScene

@export_group("Movimento (igual em todo planeta)")
@export var ground_accel_time: float = 0.077    ## segundos até a velocidade máxima no chão
@export var ground_decel_time: float = 0.06
@export var air_accel_time: float = 0.11
@export var air_decel_time: float = 0.17
@export var jump_cut_gravity: float = 2.8       ## multiplica a gravidade se soltar o pulo na subida
@export var coyote_time: float = 0.10
@export var jump_buffer: float = 0.12

@export_group("Parede")
@export var wall_slide_speed: float = 160.0     ## velocidade máxima de queda agarrado na parede
@export var wall_jump_height_ratio: float = 0.95   ## força do pulo de parede em relação ao pulo normal
@export var wall_jump_push_ratio: float = 1.15  ## empurrão para longe da parede, em relação à corrida
@export var wall_jump_lock: float = 0.16        ## tempo sem controle horizontal após o pulo (evita grudar de volta)
@export var wall_coyote_time: float = 0.12

@export_group("Dash (melhoria \"dash\")")
@export var dash_speed_ratio: float = 2.4       ## velocidade do dash em relação à corrida
@export var dash_time: float = 0.16
@export var dash_cooldown: float = 0.35

@export_group("Gancho")
@export var grapple_range: float = 900.0
@export var grapple_min_height: float = 32.0    ## o ponto precisa estar pelo menos isto acima do herói
@export var swing_gravity_min: float = 980.0    ## o balanço tem peso de pêndulo mesmo em baixa gravidade
@export var swing_force_ratio: float = 3.0      ## força do balanço com A/D, em relação à corrida
@export var max_swing_ratio: float = 2.4        ## velocidade máxima balançando, em relação à corrida
@export var swing_damping: float = 0.2
@export var release_keep: float = 1.1           ## mantém o embalo ao soltar
@export var release_jump_ratio: float = 0.33    ## impulso para cima ao soltar com pulo (fração do pulo)
@export var grapple_cooldown: float = 0.3

@export_group("Dano")
@export var invulnerable_time: float = 1.2
@export var stun_time: float = 0.28
@export var knockback_ratio: Vector2 = Vector2(0.78, 0.5)   ## (× corrida, × pulo)

@export_group("Combate")
@export var muzzle_reach: float = 60.0
@export var spear_throw_cooldown: float = 0.8

@export_group("Testes")
@export var always_all_upgrades: bool = false   ## liga pulo duplo, dash e espada sem pegar no mapa

@export_group("Animação")
@export var wait_after: float = 6.0             ## segundos parado até olhar para a câmera

## A fase define isso para impedir "pontos seguros" ao lado de espinhos. Recebe a posição global.
var safe_spot_validator: Callable = Callable()
var facing: float = 1.0
## Vento de Vênus (WindZone escreve a cada quadro, px/s). Só empurra no ar.
var wind_x: float = 0.0
## Empurrão de rajadas de monstros (px/s), vale também no chão. Zera a cada quadro.
var push_x: float = 0.0
## Vento das bordas de Marte (ScreenLock escreve, px/s²).
var wind_push: float = 0.0
## Vento das GustZone de Mercúrio (soma das zonas; ver set_wind).
var wind: Vector2 = Vector2.ZERO
## Abaixo desta altura o herói volta ao último chão seguro (a fase de Mercúrio define).
var fall_death_y: float = INF
var crouching: bool = false
var death_reason: String = ""
var held_by: Node = null                        ## monstro que está agarrando o herói (lama de Marte)
var god_mode: bool = false                      ## só para testes (tecla de debug)
var specials: HeroSpecials
## Sobrevivência de Marte (só existe se o PlanetPhysics tiver regras).
var survival: SurvivalManager

## Espada (melhoria "sword"). Escrever true libera e salva.
var has_sword: bool:
	get: return always_all_upgrades or GameState.has_upgrade("sword")
	set(value):
		if value:
			GameState.unlock_upgrade("sword")
## Aceleração no chão em px/s² (o chão escorregadio da arena do Golem troca isto e depois devolve).
var ground_accel: float:
	get: return _ground_accel_override if _ground_accel_override > 0.0 else _run() / ground_accel_time
	set(value):
		_ground_accel_override = value
## O gancho é habilidade básica desde a unificação (o item de gancho de Marte não libera mais nada).
var has_hook: bool:
	get: return true
	set(_value):
		pass

@onready var laser: WeaponComponent = $LaserGun
@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var camera: PlatformerCamera = $Camera2D
@onready var _muzzle: Marker2D = $Muzzle
@onready var _melee: Area2D = $SpearHitbox
@onready var _melee_shape: CollisionShape2D = $SpearHitbox/CollisionShape2D
@onready var _melee_visual: ShapeVisual = $SpearHitbox/Visual
@onready var _visual: Node2D = $Visual
@onready var _sprite: AnimatedSprite2D = $Visual/Sprite
@onready var _body_shape: CollisionShape2D = $CollisionShape2D
@onready var _hurt_shape: CollisionShape2D = $Hurtbox/CollisionShape2D

var _alive: bool = true
var _ground_accel_override: float = 0.0
var _can_double: bool = false
var _can_dash: bool = false
var _coyote: float = 0.0
var _buffer: float = 0.0
var _air_jumps_left: int = 0
var _dash_left: float = 0.0
var _dash_cd: float = 0.0
var _air_dashed: bool = false
var _stun_left: float = 0.0
var _shock_left: float = 0.0
var _invuln_left: float = 0.0
var _respawn_pending: bool = false
var _hit_from_x: float = 0.0
var _hit_respawn: bool = false
var _drop_left: float = 0.0
var _jump_start_left: float = 0.0
var _land_left: float = 0.0
var _idle_time: float = 0.0
var _was_on_floor: bool = true
var _prev_vy: float = 0.0
var _safe_timer: float = 0.0
var _last_safe: Vector2
var _safe_fall_zones: int = 0
var _time: float = 0.0
var _tween: Tween
var _touching_wall: bool = false
var _wall_normal_x: float = 0.0
var _wall_coyote: float = 0.0
var _wall_lock: float = 0.0
var _wall_sliding: bool = false
var _wind_sources: Dictionary = {}
var _mash_times: Array[int] = []
# gancho
var _hooked: bool = false
var _anchor: Node2D
var _rope_len: float = 0.0
var _grapple_cd: float = 0.0
var _miss_left: float = 0.0
var _rope: Line2D
var _highlighted: Node2D
# golpes
var _melee_left: float = 0.0
var _melee_kind: StringName = &""
var _melee_hits: Array = []
var _throw_cd: float = 0.0
# formas originais (agachar)
var _body_size: Vector2
var _hurt_size: Vector2
var _visual_base_y: float = 0.0
var _muzzle_base_y: float = 0.0


func _ready() -> void:
	add_to_group(&"player")
	add_to_group(&"hero")                       # nome usado pelo código de Marte
	# Sair de uma plataforma que se move (gêiser de Marte) NÃO soma a velocidade dela:
	# antes, pular ou sair de uma plataforma subindo lançava o herói alto demais e ele morria na queda.
	platform_on_leave = CharacterBody2D.PLATFORM_ON_LEAVE_DO_NOTHING
	if physics == null:
		physics = PlanetPhysics.new()
	for u in physics.granted_upgrades:
		GameState.unlock_upgrade(u)
	refresh_upgrades()
	# formas próprias (agachar muda o tamanho; não pode alterar a cena guardada em cache)
	_body_shape.shape = _body_shape.shape.duplicate()
	_hurt_shape.shape = _hurt_shape.shape.duplicate()
	_melee_shape.shape = _melee_shape.shape.duplicate()
	_body_size = (_body_shape.shape as RectangleShape2D).size
	_hurt_size = (_hurt_shape.shape as RectangleShape2D).size
	_visual_base_y = _visual.position.y
	_muzzle_base_y = _muzzle.position.y
	_melee.monitoring = false
	_melee_visual.visible = false
	health.died.connect(_on_died)
	health.reset(Settings.hero_max_health())          # dificuldade escolhida nas configurações
	hurtbox.hit.connect(_on_hurtbox_hit)
	_last_safe = global_position
	call_deferred(&"_reset_safe_position")            # depois que a fase posiciona o herói
	specials = HeroSpecials.new()
	add_child(specials)
	if physics.survival_rules != null:
		survival = SurvivalManager.new()
		survival.name = "SurvivalManager"
		survival.rules = physics.survival_rules
		survival.breach_smoke = physics.survival_breach_smoke
		add_child(survival)
	_rope = Line2D.new()
	_rope.top_level = true                       # pontos em coordenadas do mundo
	_rope.width = 5.0
	_rope.default_color = Color(0.95, 0.78, 0.32)
	_rope.z_index = 3
	_rope.visible = false
	add_child(_rope)


## Lê do GameState quais melhorias o herói tem (chame de novo depois de pegar uma).
func refresh_upgrades() -> void:
	_can_double = always_all_upgrades or GameState.has_upgrade("double_jump")
	_can_dash = always_all_upgrades or GameState.has_upgrade("dash")
	_air_jumps_left = _air_jumps_max()


func _air_jumps_max() -> int:
	return 1 if _can_double else 0


func _physics_process(delta: float) -> void:
	if not _alive:
		return
	_time += delta
	_tick_timers(delta)
	if global_position.y > fall_death_y:
		return_to_safe_position()
		return
	var on_floor := is_on_floor()

	if _stun_left > 0.0:
		_process_stun(delta)
		_update_animation(0.0, on_floor)
		return

	var axis := Input.get_axis(&"move_left", &"move_right")
	_update_grapple_miss(delta)
	if _hooked:
		_process_grapple(delta, axis)
		_handle_attacks(delta)
		_update_animation(axis, false)
		_prev_vy = velocity.y
		return

	if held_by != null:                          # agarrado pelo monstro de lama: só aperta pulo para escapar
		_process_held(delta)
		_handle_attacks(delta)
		_update_animation(0.0, on_floor)
		return

	if Input.is_action_just_pressed(&"grapple") and _grapple_cd <= 0.0:
		_try_grapple()
		if _hooked:
			return
	if on_floor:
		_coyote = coyote_time
		_air_dashed = false
		_air_jumps_left = _air_jumps_max()
	if Input.is_action_just_pressed(&"jump"):
		_buffer = jump_buffer
	_set_crouch(on_floor and Input.is_action_pressed(&"move_down") and _dash_left <= 0.0)

	if axis != 0.0 and _dash_left <= 0.0 and _wall_lock <= 0.0:
		facing = signf(axis)

	# agarrado na parede: no ar, encostado, apertando para o lado dela e caindo
	_wall_sliding = not on_floor and _touching_wall and axis != 0.0 \
			and signf(axis) == -_wall_normal_x and velocity.y > 0.0 and _dash_left <= 0.0
	if _touching_wall and not on_floor:
		_wall_coyote = wall_coyote_time
	if _wall_sliding:
		facing = -_wall_normal_x           # olha para a parede
		_air_dashed = false                # tocar a parede devolve o dash

	# --- dash -----------------------------------------------------------
	if _can_dash and Input.is_action_just_pressed(&"dash") and _dash_cd <= 0.0 and _dash_left <= 0.0 \
			and (on_floor or not _air_dashed):
		_dash_left = dash_time
		_dash_cd = dash_cooldown
		_air_dashed = not on_floor
		_buffer = 0.0
		_set_crouch(false)
		_squash(Vector2(1.3, 0.8), 0.2)

	if _dash_left > 0.0:
		velocity = Vector2(facing * _run() * dash_speed_ratio, 0.0)
		_dash_left -= delta
		if _dash_left <= 0.0:
			velocity.x = facing * _run() * 0.7
	else:
		if _wall_lock <= 0.0:
			_move_horizontal(axis, on_floor, delta)
		_apply_gravity(on_floor, delta)
		_try_jump(on_floor)
	velocity.x += wind_push * delta

	var extra := push_x + wind.x + (wind_x if (not on_floor and _dash_left <= 0.0) else 0.0)
	velocity.x += extra
	var vy_before := velocity.y
	move_and_slide()
	velocity.x -= extra
	wind_x = 0.0
	push_x = 0.0
	_touching_wall = is_on_wall_only()
	if _touching_wall:
		_wall_normal_x = get_wall_normal().x
	_check_landing(vy_before)
	_track_safe_spot(delta)
	_handle_attacks(delta)
	_update_animation(axis, is_on_floor())
	_prev_vy = velocity.y


# ----------------------------------------------------------------- movimento
func _run() -> float:
	return physics.walk_speed_px()


func _tick_timers(delta: float) -> void:
	_coyote -= delta
	_buffer -= delta
	_dash_cd -= delta
	_grapple_cd -= delta
	_throw_cd -= delta
	_jump_start_left -= delta
	_land_left -= delta
	_wall_coyote -= delta
	_wall_lock -= delta
	if _shock_left > 0.0:
		_shock_left -= delta
		var alpha := _visual.modulate.a
		_visual.modulate = Color(1.7, 1.7, 0.5, alpha) if int(_shock_left * 30.0) % 2 == 0 else Color(1, 1, 1, alpha)
		if _shock_left <= 0.0:
			_visual.modulate = Color(1, 1, 1, alpha)
	if _drop_left > 0.0:
		_drop_left -= delta
		if _drop_left <= 0.0:
			collision_mask = collision_mask | ONEWAY_LAYER
	if _invuln_left > 0.0:
		_invuln_left -= delta
		_visual.modulate.a = 0.35 if int(_invuln_left * 14.0) % 2 == 0 else 1.0
		if _invuln_left <= 0.0:
			_visual.modulate.a = 1.0
			hurtbox.enabled = true


func _move_horizontal(axis: float, on_floor: bool, delta: float) -> void:
	var target := 0.0 if crouching else axis * _run()
	var t: float
	if axis != 0.0 and not crouching:
		t = ground_accel_time if on_floor else air_accel_time
	else:
		t = ground_decel_time if on_floor else air_decel_time
	var rate := _run() / maxf(t, 0.001)
	if on_floor and _ground_accel_override > 0.0:
		rate = _ground_accel_override               # chão escorregadio (Golem)
	velocity.x = move_toward(velocity.x, target, rate * delta)


func _apply_gravity(on_floor: bool, delta: float) -> void:
	if on_floor:
		return
	var g := physics.gravity_px() if velocity.y < 0.0 else physics.fall_gravity_px()
	if velocity.y < 0.0 and not Input.is_action_pressed(&"jump"):
		g *= jump_cut_gravity                 # soltou o botão: corta a subida (pulo baixo)
	velocity.y = minf(velocity.y + g * delta, physics.max_fall_speed)
	if _wall_sliding:
		velocity.y = minf(velocity.y, wall_slide_speed)


func _try_jump(on_floor: bool) -> void:
	if _buffer <= 0.0:
		return
	if on_floor and Input.is_action_pressed(&"move_down") and not _solid_below():
		_drop_through()                       # ↓ + pular numa plataforma fina
		_buffer = 0.0
		return
	if _coyote > 0.0:                          # pulo normal (ou logo depois de sair da borda)
		velocity.y = -physics.jump_velocity_px()
		_after_jump()
		_coyote = 0.0
		return
	if not on_floor and _wall_coyote > 0.0:    # pulo de parede: empurra para longe e devolve o pulo duplo
		velocity = Vector2(_wall_normal_x * _run() * wall_jump_push_ratio,
				-physics.jump_velocity_px() * wall_jump_height_ratio)
		facing = signf(_wall_normal_x)
		_wall_lock = wall_jump_lock
		_wall_coyote = 0.0
		_wall_sliding = false
		_air_jumps_left = _air_jumps_max()
		_after_jump()
		return
	if not on_floor and _air_jumps_left > 0:   # pulo duplo
		_air_jumps_left -= 1
		velocity.y = -physics.air_jump_velocity_px()
		_after_jump()
		_spawn_double_jump_effect()


func _after_jump() -> void:
	_buffer = 0.0
	_jump_start_left = 0.07
	_set_crouch(false)
	_squash(Vector2(0.86, 1.16), 0.2)


func _solid_below() -> bool:
	var space := get_world_2d().direct_space_state
	var from := global_position + Vector2(0.0, _body_size.y * 0.5 - 6.0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, 16.0), WORLD_LAYER)
	return not space.intersect_ray(query).is_empty()


func _drop_through() -> void:
	collision_mask = collision_mask & ~ONEWAY_LAYER
	_drop_left = 0.22
	position.y += 2.0


## Agachar: corpo e área de dano encolhem (passar por baixo de rajadas, golpe rente ao chão em aranhas).
func _set_crouch(on: bool) -> void:
	if on == crouching:
		return
	crouching = on
	var squash := 0.55 if on else 1.0
	var shift := _body_size.y * (1.0 - squash) / 2.0
	(_body_shape.shape as RectangleShape2D).size.y = _body_size.y * squash
	(_hurt_shape.shape as RectangleShape2D).size.y = _hurt_size.y * squash
	_body_shape.position.y = shift
	_hurt_shape.position.y = shift
	_muzzle.position.y = _muzzle_base_y + shift      # laser sai mais baixo agachado


func _check_landing(vy_before: float) -> void:
	var on_floor := is_on_floor()
	if on_floor and not _was_on_floor:
		if vy_before > 700.0:
			_land_left = 0.14
			_squash(Vector2(1.2, 0.8), 0.22)
			landed.emit(vy_before)
			if vy_before > 1100.0:
				shake(8.0, 0.18)
		if physics.fall_damage_speed > 0.0 and vy_before >= physics.fall_damage_speed and _safe_fall_zones <= 0:
			take_damage(physics.fall_damage, true)      # queda alta machuca (Marte)
	_was_on_floor = on_floor


func _track_safe_spot(delta: float) -> void:
	_safe_timer -= delta
	if _safe_timer > 0.0 or not is_on_floor():
		return
	_safe_timer = 0.15
	if not safe_spot_validator.is_valid() or safe_spot_validator.call(global_position):
		_last_safe = global_position


func _reset_safe_position() -> void:
	_last_safe = global_position


## Monstro de lama segurando: sem andar; apertar pulo várias vezes escapa.
func _process_held(delta: float) -> void:
	velocity.x = 0.0
	if not is_on_floor():
		velocity.y = minf(velocity.y + physics.fall_gravity_px() * delta, physics.max_fall_speed)
	if Input.is_action_just_pressed(&"jump"):
		_register_mash()
	move_and_slide()


func _register_mash() -> void:
	const ESCAPE_PRESSES := 8
	const ESCAPE_WINDOW_MS := 1000
	var now := Time.get_ticks_msec()
	_mash_times.append(now)
	while not _mash_times.is_empty() and now - _mash_times[0] > ESCAPE_WINDOW_MS:
		_mash_times.pop_front()
	if _mash_times.size() >= ESCAPE_PRESSES:
		var monster := held_by
		held_by = null
		_mash_times.clear()
		if monster != null and monster.has_method(&"on_escaped"):
			monster.call(&"on_escaped")


## Chamado pelas GustZone de Mercúrio. force = Vector2.ZERO remove a contribuição da zona.
func set_wind(source: Object, force: Vector2) -> void:
	if force == Vector2.ZERO:
		_wind_sources.erase(source)
	else:
		_wind_sources[source] = force
	wind = Vector2.ZERO
	for f in _wind_sources.values():
		wind += f


# ----------------------------------------------------------------- gancho
func _hand() -> Vector2:
	return global_position + Vector2(facing * 10.0, -30.0)


func _try_grapple() -> void:
	_grapple_cd = grapple_cooldown
	var target := _find_anchor()
	if target == null:
		_miss_left = 0.15                       # errou: a corda sai e volta
		return
	_anchor = target
	_rope_len = maxf(global_position.distance_to(_anchor.global_position), 120.0)
	_hooked = true
	_set_anchor_active(true)
	_set_highlight(null)
	_dash_left = 0.0
	_set_crouch(false)
	_rope.visible = true


func _find_anchor() -> Node2D:
	var best: Node2D = null
	var best_score := INF
	var space := get_world_2d().direct_space_state
	for group in ANCHOR_GROUPS:
		for node in get_tree().get_nodes_in_group(group):
			var a := node as Node2D
			if a == null or not a.is_visible_in_tree():
				continue
			var d := a.global_position - global_position
			if d.length() > grapple_range or d.y > -grapple_min_height:
				continue                          # só mira para cima
			var query := PhysicsRayQueryParameters2D.create(global_position, a.global_position, WORLD_LAYER)
			query.exclude = [get_rid()]
			var hit := space.intersect_ray(query)
			if not hit.is_empty() and hit.get("collider") != a and not a.is_ancestor_of(hit.get("collider")):
				continue                          # parede no caminho
			var behind := d.x * facing < -60.0
			var score := d.length() + (400.0 if behind else 0.0)
			if score < best_score:
				best_score = score
				best = a
	return best


func _update_grapple_miss(delta: float) -> void:
	if _miss_left > 0.0:
		_miss_left -= delta
		_rope.visible = _miss_left > 0.0
		if _rope.visible:
			_rope.points = PackedVector2Array([_hand(), _hand() + Vector2(facing * 0.7, -0.7).normalized() \
					* grapple_range * 0.4 * (1.0 - _miss_left / 0.15)])
	elif not _hooked:
		_set_highlight(_find_anchor() if _highlight_wanted() else null)


## Destacar o ponto alcançável só onde há pontos com destaque (Mercúrio), a cada 4 quadros.
func _highlight_wanted() -> bool:
	return Engine.get_physics_frames() % 4 == 0 and not get_tree().get_nodes_in_group(&"grapple_point").is_empty()


func _set_highlight(target: Node2D) -> void:
	if target == _highlighted:
		return
	if is_instance_valid(_highlighted) and _highlighted.has_method(&"set_highlight"):
		_highlighted.call(&"set_highlight", false)
	_highlighted = target
	if _highlighted != null and _highlighted.has_method(&"set_highlight"):
		_highlighted.call(&"set_highlight", true)


func _set_anchor_active(on: bool) -> void:
	if is_instance_valid(_anchor) and &"active" in _anchor:
		_anchor.set(&"active", on)


func _process_grapple(delta: float, axis: float) -> void:
	if not is_instance_valid(_anchor):
		_release_grapple(false)
		return
	var anchor_pos := _anchor.global_position
	var v := velocity
	v.y += maxf(physics.gravity_px(), swing_gravity_min) * delta
	var offset := global_position - anchor_pos
	var dist := maxf(offset.length(), 0.001)
	var radial := offset / dist
	if axis != 0.0:                               # balanço na direção da tangente
		var tangent := Vector2(-radial.y, radial.x)
		if tangent.x < 0.0:
			tangent = -tangent
		v += tangent * axis * _run() * swing_force_ratio * delta
	if dist >= _rope_len:                         # corda esticada: só gira em volta do ponto
		var outward := v.dot(radial)
		if outward > 0.0:
			v -= radial * outward
	v *= maxf(1.0 - swing_damping * delta, 0.0)
	velocity = v.limit_length(_run() * max_swing_ratio)
	move_and_slide()
	offset = global_position - anchor_pos
	if offset.length() > _rope_len:               # corrige o "esticão"
		move_and_collide(-offset.normalized() * (offset.length() - _rope_len))
	_rope.points = PackedVector2Array([_hand(), anchor_pos])
	_visual.rotation = clampf((global_position.x - anchor_pos.x) / _rope_len * 0.7, -0.5, 0.5)
	facing = signf(velocity.x) if absf(velocity.x) > 60.0 else facing
	if Input.is_action_just_pressed(&"jump"):
		_release_grapple(true)
	elif Input.is_action_just_pressed(&"grapple") or Input.is_action_just_pressed(&"dash") or _stun_left > 0.0:
		_release_grapple(false)
	elif is_on_floor() and velocity.length() < 120.0:
		_release_grapple(false)


func _release_grapple(boost: bool) -> void:
	if not _hooked:
		return
	_hooked = false
	_rope.visible = false
	_visual.rotation = 0.0
	_set_anchor_active(false)
	_anchor = null
	_grapple_cd = grapple_cooldown
	_air_jumps_left = _air_jumps_max()
	_air_dashed = false
	velocity *= release_keep
	var up := physics.jump_velocity_px() * release_jump_ratio
	if boost and velocity.y > -up:
		velocity.y = -up


# ----------------------------------------------------------------- estado (para outros sistemas)
func is_alive() -> bool:
	return _alive


## Pendurado no gancho: imune à rajada do golem (Marte).
func is_anchored() -> bool:
	return _hooked


func is_stunned() -> bool:
	return _stun_left > 0.0


## Parado = no chão OU pendurado no gancho, sem andar, sem agachar. (Conta para o frio de Marte.)
func is_standing_still() -> bool:
	return (is_on_floor() or _hooked) and not crouching and held_by == null \
		and _stun_left <= 0.0 and absf(velocity.x) < 20.0


func enter_safe_fall_zone() -> void:
	_safe_fall_zones += 1


func exit_safe_fall_zone() -> void:
	_safe_fall_zones = maxi(0, _safe_fall_zones - 1)


## Treme a câmera que estiver ativa (a do herói ou a ScreenLock de Marte).
func shake(power: float, duration: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam != null and cam.has_method(&"shake"):
		cam.call(&"shake", power, duration)


# ----------------------------------------------------------------- dano
## Define para onde o herói volta após um espinho (a fase chama isso no início).
func set_checkpoint(pos: Vector2) -> void:
	_last_safe = pos


## Volta ao último chão seguro, sem dano (quedas em vãos de Mercúrio, espinhos).
func return_to_safe_position() -> void:
	_release_grapple(false)
	global_position = _last_safe
	velocity = Vector2.ZERO
	if camera != null and camera.is_current():
		camera.reset_smoothing()


## Golpe com origem conhecida. respawn = volta ao último ponto seguro (espinhos).
## Devolve true se o golpe realmente causou dano (false = escudo bloqueou ou está invulnerável).
func take_hit(amount: int, from_x: float, respawn: bool = false) -> bool:
	return _hurt(amount, from_x, respawn, false)


## Dano genérico. O 2º argumento pode ser:
##   bool    -> bypass (true = ignora a invulnerabilidade e não empurra; queda, veneno contínuo)  [Marte]
##   Vector2 -> posição de quem bateu (empurra para longe)                                       [Mercúrio]
func take_damage(amount: int, source: Variant = null) -> bool:
	if source is bool:
		return _hurt(amount, global_position.x + facing, false, source)
	if source is Vector2:
		return _hurt(amount, (source as Vector2).x, false, false)
	return _hurt(amount, global_position.x + facing, false, false)


func heal(amount: int) -> bool:
	return health.heal(amount)


func _hurt(amount: int, from_x: float, respawn: bool, bypass: bool) -> bool:
	if not _alive or god_mode:
		return false
	if bypass:
		health.take_damage(amount)
		EventBus.player_hit.emit(global_position)
		return true
	if not respawn and specials != null and specials.absorb(amount, from_x):
		return false                            # o escudo de plasma bloqueou
	_hit_from_x = from_x
	_hit_respawn = respawn
	return hurtbox.receive_hit(amount)


## Choque (raio, aranha): fica sem se mexer, sem atacar e piscando em amarelo.
func paralyze(seconds: float) -> void:
	_stun_left = maxf(_stun_left, seconds)
	_shock_left = seconds
	velocity.x = 0.0
	shake(8.0, 0.3)


## Lançado para cima (gêiser).
func launch(speed_y: float) -> void:
	_release_grapple(false)
	velocity.y = -absf(speed_y)


func apply_push(speed_x: float) -> void:
	velocity.x += speed_x


## Monstro de lama agarra o herói. Devolve false se ele já estiver preso ou pendurado.
func grab(by: Node) -> bool:
	if held_by != null or _hooked or not _alive:
		return false
	held_by = by
	_mash_times.clear()
	return true


func release_grab() -> void:
	held_by = null


func die_from(reason: String) -> void:
	if death_reason == "":
		death_reason = reason
	kill()


func kill() -> void:
	if death_reason == "":
		death_reason = "QUEDA FATAL"
	health.take_damage(health.max_health)


func _on_hurtbox_hit(_damage: int) -> void:
	_release_grapple(false)
	hurtbox.enabled = false
	_invuln_left = invulnerable_time
	_stun_left = stun_time
	_dash_left = 0.0
	_respawn_pending = _hit_respawn
	if _hit_respawn:
		velocity = Vector2.ZERO
	else:
		var dir := signf(global_position.x - _hit_from_x)
		if dir == 0.0:
			dir = -facing
		velocity = Vector2(dir * _run() * knockback_ratio.x, -physics.jump_velocity_px() * knockback_ratio.y)
	shake(10.0, 0.25)
	EventBus.player_hit.emit(global_position)
	_hit_respawn = false
	_hit_from_x = global_position.x + facing     # próximo golpe sem origem: empurra para trás


func _process_stun(delta: float) -> void:
	_stun_left -= delta
	if not _respawn_pending:
		velocity.y = minf(velocity.y + physics.fall_gravity_px() * delta, physics.max_fall_speed)
		velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
		move_and_slide()
	if _stun_left <= 0.0 and _respawn_pending:
		_respawn_pending = false
		return_to_safe_position()


func _on_died() -> void:
	_alive = false
	_release_grapple(false)
	_set_highlight(null)
	held_by = null
	velocity = Vector2.ZERO
	hurtbox.enabled = false
	_melee.monitoring = false
	if death_reason == "":
		death_reason = "SEM VIDA"
	_sprite.play(&"hurt")
	var t := create_tween()
	t.tween_property(_visual, "modulate:a", 0.0, 0.7)
	died.emit()


# ----------------------------------------------------------------- ataques
func _handle_attacks(delta: float) -> void:
	if _stun_left > 0.0:
		return
	_muzzle.position.x = muzzle_reach * facing
	if Input.is_action_pressed(&"attack_laser"):
		laser.try_fire(_muzzle.global_position, Vector2(facing, 0.0))
	if Input.is_action_just_pressed(&"reload"):
		laser.start_reload()
	if Input.is_action_just_pressed(&"attack_spear"):
		if not is_on_floor() and Input.is_action_pressed(&"move_down") and not _hooked:
			_start_melee(&"down")
		else:
			_start_melee(&"slash" if has_sword else &"spear")
	if has_sword and Input.is_action_just_pressed(&"attack_thrust"):
		_start_melee(&"thrust")
	if Input.is_action_just_pressed(&"throw_spear"):
		_throw_spear(Vector2(facing, 0.0))
	if Input.is_action_just_pressed(&"throw_spear_up"):
		_throw_spear(Vector2.UP)
	if _melee_left > 0.0:
		_melee_left -= delta
		_apply_melee_hits()
		if _melee_left <= 0.0:
			_melee.monitoring = false
			_melee_visual.visible = false


func _start_melee(kind: StringName) -> void:
	if _melee_left > 0.0:
		return
	var data: Dictionary = MELEE[kind]
	var size: Vector2 = data["size"]
	_melee_kind = kind
	_melee_left = data["time"]
	_melee_hits.clear()
	(_melee_shape.shape as RectangleShape2D).size = size
	var h := size / 2.0
	if kind == &"down":
		_melee.position = Vector2(0.0, data["reach"])
		_melee.scale.x = 1.0
		_melee_visual.points = PackedVector2Array([
			Vector2(-h.x * 0.3, -h.y), Vector2(h.x * 0.3, -h.y), Vector2(h.x * 0.3, h.y * 0.75),
			Vector2(0.0, h.y), Vector2(-h.x * 0.3, h.y * 0.75)])
	else:
		var melee_y := -5.0
		if crouching:
			melee_y = _body_size.y * 0.5 - 4.0 - size.y * 0.5     # agachado: golpe rente ao chão (aranhas)
		_melee.position = Vector2(float(data["reach"]) * facing, melee_y)
		_melee.scale.x = facing
		_melee_visual.points = PackedVector2Array([
			Vector2(-h.x, -h.y * 0.3), Vector2(h.x * 0.75, -h.y * 0.3), Vector2(h.x, 0.0),
			Vector2(h.x * 0.75, h.y * 0.3), Vector2(-h.x, h.y * 0.3)])
	_melee_visual.fill_color = Color(0.95, 0.85, 0.5) if kind == &"spear" or kind == &"down" else Color(0.6, 0.85, 1.0)
	_melee.monitoring = true
	_melee_visual.visible = true


## A cada quadro do golpe: acerta cada alvo uma vez (Hurtbox de Vênus/Marte, take_damage de Mercúrio,
## cristais de quique). Paredes trincadas de Marte (Hurtbox na camada 7) só quebram com a lança arremessada.
func _apply_melee_hits() -> void:
	var targets: Array = _melee.get_overlapping_areas()
	targets.append_array(_melee.get_overlapping_bodies())
	for target in targets:
		if target == self or target == hurtbox:
			continue
		var receiver := Damage.resolve(target, false)
		var bounce: bool = receiver == null and (target as Node).is_in_group(&"bounce")
		var key: Object = receiver if receiver != null else target
		if (receiver == null and not bounce) or key in _melee_hits:
			continue
		_melee_hits.append(key)
		if receiver != null:
			Damage.deal(receiver, int(MELEE[_melee_kind]["damage"]), global_position)
		elif target.has_method(&"on_bounced"):
			target.call(&"on_bounced")
		if _melee_kind == &"down":                # golpe para baixo acertou: quica
			var strength = target.get(&"bounce_velocity")
			velocity.y = float(strength) if strength != null else -physics.jump_velocity_px()
			_air_jumps_left = _air_jumps_max()
			_air_dashed = false


func _throw_spear(direction: Vector2) -> void:
	if _throw_cd > 0.0 or spear_throw_scene == null:
		return
	_throw_cd = spear_throw_cooldown
	var offset := Vector2(0.0, -60.0) if direction == Vector2.UP else Vector2(facing * 40.0, -8.0)
	Projectile.spawn(spear_throw_scene, get_tree(), global_position + offset, direction)


## Anel de poeira nos pés no pulo duplo (feito por código, sem arte).
func _spawn_double_jump_effect() -> void:
	var ring := CPUParticles2D.new()
	ring.one_shot = true
	ring.explosiveness = 1.0
	ring.amount = 18
	ring.lifetime = 0.35
	ring.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	ring.emission_sphere_radius = 6.0
	ring.direction = Vector2.DOWN
	ring.spread = 80.0
	ring.gravity = Vector2.ZERO
	ring.initial_velocity_min = 120.0
	ring.initial_velocity_max = 200.0
	ring.scale_amount_min = 2.0
	ring.scale_amount_max = 4.0
	ring.color = Color(0.75, 0.92, 1.0, 0.9)
	get_parent().add_child(ring)
	ring.global_position = global_position + Vector2(0.0, _body_size.y * 0.5)
	ring.emitting = true
	ring.finished.connect(ring.queue_free)


# ----------------------------------------------------------------- animação
func _update_animation(axis: float, on_floor: bool) -> void:
	_sprite.flip_h = facing < 0.0
	var anim: StringName
	if _stun_left > 0.0 or held_by != null:
		anim = &"hurt"
	elif _hooked:
		anim = &"hang"
	elif _dash_left > 0.0:
		anim = &"dash"
	elif not on_floor:
		_idle_time = 0.0
		if _wall_sliding:
			anim = &"wall"
		elif _jump_start_left > 0.0:
			anim = &"jump_start"
		elif velocity.y > 120.0:
			anim = &"fall"
		else:
			anim = &"rise"
	elif _land_left > 0.0:
		anim = &"land"
	elif crouching:
		_idle_time = 0.0
		anim = &"crouch"
	elif absf(velocity.x) > 40.0 and axis != 0.0:
		_idle_time = 0.0
		anim = &"run"
	else:
		_idle_time += get_physics_process_delta_time()
		anim = &"wait" if _idle_time > wait_after else &"idle"
	if _sprite.animation != anim:
		_sprite.play(anim)
	_sprite.speed_scale = clampf(absf(velocity.x) / _run(), 0.7, 1.15) if anim == &"run" else 1.0
	# respiração leve parado (só quando nenhum "squash" está rodando)
	if anim == &"idle" and (_tween == null or not _tween.is_running()):
		_visual.scale = Vector2(1.0, 1.0 + 0.012 * sin(_time * 2.4))
	elif _tween == null or not _tween.is_running():
		_visual.scale = Vector2.ONE


func _squash(to: Vector2, duration: float) -> void:
	if _tween != null:
		_tween.kill()
	_visual.scale = to
	_tween = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_visual, "scale", Vector2.ONE, duration)
