class_name BossGolem
extends Node2D
## CHEFE FINAL DE MARTE — GOLEM VULCÂNICO (versão funcional, silhueta provisória).
##
## COMO LER ESTE ARQUIVO (ordem):  1) constantes de POSES  2) _run_loop e _pick_attack  3) um ataque (_atk_stomp)
## 4) _aim_arm (cinemática inversa)  5) vulnerabilidade/dano.   O README da pasta explica o desenho geral.
##
## ESTRUTURA DA CENA (veja boss_golem.tscn):  origem = PÉS do chefe, no chão. A arte olha para +x; para olhar
## para o herói basta inverter Rig.scale.x. Esqueleto de nós ("ossos"): Rig > Torso > (Head, ArmFront > Forearm > Hand, ...)
## e Rig > (LegFront, LegBack). Cada colisão é um Area2D FILHO do osso => a hitbox acompanha a animação sozinha.
##
## Cada ataque tem 4 fases (como pedido):  PREPARAÇÃO (telegraph)  >  EXECUÇÃO  >  IMPACTO  >  RECUPERAÇÃO.
## Na recuperação os pontos fracos (mãos/pés) ficam vulneráveis: é a janela para o herói bater.

signal defeated
signal phase_changed(phase: int)

enum Attack { STOMP, KICK, CHEST_GEYSER, ERUPTION, PUNCHES }

@export var puppet: bool = false               ## true = só desenho (usado na cinemática de fundo): sem colisão nem IA

@export_group("Ritmo")
@export var idle_gap: float = 0.9              ## pausa entre ataques
@export var phase2_at: float = 0.5             ## fração de vida perdida que inicia a fase 2
@export var phase2_speed: float = 1.3          ## multiplicador de velocidade na fase 2
@export_group("Arena")
@export var arena_half_width: float = 2100.0   ## usado se o encontro não definir arena_left/right
@export_group("1 Pisada de sumô")
@export var stomp_windup: float = 1.7
@export var stomp_radius: float = 720.0        ## alcance horizontal do tremor (a partir do pé)
@export var stomp_recover: float = 1.9
@export_group("2 Chute")
@export var kick_windup: float = 1.0
@export var kick_columns: int = 3
@export var kick_first: float = 180.0          ## distância da 1ª coluna a partir do chefe
@export var kick_spacing: float = 190.0
@export var kick_recover: float = 1.2
@export_group("3 Gêiser do peito")
@export var geyser_rise_time: float = 1.3
@export var geyser_sweep_time: float = 5.0
@export var slick_time: float = 10.0
@export var slick_accel: float = 380.0         ## aceleração no chão escorregadio (normal = ground_accel do herói)
@export var geyser_recover: float = 1.6
@export_group("4 Erupção")
@export var eruption_windup: float = 1.3
@export var eruption_time: float = 4.6
@export var blade_count: int = 9
@export var eruption_recover: float = 1.6
@export_group("5 Socos")
@export var punch_count: int = 3
@export var fast_windup: float = 0.4
@export var slow_windup: float = 1.1
@export var fast_strike: float = 0.16
@export var slow_strike: float = 0.5
@export var punch_reach: float = 470.0         ## alcance do braço a partir do chefe (ele dá passos se o herói estiver longe)
@export var parry_push: float = 1300.0
@export var punch_recover: float = 1.3

# Comprimentos do braço (têm de bater com boss_golem.tscn): ombro->cotovelo e cotovelo->centro da mão.
const UPPER := 210.0
const FORE := 255.0

