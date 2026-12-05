class_name PlatformerHud
extends CanvasLayer
## HUD das fases de plataforma dos TRÊS planetas: vida e munição (StatusBars), poderes Q/F/C, recursos,
## banners e avisos curtos (EventBus.toast_requested). Tudo é criado por código; nenhuma cena extra.
## Ligue ao herói com bind_hero(herói).
## Marte: enquanto o HUD do traje não chega, uma linha de texto PROVISÓRIA mostra os contadores de sobrevivência.

var _bars: StatusBars
var _label: Label
var _banner: Label
var _laser: WeaponComponent
var _specials: HeroSpecials
var _ab: Control
var _hint: Label
var _boss_bar: Control
var _boss_name: String = ""
var _boss_hp: int = 1
var _boss_max: int = 1
var _toast: Label
var _toast_left: float = 0.0
var _survival_label: Label
var _survival_lines: Dictionary = {}


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS          # os botões continuam clicáveis com o jogo pausado
	_bars = StatusBars.new()
	_bars.position = Vector2(40, 28)
	add_child(_bars)
	add_child(GameButtons.new())
	_ab = Control.new()
	_ab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ab.draw.connect(_draw_abilities)
	add_child(_ab)

	_label = Label.new()
	_label.position = Vector2(48, 200)
	_label.add_theme_font_size_override(&"font_size", 34)
	_label.add_theme_color_override(&"font_color", Color(0.6, 1.0, 0.8))
	_label.add_theme_color_override(&"font_outline_color", Color(0.02, 0.05, 0.05))
	_label.add_theme_constant_override(&"outline_size", 8)
	add_child(_label)

	_hint = Label.new()
	_hint.text = "A/D mover   ESPAÇO pular   S agachar   SHIFT dash   J laser   K golpe   I/U lança   E gancho   Q pulso   F escudo   C canhão"
	_hint.position = Vector2(40, 1030)
	_hint.add_theme_font_size_override(&"font_size", 24)
	_hint.add_theme_color_override(&"font_color", Color(1, 1, 1, 0.55))
	_hint.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.8))
	_hint.add_theme_constant_override(&"outline_size", 6)
	add_child(_hint)

	_banner = Label.new()
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_banner.position = Vector2(0, 220)
	_banner.custom_minimum_size = Vector2(1200, 0)
	_banner.offset_left = -600
	_banner.offset_right = 600
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_font_size_override(&"font_size", 72)
	_banner.add_theme_color_override(&"font_color", Color(1.0, 0.93, 0.78))
	_banner.add_theme_color_override(&"font_outline_color", Color(0.05, 0.03, 0.05))
	_banner.add_theme_constant_override(&"outline_size", 14)
	_banner.modulate.a = 0.0
	add_child(_banner)

	_toast = Label.new()
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.offset_left = -700
	_toast.offset_right = 700
	_toast.position.y = 140
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_font_size_override(&"font_size", 34)
	_toast.add_theme_color_override(&"font_color", Color(1.0, 0.95, 0.7))
	_toast.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.9))
	_toast.add_theme_constant_override(&"outline_size", 8)
	add_child(_toast)
	EventBus.toast_requested.connect(toast)


func _process(delta: float) -> void:
	_hint.visible = Settings.show_hints
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0:
			_toast.text = ""
	if _specials != null:
		_ab.queue_redraw()
	if _laser != null:
		_bars.set_reload(_laser.reload_progress if _laser.is_reloading else -1.0)


func set_health(current: int, maximum: int) -> void:
	_bars.set_health(current, maximum)


## Liga tudo ao herói: vida, munição do laser, poderes e (em Marte) a sobrevivência.
func bind_hero(hero: PlayerPlatformer) -> void:
	hero.health.health_changed.connect(set_health)
	set_health(hero.health.current, hero.health.max_health)
	bind_laser(hero.laser)
	bind_specials(hero.specials)
	if hero.survival != null:
		_bind_survival(hero.survival)


## Aviso curto no alto da tela (itens, tempestade, debug...).
func toast(text: String, seconds: float = 2.5) -> void:
	_toast.text = text
	_toast_left = seconds


