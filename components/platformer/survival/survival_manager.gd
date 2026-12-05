class_name SurvivalManager
extends Node
## Mecânicas de sobrevivência de Marte. Filho do herói. Números em SurvivalRules.
##
##  I   FRIO:    só durante tempestade. Parado por 30 s = congela. Mover-se ou agachar esquenta.
##  II  TRAJE:   15 s seguidos tocando o chão = traje rompe (morte). Ficar no ar zera.
##  III AGACHAR: de tempos em tempos a tela azula; agache 5 s (soma) para resolver.
##              Sem agachar em 20 s, perde 1 de vida por segundo.
##  IV  SUFOCAR: nuvens de CO2 chamam suffocate(); 8 s acumulados = morte.

signal ground_time_changed(value: float, limit: float)
signal cold_changed(value: float, limit: float, active: bool)
signal crouch_alert_changed(active: bool, progress: float, required: float)
signal suffocation_changed(value: float, limit: float)

@export var rules: SurvivalRules
@export var breach_smoke: PackedScene      # fumaça vermelha ao romper o traje

var storm_active: bool = false             # ligado/desligado pelo StormController
var ground_time: float = 0.0
var cold_time: float = 0.0
var suffocation: float = 0.0
var crouch_alert: bool = false
var crouch_progress: float = 0.0

var _hero: PlayerPlatformer
var _air_time: float = 0.0
var _alert_wait: float = 0.0
var _grace_left: float = 0.0
var _penalty_tick: float = 0.0
var _last_suffocate_msec: int = -100000


func _ready() -> void:
	_hero = get_parent() as PlayerPlatformer
	if rules == null:
		rules = SurvivalRules.new()
	_alert_wait = rules.crouch_interval


## Chamado pelas nuvens de CO2 a cada quadro em que o herói está dentro.
func suffocate(delta: float) -> void:
	suffocation += delta
	_last_suffocate_msec = Time.get_ticks_msec()


func _physics_process(delta: float) -> void:
	if _hero == null or not _hero.is_alive():
		return
	_update_suit(delta)
	_update_cold(delta)
	_update_crouch_alert(delta)
	_update_suffocation(delta)


# ---------------------------------------------------------------- II traje
func _update_suit(delta: float) -> void:
	if _hero.is_on_floor():
		ground_time += delta
		_air_time = 0.0
	else:
		_air_time += delta
		if _air_time >= rules.suit_air_reset_time:
			ground_time = 0.0
	ground_time_changed.emit(ground_time, rules.suit_ground_limit)
	if ground_time >= rules.suit_ground_limit:
		_spawn_smoke()
		_hero.die_from("TRAJE ROMPIDO")


func _spawn_smoke() -> void:
	if breach_smoke == null:
		return
	var smoke := breach_smoke.instantiate() as Node2D
	get_tree().current_scene.add_child(smoke)
	smoke.global_position = _hero.global_position


# ---------------------------------------------------------------- I frio
func _update_cold(delta: float) -> void:
	if storm_active:
		if _hero.crouching:
			cold_time = maxf(0.0, cold_time - delta * 6.0)       # agachar anula o frio
		elif _hero.is_standing_still():
			cold_time += delta
		else:
			cold_time = maxf(0.0, cold_time - delta * rules.cold_recover_rate)
	else:
		cold_time = maxf(0.0, cold_time - delta * 6.0)
	cold_changed.emit(cold_time, rules.freeze_time, storm_active)
	if cold_time >= rules.freeze_time:
		_hero.die_from("CONGELOU")


# ---------------------------------------------------------------- III agachar
func _update_crouch_alert(delta: float) -> void:
	if not crouch_alert:
		_alert_wait -= delta
		if _alert_wait <= 0.0:
			crouch_alert = true
			crouch_progress = 0.0
			_grace_left = rules.crouch_grace
			_penalty_tick = 0.0
	elif _hero.crouching:
		crouch_progress += delta
		if crouch_progress >= rules.crouch_required:
			crouch_alert = false
			_alert_wait = rules.crouch_interval
	else:
		_grace_left -= delta
		if _grace_left <= 0.0:
			_penalty_tick += delta
			if _penalty_tick >= 1.0:
				_penalty_tick -= 1.0
				_hero.take_damage(1, true)
	crouch_alert_changed.emit(crouch_alert, crouch_progress, rules.crouch_required)


# ---------------------------------------------------------------- IV sufocar
func _update_suffocation(delta: float) -> void:
	if Time.get_ticks_msec() - _last_suffocate_msec > 120:
		suffocation = maxf(0.0, suffocation - delta * rules.suffocation_recover_rate)
	suffocation_changed.emit(suffocation, rules.suffocation_limit)
	if suffocation >= rules.suffocation_limit:
		_hero.die_from("SUFOCOU")