# ---- POSES: "osso": {propriedade: valor}. Rotação em graus; positivo = sentido horário (inclina para a frente). ----
const POSE_IDLE := {
	"Torso": {"rotation_degrees": 0.0}, "Head": {"rotation_degrees": 0.0},
	"ArmFront": {"rotation_degrees": 38.0}, "Forearm": {"rotation_degrees": -88.0},
	"ArmBack": {"rotation_degrees": 34.0}, "LegFront": {"rotation_degrees": 0.0}, "LegBack": {"rotation_degrees": 0.0},
	"Rig": {"scale:y": 1.0},
}
const POSE_STOMP_WIND := {   # perna levantada para a frente, tronco para trás, COTOVELO estendido (âncora do gancho)
	"Torso": {"rotation_degrees": -10.0}, "Head": {"rotation_degrees": -8.0},
	"ArmFront": {"rotation_degrees": -75.0}, "Forearm": {"rotation_degrees": 95.0},
	"ArmBack": {"rotation_degrees": 40.0}, "LegFront": {"rotation_degrees": -58.0}, "LegBack": {"rotation_degrees": 6.0},
	"Rig": {"scale:y": 1.05},
}
const POSE_STOMP_SLAM := {
	"Torso": {"rotation_degrees": 12.0}, "Head": {"rotation_degrees": 6.0},
	"ArmFront": {"rotation_degrees": 5.0}, "Forearm": {"rotation_degrees": -30.0},
	"ArmBack": {"rotation_degrees": 10.0}, "LegFront": {"rotation_degrees": 0.0}, "LegBack": {"rotation_degrees": -4.0},
	"Rig": {"scale:y": 0.96},
}
const POSE_KICK_BACK := {    # perna para trás (preparação do chute)
	"Torso": {"rotation_degrees": 9.0}, "Head": {"rotation_degrees": 5.0},
	"ArmFront": {"rotation_degrees": -35.0}, "Forearm": {"rotation_degrees": -40.0},
	"ArmBack": {"rotation_degrees": 50.0}, "LegFront": {"rotation_degrees": 44.0}, "LegBack": {"rotation_degrees": 0.0},
	"Rig": {"scale:y": 1.0},
}
const POSE_KICK_FWD := {
	"Torso": {"rotation_degrees": -12.0}, "Head": {"rotation_degrees": -6.0},
	"ArmFront": {"rotation_degrees": 40.0}, "Forearm": {"rotation_degrees": -60.0},
	"ArmBack": {"rotation_degrees": -20.0}, "LegFront": {"rotation_degrees": -64.0}, "LegBack": {"rotation_degrees": 4.0},
	"Rig": {"scale:y": 1.0},
}
const POSE_GEYSER := {       # tronco para trás, peito aberto; o Rig também cresce em y (veja _atk_geyser)
	"Torso": {"rotation_degrees": -16.0}, "Head": {"rotation_degrees": -14.0},
	"ArmFront": {"rotation_degrees": -20.0}, "Forearm": {"rotation_degrees": -30.0},
	"ArmBack": {"rotation_degrees": 10.0}, "LegFront": {"rotation_degrees": 4.0}, "LegBack": {"rotation_degrees": -4.0},
}
const POSE_ERUPT := {        # curvado para a frente: o bico do vulcão (costas) aponta para cima
	"Torso": {"rotation_degrees": 34.0}, "Head": {"rotation_degrees": 22.0},
	"ArmFront": {"rotation_degrees": 35.0}, "Forearm": {"rotation_degrees": -45.0},
	"ArmBack": {"rotation_degrees": 30.0}, "LegFront": {"rotation_degrees": 8.0}, "LegBack": {"rotation_degrees": -8.0},
	"Rig": {"scale:y": 0.97},
}
const POSE_PUNCH_LEAN := {   # base dos socos: tronco inclinado (aproxima o ombro do chão); braços via IK
	"Torso": {"rotation_degrees": 22.0}, "Head": {"rotation_degrees": 14.0},
	"ArmBack": {"rotation_degrees": 35.0}, "LegFront": {"rotation_degrees": 6.0}, "LegBack": {"rotation_degrees": -6.0},
	"Rig": {"scale:y": 1.0},
}
const POSE_DEAD := {
	"Torso": {"rotation_degrees": 62.0}, "Head": {"rotation_degrees": 30.0},
	"ArmFront": {"rotation_degrees": 70.0}, "Forearm": {"rotation_degrees": -10.0},
	"ArmBack": {"rotation_degrees": 60.0}, "LegFront": {"rotation_degrees": 20.0}, "LegBack": {"rotation_degrees": -16.0},
	"Rig": {"scale:y": 0.9},
}

var arena_left: float = NAN                    ## definidos pelo BossEncounter (limites da arena em x global)
var arena_right: float = NAN

