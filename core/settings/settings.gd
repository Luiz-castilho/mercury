extends Node
## Settings (autoload) - preferências do jogador, salvas em user://settings.cfg e aplicadas ao abrir o jogo.
## Áudio (geral/música/efeitos/mudo) | Vídeo (tela cheia, VSync, FPS, brilho, flashes, tremor de tela)
## Jogo (dificuldade, velocidade do texto, dicas na tela) | Controles (remapear teclas).
## A interface fica em ui/settings/settings_popup.gd.

signal changed

const PATH := "user://settings.cfg"
const DIFFICULTIES := ["Explorador", "Normal", "Desafio"]
const DIFFICULTY_HEALTH := [8, 5, 3]
const TEXT_SPEEDS := [0.6, 1.0, 1.7]
const TEXT_SPEED_NAMES := ["Lenta", "Normal", "Rápida"]
## Ações que o jogador pode remapear: [ação, nome na tela]
## (A lista e as teclas padrão vêm de core/controls/controls.gd; os apelidos de Controls.ALIASES seguem sozinhos.)
const REBINDABLE := [
	[&"move_left", "Mover para a esquerda"], [&"move_right", "Mover para a direita"], [&"jump", "Pular"],
	[&"move_down", "Agachar / descer plataforma"],
	[&"dash", "Dash"], [&"attack_laser", "Laser"], [&"attack_spear", "Golpe corpo a corpo"], [&"reload", "Recarregar"],
	[&"grapple", "Gancho"], [&"attack_thrust", "Estocada (espada)"], [&"throw_spear", "Arremessar lança"],
	[&"throw_spear_up", "Arremessar lança para cima"],
	[&"special_cannon", "Canhão de energia"], [&"special_shield", "Escudo de plasma"], [&"special_pulse", "Pulso eletromagnético"],
]

var master: float = 1.0
var music: float = 0.8
var sfx: float = 1.0
var muted: bool = false
var fullscreen: bool = false
var vsync: bool = true
var show_fps: bool = false
var brightness: float = 1.0
var reduce_flashes: bool = false
var shake_scale: float = 1.0
var text_speed_index: int = 1
var show_hints: bool = true
var difficulty: int = 1
var keys: Dictionary = {}                      # ação (String) -> physical keycode

var text_speed: float:
	get: return TEXT_SPEEDS[text_speed_index]
var flash_scale: float:
	get: return 0.3 if reduce_flashes else 1.0

var _fps_label: Label
var _bright_rect: ColorRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_overlays()
	load_settings()
	get_tree().node_added.connect(_on_node_added)
	apply_all()


func hero_max_health() -> int:
	return DIFFICULTY_HEALTH[difficulty]


# ----------------------------------------------------------------- aplicar
func apply_all() -> void:
	apply_audio()
	apply_video()
	for action: String in keys:
		_apply_key(StringName(action), int(keys[action]))
	changed.emit()


func apply_audio() -> void:
	_set_bus(&"Master", master)
	_set_bus(&"Music", music)
	_set_bus(&"SFX", sfx)
	AudioServer.set_bus_mute(0, muted)


func _set_bus(bus_name: StringName, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx != -1:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.0001)))


func apply_video() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	_fps_label.visible = show_fps
	if brightness < 1.0:
		_bright_rect.color = Color(0, 0, 0, (1.0 - brightness) * 0.7)
	else:
		_bright_rect.color = Color(1, 1, 1, (brightness - 1.0) * 0.45)


func _build_overlays() -> void:
	var fps_layer := CanvasLayer.new()
	fps_layer.layer = 100
	add_child(fps_layer)
	_fps_label = Label.new()
	_fps_label.position = Vector2(1790, 4)
	_fps_label.add_theme_font_size_override(&"font_size", 26)
	_fps_label.add_theme_color_override(&"font_color", Color(0.6, 1.0, 0.6))
	_fps_label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0))
	_fps_label.add_theme_constant_override(&"outline_size", 6)
	fps_layer.add_child(_fps_label)
	var bright_layer := CanvasLayer.new()
	bright_layer.layer = 99
	add_child(bright_layer)
	_bright_rect = ColorRect.new()
	_bright_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bright_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bright_rect.color = Color(0, 0, 0, 0)
	bright_layer.add_child(_bright_rect)


func _process(_delta: float) -> void:
	if show_fps:
		_fps_label.text = "%d FPS" % Engine.get_frames_per_second()


## Efeitos sonoros ficam no barramento "SFX" (volume próprio); a música já usa o "Music".
func _on_node_added(node: Node) -> void:
	if node is AudioStreamPlayer and (node as AudioStreamPlayer).bus == &"Master":
		(node as AudioStreamPlayer).bus = &"SFX"


# ----------------------------------------------------------------- teclas
func key_code_of(action: StringName) -> int:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			return int((ev as InputEventKey).physical_keycode)
	return 0


func key_label(action: StringName) -> String:
	var code := key_code_of(action)
	if code == 0:
		return "—"
	return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(code as Key))


func _apply_key(action: StringName, code: int) -> void:
	if not InputMap.has_action(action):
		return
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			InputMap.action_erase_event(action, ev)
	var event := InputEventKey.new()
	event.physical_keycode = code as Key
	InputMap.action_add_event(action, event)
	Controls.sync_aliases()


## Remapeia uma ação. Se outra ação usava a mesma tecla, as duas trocam de tecla.
func set_key(action: StringName, code: int) -> void:
	var old := key_code_of(action)
	for pair in REBINDABLE:
		var other: StringName = pair[0]
		if other != action and key_code_of(other) == code:
			_apply_key(other, old)
			keys[String(other)] = old
	_apply_key(action, code)
	keys[String(action)] = code
	save()
	changed.emit()


func reset_keys() -> void:
	keys.clear()
	for pair in REBINDABLE:
		var action: StringName = pair[0]
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey:
				InputMap.action_erase_event(action, ev)
		for keycode in Controls.BINDINGS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode as Key
			InputMap.action_add_event(action, event)
	Controls.sync_aliases()
	save()
	changed.emit()


func reset_defaults() -> void:
	master = 1.0
	music = 0.8
	sfx = 1.0
	muted = false
	fullscreen = false
	vsync = true
	show_fps = false
	brightness = 1.0
	reduce_flashes = false
	shake_scale = 1.0
	text_speed_index = 1
	show_hints = true
	difficulty = 1
	reset_keys()
	apply_audio()
	apply_video()
	save()


# ----------------------------------------------------------------- salvar / carregar
func save() -> void:
	var cfg := ConfigFile.new()
	for prop in ["master", "music", "sfx", "muted", "fullscreen", "vsync", "show_fps", "brightness", "reduce_flashes",
			"shake_scale", "text_speed_index", "show_hints", "difficulty"]:
		cfg.set_value("settings", prop, get(prop))
	cfg.set_value("settings", "keys", keys)
	cfg.save(PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	for prop in ["master", "music", "sfx", "muted", "fullscreen", "vsync", "show_fps", "brightness", "reduce_flashes",
			"shake_scale", "text_speed_index", "show_hints", "difficulty"]:
		if cfg.has_section_key("settings", prop):
			set(prop, cfg.get_value("settings", prop))
	keys = cfg.get_value("settings", "keys", {})