# --- Sobrevivência de Marte: PROVISÓRIO (texto simples até o HUD do traje) ----------------
func _bind_survival(sv: SurvivalManager) -> void:
	_survival_label = Label.new()
	_survival_label.position = Vector2(48, 250)
	_survival_label.add_theme_font_size_override(&"font_size", 28)
	_survival_label.add_theme_color_override(&"font_color", Color(1.0, 0.85, 0.7))
	_survival_label.add_theme_color_override(&"font_outline_color", Color(0.05, 0.02, 0.02))
	_survival_label.add_theme_constant_override(&"outline_size", 7)
	add_child(_survival_label)
	sv.ground_time_changed.connect(func(v: float, limit: float) -> void:
		_set_survival_line(&"suit", "TRAJE  no chão %.0f/%d s  (pule para aliviar)" % [v, int(limit)]))
	sv.cold_changed.connect(func(v: float, limit: float, active: bool) -> void:
		_set_survival_line(&"cold", "FRIO  parado %.0f/%d s  (mexa-se)" % [v, int(limit)] if active else ""))
	sv.crouch_alert_changed.connect(func(active: bool, progress: float, required: float) -> void:
		_set_survival_line(&"crouch", "TEMPERATURA  agache (S) %.1f/%d s" % [progress, int(required)] if active else ""))
	sv.suffocation_changed.connect(func(v: float, limit: float) -> void:
		_set_survival_line(&"gas", "SUFOCANDO  %.1f/%d s  (mate a nuvem ou saia)" % [v, int(limit)] if v > 0.05 else ""))


func _set_survival_line(key: StringName, text: String) -> void:
	_survival_lines[key] = text
	var lines := PackedStringArray()
	for k in [&"suit", &"cold", &"crouch", &"gas"]:
		if String(_survival_lines.get(k, "")) != "":
			lines.append(_survival_lines[k])
	_survival_label.text = "\n".join(lines)


## Liga os ícones de recarga dos ataques especiais (Q pulso, F escudo, C canhão).
func bind_specials(specials: HeroSpecials) -> void:
	_specials = specials


func _draw_abilities() -> void:
	if _specials == null:
		return
	var font := ThemeDB.fallback_font
	var names := ["PULSO", "ESCUDO", "CANHÃO"]
	var keys := ["Q", "F", "C"]
	for i in 3:
		var pos := Vector2(40.0 + i * 120.0, 880.0)
		var box := Rect2(pos, Vector2(96.0, 96.0))
		var unlocked := GameState.has_ability([&"pulse", &"shield", &"cannon"][i])
		var ready := unlocked and _specials.cooldown_fraction(i) <= 0.0
		var active := i == 1 and _specials.shield_time > 0.0
		_ab.draw_rect(box, Color(0.1, 0.05, 0.05, 0.85))
		var c := pos + Vector2(48.0, 48.0)
		var tone := Color(1.0, 0.6, 0.2) if ready else Color(0.5, 0.4, 0.35)
		if active:
			tone = Color(0.5, 0.95, 1.0)
		if not unlocked:                              # ainda não ganhou este poder
			_ab.draw_rect(box, Color(0.3, 0.25, 0.25), false, 3.0)
			_ab.draw_string(font, pos + Vector2(0.0, 62.0), "?", HORIZONTAL_ALIGNMENT_CENTER, 96.0, 48, Color(0.5, 0.45, 0.45))
			_ab.draw_string(font, pos + Vector2(8.0, 28.0), keys[i], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 28, Color(0.5, 0.45, 0.45))
			continue
		match i:
			0:
				_ab.draw_arc(c, 14.0, 0.0, TAU, 24, tone, 4.0)
				_ab.draw_arc(c, 28.0, 0.0, TAU, 32, tone, 3.0)
			1:
				var pts := PackedVector2Array()
				for k in 6:
					pts.append(c + Vector2(cos(TAU * k / 6.0 + PI / 6.0), sin(TAU * k / 6.0 + PI / 6.0)) * 28.0)
				_ab.draw_polyline(pts + PackedVector2Array([pts[0]]), tone, 4.0)
			_:
				_ab.draw_circle(c + Vector2(12.0, 0.0), 14.0, tone)
				_ab.draw_line(c + Vector2(-30.0, 0.0), c + Vector2(0.0, 0.0), tone, 6.0)
		var f := _specials.cooldown_fraction(i)
		if f > 0.0:                                  # recarregando: escurece de cima para baixo
			_ab.draw_rect(Rect2(pos, Vector2(96.0, 96.0 * f)), Color(0, 0, 0, 0.6))
		_ab.draw_rect(box, tone, false, 3.0)
		_ab.draw_string(font, pos + Vector2(8.0, 28.0), keys[i], HORIZONTAL_ALIGNMENT_LEFT, -1.0, 28, Color.WHITE)
		_ab.draw_string(font, pos + Vector2(0.0, 118.0), names[i], HORIZONTAL_ALIGNMENT_CENTER, 96.0, 20, Color(1, 1, 1, 0.8))