var _hero: PlayerPlatformer
var _lock: ScreenLock
var _active: bool = false
var _dead: bool = false
var _speed: float = 1.0
var _phase: int = 1
var _damage_taken: int = 0
var _last_attack: int = -1
var _tween: Tween
var _face: float = 1.0
var _ik_on: bool = false
var _hand_target: Vector2 = Vector2.ZERO       # alvo da mão no espaço local do Rig
var _parry_window: bool = false
var _parried: bool = false
var _slicks: Array[Dictionary] = []            # {x0, x1, expire, node}
var _normal_accel: float = 0.0
var _head_base_y: float = 0.0
var _breath: float = 0.0

@onready var _health: HealthComponent = %Health
@onready var _hand_damage: BossRegion = %HandDamage
@onready var _hand_parry: BossRegion = %HandParry
@onready var _foot_damage: BossRegion = %FootDamage
@onready var _weak_spots: Array[Node] = [%HandWeak, %FootWeak]


func _ready() -> void:
	_head_base_y = %Head.position.y
	_apply_pose_now(POSE_IDLE)
	if puppet:
		for area: Node in find_children("*", "Area2D", true, false):
			(area as Area2D).monitoring = false
			(area as Area2D).monitorable = false
		set_physics_process(false)
		return
	_lock = get_tree().get_first_node_in_group(&"screen_lock") as ScreenLock
	_health.died.connect(_on_died)
	_health.damaged.connect(_on_damaged)
	_hand_damage.hero_hit.connect(func(_h: PlayerPlatformer, _r: BossRegion) -> void: _shake(14.0, 0.3))
	_set_weak(false)


## O encontro chama isto quando o chefe já pousou e o herói está livre.
func activate() -> void:
	if _active or _dead:
		return
	var hero := _get_hero()
	if hero != null:
		_normal_accel = hero.ground_accel
	if is_nan(arena_left):
		arena_left = global_position.x - arena_half_width
		arena_right = global_position.x + arena_half_width
	_active = true
	_run_loop()


func _process(delta: float) -> void:
	_breath += delta
	%Head.position.y = _head_base_y + sin(_breath * 1.7) * 3.0


func _physics_process(_delta: float) -> void:
	if _dead:
		return
	if _ik_on:
		_aim_arm(_hand_target)
	_update_slick()
	if _parry_window and not _parried:
		var hero := _get_hero()
		if hero != null and hero.has_sword and _hand_parry.hero_melee_overlaps(hero):
			_parried = true
			_on_parried(hero)


# ======================================================================================================
# 2) LOOP PRINCIPAL
# ======================================================================================================

func _run_loop() -> void:
	await _wait(1.0)
	while _active and not _dead:
		_face_hero()
		var attack := _pick_attack()
		_last_attack = attack
		match attack:
			Attack.STOMP: await _atk_stomp()
			Attack.KICK: await _atk_kick()
			Attack.CHEST_GEYSER: await _atk_geyser()
			Attack.ERUPTION: await _atk_eruption()
			Attack.PUNCHES: await _atk_punches()
		if _dead:
			return
		await _pose(POSE_IDLE, 0.6)
		await _wait(idle_gap)


## Escolha ponderada pela DISTÂNCIA ao herói; nunca repete o ataque anterior.
func _pick_attack() -> int:
	var hero := _get_hero()
	var dist := absf(hero.global_position.x - global_position.x) if hero != null else 600.0
	var w: Dictionary
	if dist < 450.0:
		w = {Attack.STOMP: 3, Attack.KICK: 3, Attack.PUNCHES: 3, Attack.CHEST_GEYSER: 1, Attack.ERUPTION: 1}
	elif dist < 900.0:
		w = {Attack.STOMP: 2, Attack.KICK: 1, Attack.PUNCHES: 3, Attack.CHEST_GEYSER: 2, Attack.ERUPTION: 2}
	else:
		w = {Attack.STOMP: 1, Attack.KICK: 0, Attack.PUNCHES: 2, Attack.CHEST_GEYSER: 3, Attack.ERUPTION: 3}
	w.erase(_last_attack)
	var total := 0
	for k in w:
		total += w[k]
	var roll := randi() % maxi(total, 1)
	for k in w:
		roll -= w[k]
		if roll < 0:
			return k
	return Attack.PUNCHES


# ======================================================================================================
# 1) PISADA DE SUMÔ — preparação: perna levantada + cotovelo oferecido ao gancho | impacto: tremor,
#    rachaduras; herói NO CHÃO e perto é engolido, comprimido (1 dano) e cuspido. CONTRA: gancho no cotovelo.
# ======================================================================================================

