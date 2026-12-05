class_name MarsBaseLevel
extends LevelBase
## Base das fases de MARTE: herói (o mesmo PlayerPlatformer dos outros planetas, com a física de Marte)
## + câmera presa ao piso (ScreenLock) + HUD padrão + overlays + pausa.
## Contrato da LevelBase: complete_level() ao vencer, fail_level() ao perder.
##
## COMO USAR: crie uma cena HERDADA desta, acrescente terreno, FloorZones, KillZones e um
## Marker2D chamado "HeroStart". Para terminar a fase, ligue algo a _on_exit_activated().
##
## LEMBRETE PARA A ARTISTA: a PAREDE TRINCADA que esconde o gancho precisa de um desenho
## que sugira onde jogar a lança (rachadura/marca).

@onready var _hero: PlayerPlatformer = $PlayerPlatformer
@onready var _lock: ScreenLock = $ScreenLock
@onready var _hud: PlatformerHud = $Hud
@onready var _overlays: ScreenOverlays = $ScreenOverlays

var _cold_ratio: float = 0.0
var _crouch_alert: bool = false
var _finished: bool = false


func _ready() -> void:
	super()
	var start := get_node_or_null(^"HeroStart") as Marker2D
	if start != null:
		_hero.global_position = start.global_position
	_hero.camera.enabled = false          # em Marte quem filma é a ScreenLock (presa ao piso)
	_lock.make_current()
	_lock.snap_to_target()
	_hud.bind_hero(_hero)
	_hero.died.connect(_on_hero_died)
	_hero.health.damaged.connect(_on_hero_damaged)
	if _hero.survival != null:
		_hero.survival.cold_changed.connect(_on_cold_changed)
		_hero.survival.crouch_alert_changed.connect(_on_crouch_alert_changed)


func _on_hero_damaged(_amount: int) -> void:
	_lock.shake(12.0, 0.25)


func _on_cold_changed(value: float, limit: float, active: bool) -> void:
	_cold_ratio = value / limit if active else 0.0
	_refresh_cold_tint()


func _on_crouch_alert_changed(active: bool, _progress: float, _required: float) -> void:
	_crouch_alert = active
	_refresh_cold_tint()


## Azulado = frio ou aviso de "agache" (diferença de temperatura cabeça-pés).
func _refresh_cold_tint() -> void:
	_overlays.set_cold(maxf(_cold_ratio, 0.55 if _crouch_alert else 0.0))


func _on_hero_died() -> void:
	if _finished:
		return
	_finished = true
	_hud.show_banner(_hero.death_reason, 1.2)
	await get_tree().create_timer(1.8).timeout
	fail_level()      # SceneManager: "FIM DE JOGO"; ENTER recarrega esta fase


## Chamado quando o herói sai da caverna com todos os bichos mortos: clareia até o branco e acaba.
func _on_exit_activated() -> void:
	if _finished:
		return
	_finished = true
	_hero.set_physics_process(false)
	if _hero.survival != null:
		_hero.survival.set_physics_process(false)
	_overlays.fade_to_white(4.0)
	await get_tree().create_timer(4.5).timeout
	complete_level()