## Liga a barra de munição à arma do herói.
func bind_laser(laser: WeaponComponent) -> void:
	_laser = laser
	laser.ammo_changed.connect(_bars.set_ammo)
	_bars.set_ammo(laser.ammo, laser.data.capacity)


func set_resources(got: int, total: int) -> void:
	_label.text = "Recursos  %d / %d" % [got, total]


## Barra de vida do chefe (arte nova), no alto e CENTRALIZADA: não encosta nas barras de vida/munição
## do astronauta (à esquerda) nem nos botões (à direita). Atualiza sozinha com o HealthComponent.
const BOSS_BAR_TEX: Texture2D = preload("res://assets/ui/hud/boss_bar.png")
const BOSS_BAR_WIDTH := 640.0
const BOSS_SLOT := Rect2(0.075, 0.49, 0.855, 0.29)      # parte "de lava" da barra (fração da imagem)


func show_boss_bar(_title: String, boss_health: HealthComponent) -> void:
	_boss_hp = boss_health.current
	_boss_max = boss_health.max_health
	if _boss_bar == null:
		_boss_bar = Control.new()
		_boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boss_bar.draw.connect(_draw_boss_bar)
		add_child(_boss_bar)
	boss_health.health_changed.connect(func(cur: int, mx: int) -> void:
		_boss_hp = cur
		_boss_max = mx
		_boss_bar.queue_redraw())
	boss_health.died.connect(func() -> void: _boss_bar.visible = false)
	_boss_bar.queue_redraw()


func set_boss_bar_visible(on: bool) -> void:
	if _boss_bar != null:
		_boss_bar.visible = on


func _draw_boss_bar() -> void:
	var view := get_viewport().get_visible_rect().size
	var h := BOSS_BAR_WIDTH * BOSS_BAR_TEX.get_height() / BOSS_BAR_TEX.get_width()
	var origin := Vector2((view.x - BOSS_BAR_WIDTH) * 0.5, 14.0)
	_boss_bar.draw_texture_rect(BOSS_BAR_TEX, Rect2(origin, Vector2(BOSS_BAR_WIDTH, h)), false)
	var slot := Rect2(origin + Vector2(BOSS_BAR_WIDTH, h) * BOSS_SLOT.position, Vector2(BOSS_BAR_WIDTH, h) * BOSS_SLOT.size)
	var f := clampf(float(_boss_hp) / float(maxi(_boss_max, 1)), 0.0, 1.0)
	if f < 1.0:                                          # o que já foi perdido escurece
		_boss_bar.draw_rect(Rect2(slot.position + Vector2(slot.size.x * f, 0.0), Vector2(slot.size.x * (1.0 - f), slot.size.y)), Color(0.07, 0.02, 0.02, 0.93))


## Mostra um texto grande no alto da tela e some sozinho (hold = tempo parado).
func show_banner(text: String, hold: float = 2.0) -> void:
	_banner.text = text
	var tween := create_tween()
	tween.tween_property(_banner, "modulate:a", 1.0, 0.4)
	tween.tween_interval(hold)
	tween.tween_property(_banner, "modulate:a", 0.0, 0.6)