func _atk_stomp() -> void:
	await _pose(POSE_STOMP_WIND, stomp_windup * 0.45)
	if _dead:
		return
	%ElbowAnchor.add_to_group(&"hook_anchors")         # o gancho do herói só enxerga nós deste grupo
	await _wait(stomp_windup * 0.55)
	if _dead:
		return
	_foot_damage.active = true
	await _pose(POSE_STOMP_SLAM, 0.12)                 # EXECUÇÃO: a perna desce rápido
	%ElbowAnchor.remove_from_group(&"hook_anchors")
	_stomp_impact()                                    # IMPACTO
	await _wait(0.2)
	_foot_damage.active = false
	_set_weak(true, [%FootWeak])                       # RECUPERAÇÃO: pé plantado e vulnerável
	await _wait(stomp_recover)
	_set_weak(false)


func _stomp_impact() -> void:
	var foot_x: float = %FootTip.global_position.x
	_shake(36.0, 1.3)
	SandBurst.spawn(get_parent(), Vector2(foot_x, _ground_y()), 90, 100.0, 760.0, 1.7)
	_spawn_cracks(foot_x)
	var hero := _get_hero()
	if hero != null and hero.is_alive() and hero.is_on_floor() and not hero.is_anchored():
		if absf(hero.global_position.x - foot_x) <= stomp_radius:
			_swallow(hero)


## O chão engole o herói até a cabeça, comprime (1 dano) e o cospe de volta. (corrotina solta, não precisa await)
func _swallow(hero: PlayerPlatformer) -> void:
	hero.set_physics_process(false)
	hero.velocity = Vector2.ZERO
	var start_y := hero.global_position.y
	var cover := Polygon2D.new()                       # "máscara" de areia à frente do herói: parece que ele afunda
	cover.color = Color(0.7, 0.45, 0.22)
	cover.z_index = 8
	get_parent().add_child(cover)
	cover.global_position = Vector2.ZERO
	var gx := hero.global_position.x
	var gy := _ground_y()
	cover.polygon = PackedVector2Array([Vector2(gx - 80, gy - 3), Vector2(gx + 80, gy - 3), Vector2(gx + 80, gy + 220), Vector2(gx - 80, gy + 220)])
	var sink := create_tween()
	sink.tween_property(hero, "global_position:y", start_y + 80.0, 0.25)
	await sink.finished
	await get_tree().create_timer(0.55).timeout       # comprimido
	if hero.is_alive():
		hero.take_damage(1, true)
	_shake(16.0, 0.4)
	await get_tree().create_timer(0.2).timeout
	cover.queue_free()
	hero.global_position.y = start_y
	hero.set_physics_process(true)
	if hero.is_alive():
		hero.launch(1250.0)                            # cuspido de volta à tela
		hero.apply_push(-_face * 450.0)
	SandBurst.spawn(get_parent(), Vector2(gx, gy), 70, 60.0, 650.0, 1.3)


## Rachaduras no chão (puramente visuais): zigue-zague para os dois lados, somem em ~4 s.
func _spawn_cracks(x: float) -> void:
	var gy := _ground_y()
	for side in [-1.0, 1.0]:
		var line := Line2D.new()
		line.width = 13.0
		line.default_color = Color(0.2, 0.1, 0.06)
		line.z_index = 2
		get_parent().add_child(line)
		line.global_position = Vector2.ZERO            # pontos abaixo são GLOBAIS
		var pts := PackedVector2Array()
		var cx := x
		while absf(cx - x) < stomp_radius:
			pts.append(Vector2(cx, gy - 2.0 + randf_range(-9.0, 9.0)))
			cx += side * randf_range(45.0, 90.0)
		line.points = pts
		var fade := line.create_tween()
		fade.tween_interval(2.5)
		fade.tween_property(line, "modulate:a", 0.0, 1.5)
		fade.tween_callback(line.queue_free)


# ======================================================================================================
# 2) CHUTE — preparação: perna para trás (dica visual) | execução: perna varre | impacto: 3 colunas de areia
#    (130 px) correm para a frente. CONTRA: saltar antes.
# ======================================================================================================

