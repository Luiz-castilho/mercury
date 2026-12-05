class_name HeroSpecials
extends Node2D
## Os 3 ataques especiais do astronauta (todos com tempo de recarga):
##  Q  PULSO ELETROMAGNÉTICO (atordoamento): descarga em área ao redor; atordoa e fere inimigos. Interrompe o MAGNAR por um tempo.
##  F  ESCUDO DE PLASMA (defesa): barreira que bloqueia magma, projéteis e golpes. Se ativado NO MOMENTO do impacto (parry), reflete dano.
##  C  CANHÃO DE ENERGIA (ataque): projétil de plasma potente; dano em dobro no núcleo exposto do MAGNAR.

const SFX_PULSE: AudioStream = preload("res://assets/audio/sfx/pulse.wav")
const SFX_SHIELD: AudioStream = preload("res://assets/audio/sfx/shield.wav")
const SFX_PARRY: AudioStream = preload("res://assets/audio/sfx/parry.wav")
const SFX_CANNON: AudioStream = preload("res://assets/audio/sfx/cannon.wav")

@export var pulse_cooldown: float = 7.0
@export var pulse_radius: float = 340.0
@export var pulse_stun: float = 2.2
@export var pulse_damage: int = 2
@export var shield_cooldown: float = 6.0
@export var shield_duration: float = 2.4
@export var parry_window: float = 0.28          ## primeiros segundos do escudo em que bloquear = reflexo
@export var reflect_damage: int = 4
@export var cannon_cooldown: float = 9.0
@export var cannon_charge: float = 0.2
@export var cannon_damage: int = 8

var pulse_left: float = 0.0
var shield_cd_left: float = 0.0
var cannon_left: float = 0.0
var shield_time: float = 0.0                    ## > 0 = escudo ligado
var shield_age: float = 0.0

var _hero: PlayerPlatformer
var _pulse_t: float = -1.0
var _parry_flash: float = 0.0
var _charge_left: float = 0.0
var _players: Dictionary = {}


func _ready() -> void:
	_hero = get_parent() as PlayerPlatformer
	z_index = 5
	for key in [&"pulse", &"shield", &"parry", &"cannon"]:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players[key] = p
	(_players[&"pulse"] as AudioStreamPlayer).stream = SFX_PULSE
	(_players[&"shield"] as AudioStreamPlayer).stream = SFX_SHIELD
	(_players[&"parry"] as AudioStreamPlayer).stream = SFX_PARRY
	(_players[&"cannon"] as AudioStreamPlayer).stream = SFX_CANNON


