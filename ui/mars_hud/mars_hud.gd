class_name MarsHud
extends CanvasLayer
## Interface das fases de plataforma: vida + contadores de sobrevivência + avisos.
## Só MOSTRA valores (vêm do herói e do SurvivalManager); não tem regra de jogo.
##
## Linhas (cada uma = ícone provisório + texto + barra). A artista troca os ícones (ColorRect)
## por TextureRect: Icon* nos nós SuitRow, ColdRow, CrouchRow, GasRow.

@onready var _health_bar: ProgressBar = %HealthBar
@onready var _health_label: Label = %HealthLabel
@onready var _suit_label: Label = %SuitLabel
@onready var _suit_bar: ProgressBar = %SuitBar
@onready var _cold_row: Control = %ColdRow
@onready var _cold_label: Label = %ColdLabel
@onready var _cold_bar: ProgressBar = %ColdBar
@onready var _crouch_row: Control = %CrouchRow
@onready var _crouch_label: Label = %CrouchLabel
@onready var _crouch_bar: ProgressBar = %CrouchBar
@onready var _gas_row: Control = %GasRow
@onready var _gas_label: Label = %GasLabel
@onready var _gas_bar: ProgressBar = %GasBar
@onready var _toast: Label = %ToastLabel
@onready var _banner: Control = %Banner
@onready var _banner_label: Label = %BannerLabel

var _bar_tween: Tween
var _toast_left: float = 0.0


func _ready() -> void:
	_toast.text = ""
	_banner.visible = false
	_cold_row.visible = false
	_crouch_row.visible = false
	_gas_row.visible = false


func _process(delta: float) -> void:
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0:
			_toast.text = ""


## Liga o HUD ao herói (vida) e ao SurvivalManager (contadores).
func bind_hero(hero: PlayerMars) -> void:
	hero.health.health_changed.connect(_on_health_changed)
	hero.survival.ground_time_changed.connect(_on_ground_time)
	hero.survival.cold_changed.connect(_on_cold)
	hero.survival.crouch_alert_changed.connect(_on_crouch_alert)
	hero.survival.suffocation_changed.connect(_on_suffocation)
	EventBus.toast_requested.connect(toast)
	_on_health_changed(hero.health.current, hero.health.max_health)


func toast(text: String) -> void:
	_toast.text = text
	_toast_left = 3.0


func show_banner(text: String) -> void:
	_banner_label.text = text
	_banner.visible = true


# ------------------------------------------------------------ atualizações
func _on_health_changed(current: int, maximum: int) -> void:
	_health_bar.max_value = maximum
	_health_label.text = "VIDA %d/%d" % [current, maximum]
	if _bar_tween != null:
		_bar_tween.kill()
	_bar_tween = create_tween()
	_bar_tween.tween_property(_health_bar, "value", float(current), 0.25)


func _on_ground_time(value: float, limit: float) -> void:
	_set_bar(_suit_bar, value, limit)
	_suit_label.text = "TRAJE  no chão %d/%d s  (pule para aliviar)" % [int(value), int(limit)]


func _on_cold(value: float, limit: float, active: bool) -> void:
	_cold_row.visible = active
	_set_bar(_cold_bar, value, limit)
	_cold_label.text = "FRIO  congela em %d s  (mova-se ou agache)" % ceili(limit - value)


func _on_crouch_alert(active: bool, progress: float, required: float) -> void:
	_crouch_row.visible = active
	_crouch_bar.max_value = required
	_crouch_bar.value = progress
	_crouch_label.text = "TEMPERATURA  AGACHE (S)  %.1f/%d s" % [progress, int(required)]


func _on_suffocation(value: float, limit: float) -> void:
	_gas_row.visible = value > 0.05
	_set_bar(_gas_bar, value, limit)
	_gas_label.text = "SUFOCANDO  %.1f/%d s  (mate a nuvem ou saia)" % [value, int(limit)]


## Preenche a barra e a tinge de verde (vazio) a vermelho (cheio).
func _set_bar(bar: ProgressBar, value: float, limit: float) -> void:
	bar.max_value = limit
	bar.value = value
	bar.modulate = Color(0.4, 0.9, 0.5).lerp(Color(1.0, 0.3, 0.25), clampf(value / limit, 0.0, 1.0))