func _atk_kick() -> void:
	await _step_toward(520.0)
	await _pose(POSE_KICK_BACK, kick_windup * 0.7)
	if _dead:
		return
	var glow := create_tween()                         # pé "acende": aviso extra
	glow.tween_property(%LegFront, "modulate", Color(1.7, 1.3, 0.7), kick_windup * 0.3)
	await _wait(kick_windup * 0.3)
	if _dead:
		return
	await _pose(POSE_KICK_FWD, 0.14)
	%LegFront.modulate = Color.WHITE
	_shake(14.0, 0.35)
	for i in kick_columns:
		var col := BossSandColumn.new()
		get_parent().add_child(col)
		col.global_position = Vector2(global_position.x + _face * (kick_first + i * kick_spacing), _ground_y())
		SandBurst.spawn(get_parent(), col.global_position, 18, 40.0, 320.0, 0.8)
		await _wait(0.09)
	await _wait(kick_recover)


# ======================================================================================================
# 3) GÊISER DO PEITO — a rachadura do peito aponta para o chão; o chefe se ERGUE e o jato varre a arena
#    inteira em direção ao herói. Chão atingido fica ESCORREGADIO por slick_time. CONTRA: afastar e saltar.
# ======================================================================================================

func _atk_geyser() -> void:
	await _pose(POSE_GEYSER, geyser_rise_time * 0.6)
	if _dead:
		return
	var rise := create_tween()
	rise.tween_property(%Rig, "scale:y", 1.2, geyser_rise_time)   # "começa a se erguer"
	await _wait(geyser_rise_time)
	if _dead:
		return
	var start_x := global_position.x + _face * 220.0
	var end_x := arena_right if _face > 0.0 else arena_left
	var jet := Line2D.new()
	jet.width = 46.0
	jet.default_color = Color(0.78, 0.55, 0.3, 0.95)
	jet.z_index = 6
	get_parent().add_child(jet)
	jet.global_position = Vector2.ZERO
	var core := Line2D.new()
	core.width = 20.0
	core.default_color = Color(0.98, 0.84, 0.56, 1.0)
	core.z_index = 7
	get_parent().add_child(core)
	core.global_position = Vector2.ZERO
	_sweep_prev_x = start_x
	_sweep_burst_cd = 0.0
	var sweep := create_tween()
	sweep.tween_method(_geyser_step.bind(jet, core, start_x, end_x), 0.0, 1.0, geyser_sweep_time / _speed)
	await sweep.finished
	jet.queue_free()
	core.queue_free()
	var settle := create_tween()
	settle.tween_property(%Rig, "scale:y", 1.0, 0.9)
	await _wait(geyser_recover)


var _sweep_prev_x: float = 0.0
var _sweep_burst_cd: float = 0.0


func _geyser_step(k: float, jet: Line2D, core: Line2D, start_x: float, end_x: float) -> void:
	if _dead:
		return
	var gy := _ground_y()
	var x := lerpf(start_x, end_x, k)
	var crack: Vector2 = %ChestCrack.global_position
	var impact := Vector2(x, gy)
	var mid := crack.lerp(impact, 0.5) + Vector2(0.0, -40.0 * sin(Time.get_ticks_msec() * 0.03))
	var pts := PackedVector2Array([crack, mid, impact])
	jet.points = pts
	core.points = pts
	_sweep_burst_cd -= get_physics_process_delta_time()
	if _sweep_burst_cd <= 0.0:
		_sweep_burst_cd = 0.07
		SandBurst.spawn(get_parent(), impact, 16, 80.0, 420.0, 0.9)
	if absf(x - _sweep_prev_x) >= 120.0:                # um trecho de piso escorregadio a cada 120 px varridos
		_add_slick(minf(_sweep_prev_x, x) - 20.0, maxf(_sweep_prev_x, x) + 20.0)
		_sweep_prev_x = x
	var hero := _get_hero()                             # o jato machuca se o herói estiver no ponto de impacto
	if hero != null and hero.is_alive() and not hero.is_anchored() and absf(hero.global_position.x - x) < 70.0 \
			and hero.is_on_floor():
		if hero.take_damage(1):
			hero.launch(600.0)