## 0 = pronto, 1 = recém usado (para o HUD). index: 0 pulso, 1 escudo, 2 canhão.
func cooldown_fraction(index: int) -> float:
	match index:
		0: return clampf(pulse_left / pulse_cooldown, 0.0, 1.0)
		1: return clampf(shield_cd_left / shield_cooldown, 0.0, 1.0)
		_: return clampf(cannon_left / cannon_cooldown, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	pulse_left = maxf(0.0, pulse_left - delta)
	shield_cd_left = maxf(0.0, shield_cd_left - delta)
	cannon_left = maxf(0.0, cannon_left - delta)
	if shield_time > 0.0:
		shield_time -= delta
		shield_age += delta
	_parry_flash = maxf(0.0, _parry_flash - delta)
	if _pulse_t >= 0.0:
		_pulse_t += delta
		if _pulse_t > 0.5:
			_pulse_t = -1.0
	if _charge_left > 0.0:
		_charge_left -= delta
		if _charge_left <= 0.0:
			_fire_cannon()
	queue_redraw()
	if _hero == null or not _hero.is_physics_processing() or _hero.is_stunned():
		return                                    # durante cenas, sem especiais
	if Input.is_action_just_pressed(&"special_pulse") and pulse_left <= 0.0 and GameState.has_ability(&"pulse"):
		_do_pulse()
	if Input.is_action_just_pressed(&"special_shield") and shield_cd_left <= 0.0 and GameState.has_ability(&"shield"):
		_do_shield()
	if Input.is_action_just_pressed(&"special_cannon") and cannon_left <= 0.0 and GameState.has_ability(&"cannon"):
		cannon_left = cannon_cooldown
		_charge_left = cannon_charge


# ----------------------------------------------------------------- pulso
func _do_pulse() -> void:
	pulse_left = pulse_cooldown
	_pulse_t = 0.0
	_play(&"pulse")
	_hero.shake(7.0, 0.25)
	var hit: Array = []
	for group in [&"stunnable", &"enemies", &"enemy"]:      # Vênus, Marte, Mercúrio
		for node in get_tree().get_nodes_in_group(group):
			var n := node as Node2D
			if n == null or n in hit or n.global_position.distance_to(_hero.global_position) > pulse_radius:
				continue
			hit.append(n)
			if n.has_method("stun"):
				n.call("stun", pulse_stun)
			Damage.deal(Damage.resolve(n, false), pulse_damage, _hero.global_position)


# ----------------------------------------------------------------- escudo
func _do_shield() -> void:
	shield_cd_left = shield_cooldown
	shield_time = shield_duration
	shield_age = 0.0
	_play(&"shield")


## Chamado pelo herói antes de levar dano. Retorna true se o escudo bloqueou o golpe.
func absorb(_amount: int, _from_x: float) -> bool:
	if shield_time <= 0.0:
		return false
	if shield_age <= parry_window:                # parry: reflete parte do dano no inimigo mais próximo
		_parry_flash = 0.35
		_play(&"parry")
		_hero.shake(8.0, 0.2)
		var best: Node2D = null
		var best_d := 900.0
		for node in get_tree().get_nodes_in_group(&"stunnable"):
			var n := node as Node2D
			if n != null and n.global_position.distance_to(_hero.global_position) < best_d:
				best_d = n.global_position.distance_to(_hero.global_position)
				best = n
		if best != null:
			var hb := best.get("hurtbox") as Hurtbox
			if hb != null:
				hb.receive_hit(reflect_damage)
	return true


# ----------------------------------------------------------------- canhão
func _fire_cannon() -> void:
	_play(&"cannon")
	var from := _hero.global_position + Vector2(_hero.facing * 70.0, -10.0)
	var holder := get_tree().get_first_node_in_group(&"projectile_container")
	PlasmaShot.fire(holder if holder != null else get_tree().current_scene, from, _hero.facing, cannon_damage)
	_hero.shake(6.0, 0.15)


func _play(key: StringName) -> void:
	(_players[key] as AudioStreamPlayer).play()


# ----------------------------------------------------------------- visual
func _draw() -> void:
	if shield_time > 0.0:
		var a := 0.30 + 0.15 * sin(shield_age * 14.0)
		if shield_time < 0.6:
			a *= shield_time / 0.6
		var pts := PackedVector2Array()
		for i in 6:
			pts.append(Vector2(cos(TAU * i / 6.0 + PI / 6.0), sin(TAU * i / 6.0 + PI / 6.0)) * 92.0)
		draw_circle(Vector2.ZERO, 90.0, Color(0.3, 0.75, 1.0, a * 0.55))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.6, 0.95, 1.0, a + 0.3), 4.0)
		draw_arc(Vector2.ZERO, 90.0, 0.0, TAU, 40, Color(0.8, 1.0, 1.0, a + 0.2), 3.0)
	if _parry_flash > 0.0:
		draw_circle(Vector2.ZERO, 120.0 * (1.5 - _parry_flash), Color(1.0, 1.0, 1.0, _parry_flash))
	if _pulse_t >= 0.0:
		var k := _pulse_t / 0.5
		draw_arc(Vector2.ZERO, 40.0 + pulse_radius * k, 0.0, TAU, 64, Color(0.5, 0.9, 1.0, 1.0 - k), 8.0)
		draw_arc(Vector2.ZERO, 20.0 + pulse_radius * k * 0.8, 0.0, TAU, 64, Color(1.0, 1.0, 1.0, (1.0 - k) * 0.8), 4.0)
	if _charge_left > 0.0 and _hero != null:
		var c := Vector2(_hero.facing * 70.0, -10.0)
		var r := 12.0 + 30.0 * (1.0 - _charge_left / cannon_charge)
		draw_circle(c, r, Color(0.4, 0.85, 1.0, 0.6))
		draw_circle(c, r * 0.5, Color.WHITE)