func _add_slick(x0: float, x1: float) -> void:
	var poly := Polygon2D.new()
	poly.color = Color(1.0, 0.9, 0.65, 0.4)
	poly.z_index = 3
	get_parent().add_child(poly)
	poly.global_position = Vector2.ZERO
	var gy := _ground_y()
	poly.polygon = PackedVector2Array([Vector2(x0, gy - 5), Vector2(x1, gy - 5), Vector2(x1, gy + 3), Vector2(x0, gy + 3)])
	_slicks.append({"x0": x0, "x1": x1, "expire": _now() + slick_time, "node": poly})


## Troca a aceleração do herói no chão conforme ele esteja (ou não) sobre um trecho escorregadio.
func _update_slick() -> void:
	if _slicks.is_empty():
		return
	var hero := _get_hero()
	var now := _now()
	var on_slick := false
	for i in range(_slicks.size() - 1, -1, -1):
		var s: Dictionary = _slicks[i]
		if now >= s["expire"]:
			(s["node"] as Node).queue_free()
			_slicks.remove_at(i)
		elif hero != null and hero.global_position.x >= s["x0"] and hero.global_position.x <= s["x1"]:
			on_slick = true
	if hero != null:
		hero.ground_accel = slick_accel if on_slick else _normal_accel


# ======================================================================================================
# 4) ERUPÇÃO — o chefe se curva; o bico do vulcão ejeta areia: uma cortina escura DESCE pela tela (pouca
#    visibilidade) e lâminas de areia caem (aviso no chão, depois queda rápida). CONTRA: olhar os avisos.
# ======================================================================================================

func _atk_eruption() -> void:
	await _pose(POSE_ERUPT, eruption_windup)
	if _dead:
		return
	_shake(10.0, eruption_time)
	var curtain := _make_curtain()
	var t := 0.0
	var next_blade := 0.0
	var spawned := 0
	var total := eruption_time / _speed
	var blade_gap := total / float(maxi(blade_count, 1))
	while t < total and not _dead:
		await get_tree().physics_frame
		var d := get_physics_process_delta_time()
		t += d
		if int(t * 10.0) != int((t - d) * 10.0):          # ~10 jatos de areia por segundo saindo do bico
			SandBurst.spawn(get_parent(), %VolcanoTip.global_position, 14, 25.0, 950.0, 1.2)
		if t >= next_blade and spawned < blade_count:
			spawned += 1
			next_blade += blade_gap
			_spawn_blade()
	var fade := create_tween()
	fade.tween_property(curtain.get_child(0), "modulate:a", 0.0, 1.4)
	fade.tween_callback(curtain.queue_free)
	await _wait(eruption_recover)


func _spawn_blade() -> void:
	var blade := BossSandBlade.new()
	var cam := _lock.get_screen_center_position() if _lock != null else global_position
	var half := get_viewport().get_visible_rect().size / (_lock.zoom if _lock != null else Vector2.ONE) / 2.0
	var hero := _get_hero()
	var x := randf_range(cam.x - half.x * 0.9, cam.x + half.x * 0.9)
	if hero != null and randf() < 0.5:
		x = hero.global_position.x + randf_range(-320.0, 320.0)        # metade cai perto do herói
	blade.ground_y = _ground_y()
	blade.top_y = cam.y - half.y - 300.0
	get_parent().add_child(blade)
	blade.global_position.x = x


func _make_curtain() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 60
	var grad := Gradient.new()
	grad.set_color(0, Color(0.5, 0.28, 0.1, 0.93))
	grad.set_color(1, Color(0.72, 0.44, 0.17, 0.0))
	grad.add_point(0.7, Color(0.6, 0.35, 0.13, 0.78))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.fill_from = Vector2(0.0, 0.0)
	tex.fill_to = Vector2(0.0, 1.0)
	tex.width = 8
	tex.height = 256
	var rect := TextureRect.new()
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := get_viewport().get_visible_rect().size
	rect.position = Vector2(0.0, -vp.y * 0.15)
	rect.size = Vector2(vp.x, 0.0)
	layer.add_child(rect)
	get_parent().add_child(layer)
	var down := create_tween()                          # a areia "preenche a tela descendo"
	down.tween_property(rect, "size:y", vp.y * 1.35, 2.0)
	return layer


# ======================================================================================================
# 5) SOCOS — sequência alternando RÁPIDO / LENTO. A mão segue o alvo por cinemática inversa (_aim_arm).
#    O ALVO É TRAVADO antes do golpe: no lento sobra tempo de correr para trás e saltar. Se a ESPADA bate na
#    mão (região PARRY) durante a descida: sem dano, herói é arremessado e a mão fica atordoada (vulnerável).
# ======================================================================================================

func _atk_punches() -> void:
	await _step_toward(punch_reach - 80.0)
	await _pose(POSE_PUNCH_LEAN, 0.35)
	if _dead:
		return
	_ik_on = true
	_hand_target = %Rig.to_local(%Hand.global_position)
	_parried = false
	for i in punch_count:
		if _dead or _parried:
			break
		_face_hero()
		var fast := i % 2 == 0
		var shoulder := _shoulder_local()
		await _move_hand(shoulder + Vector2(-60.0, -250.0), 0.22)       # PREPARAÇÃO: punho para cima
		await _wait((fast_windup if fast else slow_windup) * (1.0 if fast else 0.55))
		var target := _punch_target()                                  # alvo TRAVADO aqui
		if not fast:
			await _wait(slow_windup * 0.45)                            # herói ainda pode fugir
		_hand_damage.active = true                                     # EXECUÇÃO: descida
		_parry_window = true
		await _move_hand(target, fast_strike if fast else slow_strike)
		_parry_window = false
		_hand_damage.active = false
		if not _parried and not _dead:
			_punch_impact(target)                                      # IMPACTO
			await _wait(0.3)
	_ik_on = false
	_set_weak(true, [%HandWeak])                                       # RECUPERAÇÃO: punho enterrado = vulnerável
	await _wait(punch_recover * (1.4 if _parried else 1.0))
	_set_weak(false)


func _punch_target() -> Vector2:
	var hero := _get_hero()
	var gp := Vector2(hero.global_position.x if hero != null else global_position.x + _face * 300.0, _ground_y() - 45.0)
	var local: Vector2 = %Rig.to_local(gp)
	local.x = clampf(local.x, 160.0, punch_reach)
	return local


func _punch_impact(local_target: Vector2) -> void:
	var gp: Vector2 = %Rig.to_global(local_target)
	_shake(20.0, 0.45)
	SandBurst.spawn(get_parent(), Vector2(gp.x, _ground_y()), 55, 80.0, 560.0, 1.3)


func _on_parried(hero: PlayerPlatformer) -> void:
	_hand_damage.active = false
	hero.apply_push(-_face * parry_push)                # a força do golpe ainda arremessa o herói para trás
	hero.velocity.y = -380.0
	_shake(12.0, 0.3)
	SandBurst.spawn(get_parent(), _hand_parry.world_center(), 30, 120.0, 520.0, 1.0)
	EventBus.toast_requested.emit("Defendeu! A mão ficou atordoada.")


## Move a mão (alvo do IK) de onde está até `to` em `time` s, quadro a quadro. Para se houve defesa/morte.
func _move_hand(to: Vector2, time: float) -> void:
	var from := _hand_target
	var d := maxf(time / _speed, 0.02)
	var t := 0.0
	while t < d and not _dead and not _parried:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		_hand_target = from.lerp(to, smoothstep(0.0, 1.0, t / d))
	if not _parried and not _dead:
		_hand_target = to


func _shoulder_local() -> Vector2:
	return %Rig.to_local(%ArmFront.global_position)


## CINEMÁTICA INVERSA de 2 ossos (lei dos cossenos). Gira ArmFront e Forearm para a mão chegar em `target`
## (espaço local do Rig). Rotação 0 = braço pendurado (apontando +y). Cotovelo dobra para trás/cima.
func _aim_arm(target: Vector2) -> void:
	var to := target - _shoulder_local()
	var dist := clampf(to.length(), absf(UPPER - FORE) + 4.0, UPPER + FORE - 4.0)
	var theta := atan2(-to.x, to.y)                                    # ângulo da direção do alvo (0 = para baixo)
	var a1 := acos(clampf((UPPER * UPPER + dist * dist - FORE * FORE) / (2.0 * UPPER * dist), -1.0, 1.0))
	var a2 := acos(clampf((UPPER * UPPER + FORE * FORE - dist * dist) / (2.0 * UPPER * FORE), -1.0, 1.0))
	%ArmFront.rotation = theta + a1 - %Torso.rotation                  # subtrai o tronco: rotação é relativa ao pai
	%Forearm.rotation = -(PI - a2)


## Dá passos (desliza em x) até ficar a `desired` px do herói; limitado à arena. Provisório (sem animação de perna).
func _step_toward(desired: float) -> void:
	var hero := _get_hero()
	if hero == null:
		return
	_face_hero()
	var gap := absf(hero.global_position.x - global_position.x) - desired
	if gap <= 20.0:
		return
	var tx := clampf(global_position.x + _face * gap, arena_left + 300.0, arena_right - 300.0)
	var move := create_tween()
	move.tween_property(self, "global_position:x", tx, absf(tx - global_position.x) / 520.0 / _speed)
	await move.finished


# ======================================================================================================
# 5) VULNERABILIDADE, DANO E MORTE
# ======================================================================================================

## Liga/desliga os pontos fracos (nós Hurtbox). `only` = subconjunto a ligar; os demais ficam desligados.
func _set_weak(on: bool, only: Array = []) -> void:
	for spot in _weak_spots:
		spot.set("enabled", on and (only.is_empty() or spot in only))


func _on_damaged(amount: int) -> void:
	_damage_taken += amount
	%Rig.modulate = Color(1.7, 1.4, 1.4)
	create_tween().tween_property(%Rig, "modulate", Color.WHITE, 0.15)
	if _phase == 1 and _damage_taken >= int(_health.max_health * phase2_at):
		_phase = 2
		_speed = phase2_speed
		phase_changed.emit(2)
		_shake(30.0, 1.0)
		EventBus.toast_requested.emit("O Golem se enfurece!")


func _on_died() -> void:
	if _dead:
		return
	_dead = true
	_active = false
	_ik_on = false
	_set_weak(false)
	%ElbowAnchor.remove_from_group(&"hook_anchors")
	for region: BossRegion in [_hand_damage, _foot_damage]:
		region.active = false
	_restore_hero()
	for s in _slicks:
		(s["node"] as Node).queue_free()
	_slicks.clear()
	_tween = null
	_shake(40.0, 3.0)
	for i in 14:                                        # desmorona em areia
		SandBurst.spawn(get_parent(), global_position + Vector2(randf_range(-200.0, 200.0), randf_range(-420.0, -40.0)), 40, 120.0, 520.0, 1.6)
	var fall := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for bone_name: String in POSE_DEAD:
		var bone := _bone(bone_name)
		for prop: String in POSE_DEAD[bone_name]:
			fall.tween_property(bone, prop, POSE_DEAD[bone_name][prop], 2.2)
	fall.tween_property(%Rig, "modulate:a", 0.0, 2.6)
	await fall.finished
	defeated.emit()


func _restore_hero() -> void:
	var hero := _get_hero()
	if hero != null and _normal_accel > 0.0:
		hero.ground_accel = _normal_accel


# ======================================================================================================
# UTILIDADES
# ======================================================================================================

func _get_hero() -> PlayerPlatformer:
	if _hero == null or not is_instance_valid(_hero):
		_hero = get_tree().get_first_node_in_group(&"hero") as PlayerPlatformer
	return _hero


func _face_hero() -> void:
	var hero := _get_hero()
	if hero == null:
		return
	var dx := hero.global_position.x - global_position.x
	_face = signf(dx) if absf(dx) > 8.0 else _face
	%Rig.scale.x = _face


func _ground_y() -> float:
	return global_position.y


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _shake(amount: float, duration: float) -> void:
	if _lock != null:
		_lock.shake(amount, duration)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds / _speed).timeout


func _bone(bone_name: String) -> Node:
	return %Rig if bone_name == "Rig" else find_child(bone_name, true, false)


func _apply_pose_now(pose: Dictionary) -> void:
	for bone_name: String in pose:
		var bone := _bone(bone_name)
		if bone == null:
			continue
		for prop: String in pose[bone_name]:
			bone.set_indexed(prop, pose[bone_name][prop])


## Anima os ossos até a pose em `duration` s e ESPERA terminar. Uma pose = dicionário osso -> propriedades.
func _pose(pose: Dictionary, duration: float) -> void:
	if _dead:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var d := maxf(duration / _speed, 0.02)
	for bone_name: String in pose:
		var bone := _bone(bone_name)
		if bone == null:
			continue
		for prop: String in pose[bone_name]:
			_tween.tween_property(bone, prop, pose[bone_name][prop], d)
	await _tween.finished
