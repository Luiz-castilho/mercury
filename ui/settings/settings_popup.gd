class_name SettingsPopup
extends Control
## Pop-up de CONFIGURAÇÕES (abra com SettingsPopup.open(qualquer_nó)). Pausa o jogo enquanto aberto.
##   ÁUDIO: volume geral / música / efeitos, silenciar, testar efeito
##   VÍDEO: tela cheia, VSync, FPS, brilho, reduzir flashes (relâmpagos), intensidade do tremor de tela
##   JOGO: dificuldade (vida do astronauta), velocidade do texto, dicas na tela, apagar progresso
##   CONTROLES: remapear as teclas (clique e aperte a nova tecla)
## Tudo é salvo automaticamente em user://settings.cfg (ver core/settings/settings.gd).

const ICON_CLOSE: Texture2D = preload("res://assets/ui/buttons/icon_fechar.png")
const SFX_TEST: AudioStream = preload("res://assets/audio/sfx/pulse.wav")
const ORANGE := Color(1.0, 0.62, 0.2)
const PANEL_BG := Color(0.07, 0.045, 0.05, 0.97)
const TABS := ["ÁUDIO", "VÍDEO", "JOGO", "CONTROLES"]

var _layer: CanvasLayer
var _was_paused: bool = false
var _content: VBoxContainer
var _tab_buttons: Array[Button] = []
var _tab: int = 0
var _awaiting: StringName = &""
var _key_buttons: Dictionary = {}
var _confirm_reset: bool = false
var _preview: AudioStreamPlayer


static func open(host: Node) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 60
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var popup := SettingsPopup.new()
	popup._layer = layer
	layer.add_child(popup)
	host.get_tree().root.add_child(layer)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_was_paused = get_tree().paused
	get_tree().paused = true
	theme = _make_theme()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	_preview = AudioStreamPlayer.new()
	_preview.stream = SFX_TEST
	add_child(_preview)

	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -600
	panel.offset_right = 600
	panel.offset_top = -380
	panel.offset_bottom = 380
	add_child(panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override(&"separation", 14)
	panel.add_child(root)

	# cabeçalho
	var head := HBoxContainer.new()
	root.add_child(head)
	var title := Label.new()
	title.text = "⚙  CONFIGURAÇÕES"
	title.add_theme_font_size_override(&"font_size", 46)
	title.add_theme_color_override(&"font_color", ORANGE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := TextureButton.new()
	close.texture_normal = ICON_CLOSE
	close.ignore_texture_size = true
	close.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	close.custom_minimum_size = Vector2(64, 64)
	close.pressed.connect(_close)
	head.add_child(close)
	root.add_child(_line())

	# corpo: abas à esquerda, conteúdo à direita
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override(&"separation", 24)
	root.add_child(body)
	var tabs := VBoxContainer.new()
	tabs.custom_minimum_size = Vector2(250, 0)
	tabs.add_theme_constant_override(&"separation", 10)
	body.add_child(tabs)
	for i in TABS.size():
		var b := Button.new()
		b.text = TABS[i]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 72)
		b.add_theme_font_size_override(&"font_size", 30)
		b.pressed.connect(_show_tab.bind(i))
		tabs.add_child(b)
		_tab_buttons.append(b)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override(&"separation", 18)
	scroll.add_child(_content)

	# rodapé
	root.add_child(_line())
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override(&"separation", 18)
	root.add_child(foot)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(spacer)
	var restore_all := func() -> void:
		Settings.reset_defaults()
		_show_tab(_tab)
	foot.add_child(_button("Restaurar padrões", restore_all))
	foot.add_child(_button("Salvar e fechar", _close, true))
	_show_tab(0)


# ----------------------------------------------------------------- abas
func _show_tab(index: int) -> void:
	_tab = index
	_awaiting = &""
	_confirm_reset = false
	for i in _tab_buttons.size():
		_tab_buttons[i].set_pressed_no_signal(i == index)
	for c in _content.get_children():
		c.queue_free()
	_key_buttons.clear()
	match index:
		0: _build_audio()
		1: _build_video()
		2: _build_game()
		_: _build_controls()


func _build_audio() -> void:
	_section("Volume")
	var on_master := func(v: float) -> void:
		Settings.master = v
		Settings.apply_audio()
	var on_music := func(v: float) -> void:
		Settings.music = v
		Settings.apply_audio()
	var on_sfx := func(v: float) -> void:
		Settings.sfx = v
		Settings.apply_audio()
	var play_test := func() -> void:
		_preview.play()
	var on_mute := func(on: bool) -> void:
		Settings.muted = on
		Settings.apply_audio()
	_slider("Volume geral", Settings.master, 0.0, 1.0, on_master, "%d%%")
	_slider("Música", Settings.music, 0.0, 1.0, on_music, "%d%%")
	_slider("Efeitos sonoros", Settings.sfx, 0.0, 1.0, on_sfx, "%d%%", play_test)
	_toggle("Silenciar tudo", Settings.muted, on_mute)
	_content.add_child(_button("▶  Testar efeito sonoro", play_test))


func _build_video() -> void:
	_section("Tela")
	var on_full := func(on: bool) -> void:
		Settings.fullscreen = on
		Settings.apply_video()
	var on_vsync := func(on: bool) -> void:
		Settings.vsync = on
		Settings.apply_video()
	var on_fps := func(on: bool) -> void:
		Settings.show_fps = on
		Settings.apply_video()
	var on_bright := func(v: float) -> void:
		Settings.brightness = v
		Settings.apply_video()
	var on_flash := func(on: bool) -> void:
		Settings.reduce_flashes = on
	var on_shake := func(v: float) -> void:
		Settings.shake_scale = v
	_toggle("Tela cheia", Settings.fullscreen, on_full)
	_toggle("Sincronização vertical (VSync)", Settings.vsync, on_vsync)
	_toggle("Mostrar FPS", Settings.show_fps, on_fps)
	_slider("Brilho", Settings.brightness, 0.5, 1.5, on_bright, "%d%%")
	_section("Conforto")
	_toggle("Reduzir flashes (relâmpagos mais suaves)", Settings.reduce_flashes, on_flash)
	_slider("Tremor de tela", Settings.shake_scale, 0.0, 1.0, on_shake, "%d%%")


func _build_game() -> void:
	_section("Dificuldade")
	var info := Label.new()
	info.add_theme_font_size_override(&"font_size", 24)
	info.add_theme_color_override(&"font_color", Color(1, 1, 1, 0.65))
	info.text = "Vida do astronauta nas fases de plataforma: %d (vale a partir da próxima fase)." % Settings.hero_max_health()
	var on_difficulty := func(i: int) -> void:
		Settings.difficulty = i
		info.text = "Vida do astronauta nas fases de plataforma: %d (vale a partir da próxima fase)." % Settings.hero_max_health()
	_choice(Settings.DIFFICULTIES, Settings.difficulty, on_difficulty)
	_content.add_child(info)
	_section("Texto e interface")
	var on_text_speed := func(i: int) -> void:
		Settings.text_speed_index = i
	var on_hints := func(on: bool) -> void:
		Settings.show_hints = on
	_choice(Settings.TEXT_SPEED_NAMES, Settings.text_speed_index, on_text_speed, "Velocidade do texto (cutscenes e diálogos)")
	_toggle("Dicas de controle na tela", Settings.show_hints, on_hints)
	_section("Dados")
	var reset := Button.new()
	reset.text = "Apagar progresso e poderes"
	reset.add_theme_font_size_override(&"font_size", 28)
	reset.custom_minimum_size = Vector2(0, 64)
	var on_reset := func() -> void:
		if not _confirm_reset:
			_confirm_reset = true
			reset.text = "Tem certeza? Clique de novo para apagar"
		else:
			GameState.reset_progress()
			_confirm_reset = false
			reset.text = "Progresso apagado ✔"
	reset.pressed.connect(on_reset)
	_content.add_child(reset)


func _build_controls() -> void:
	_section("Clique numa tecla e aperte a nova (ESC cancela)")
	for pair in Settings.REBINDABLE:
		var action: StringName = pair[0]
		var row := _row(String(pair[1]))
		var b := Button.new()
		b.custom_minimum_size = Vector2(240, 56)
		b.add_theme_font_size_override(&"font_size", 28)
		b.text = Settings.key_label(action)
		var start_wait := func() -> void:
			_awaiting = action
			b.text = "Aperte uma tecla…"
		b.pressed.connect(start_wait)
		row.add_child(b)
		_key_buttons[action] = b
	var restore_keys := func() -> void:
		Settings.reset_keys()
		_show_tab(3)
	_content.add_child(_button("Restaurar teclas padrão", restore_keys))


# ----------------------------------------------------------------- peças de interface
func _section(text: String) -> void:
	var l := Label.new()
	l.text = text.to_upper()
	l.add_theme_font_size_override(&"font_size", 26)
	l.add_theme_color_override(&"font_color", ORANGE)
	_content.add_child(l)


func _row(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 20)
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(460, 0)
	l.add_theme_font_size_override(&"font_size", 30)
	row.add_child(l)
	_content.add_child(row)
	return row


func _slider(text: String, value: float, lo: float, hi: float, on_change: Callable, fmt: String, on_release: Callable = Callable()) -> void:
	var row := _row(text)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.01
	s.value = value
	s.custom_minimum_size = Vector2(380, 40)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(s)
	var v := Label.new()
	v.custom_minimum_size = Vector2(90, 0)
	v.add_theme_font_size_override(&"font_size", 28)
	v.add_theme_color_override(&"font_color", ORANGE)
	v.text = fmt % roundi(value * 100.0)
	row.add_child(v)
	var changed_cb := func(x: float) -> void:
		v.text = fmt % roundi(x * 100.0)
		on_change.call(x)
	var drag_cb := func(_changed: bool) -> void:
		Settings.save()
		if on_release.is_valid():
			on_release.call()
	s.value_changed.connect(changed_cb)
	s.drag_ended.connect(drag_cb)


func _toggle(text: String, value: bool, on_toggle: Callable) -> void:
	var row := _row(text)
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = value
	b.custom_minimum_size = Vector2(190, 56)
	b.add_theme_font_size_override(&"font_size", 26)
	b.text = "LIGADO" if value else "DESLIGADO"
	var toggled_cb := func(on: bool) -> void:
		b.text = "LIGADO" if on else "DESLIGADO"
		on_toggle.call(on)
		Settings.save()
	b.toggled.connect(toggled_cb)
	row.add_child(b)


func _choice(options: Array, selected: int, on_pick: Callable, title: String = "") -> void:
	var holder: Control = _content
	if title != "":
		holder = _row(title)
	var box := HBoxContainer.new()
	box.add_theme_constant_override(&"separation", 12)
	var group := ButtonGroup.new()
	for i in options.size():
		var b := Button.new()
		b.text = String(options[i])
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = i == selected
		b.custom_minimum_size = Vector2(190, 56)
		b.add_theme_font_size_override(&"font_size", 26)
		var pick_cb := func() -> void:
			on_pick.call(i)
			Settings.save()
		b.pressed.connect(pick_cb)
		box.add_child(b)
	holder.add_child(box)


func _button(text: String, action: Callable, primary: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override(&"font_size", 28)
	b.custom_minimum_size = Vector2(0, 64)
	if primary:
		b.add_theme_stylebox_override(&"normal", _box(ORANGE.darkened(0.15), ORANGE.lightened(0.2)))
		b.add_theme_color_override(&"font_color", Color(0.1, 0.05, 0.03))
		b.add_theme_color_override(&"font_hover_color", Color.BLACK)
	b.pressed.connect(action)
	return b


func _line() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(ORANGE.r, ORANGE.g, ORANGE.b, 0.55)
	r.custom_minimum_size = Vector2(0, 3)
	return r


func _box(fill: Color, border: Color, radius: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _make_theme() -> Theme:
	var t := Theme.new()
	t.set_stylebox("panel", "PanelContainer", _box(PANEL_BG, ORANGE, 18))
	t.set_stylebox("normal", "Button", _box(Color(0.16, 0.1, 0.09), Color(0.45, 0.3, 0.2)))
	t.set_stylebox("hover", "Button", _box(Color(0.24, 0.14, 0.1), ORANGE))
	t.set_stylebox("pressed", "Button", _box(Color(0.9, 0.5, 0.15, 0.95), ORANGE.lightened(0.3)))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color(1, 0.92, 0.82))
	t.set_color("font_pressed_color", "Button", Color(0.1, 0.05, 0.03))
	t.set_color("font_hover_color", "Button", Color(1, 1, 1))
	t.set_color("font_color", "Label", Color(1, 0.95, 0.9))
	var groove := _box(Color(0.2, 0.12, 0.1), Color(0.4, 0.25, 0.15), 6)
	groove.content_margin_top = 4
	groove.content_margin_bottom = 4
	t.set_stylebox("slider", "HSlider", groove)
	t.set_stylebox("grabber_area", "HSlider", _box(ORANGE, ORANGE, 6))
	t.set_stylebox("grabber_area_highlight", "HSlider", _box(ORANGE.lightened(0.2), ORANGE.lightened(0.2), 6))
	return t


# ----------------------------------------------------------------- entrada e fechamento
func _input(event: InputEvent) -> void:
	if _awaiting != &"" and event is InputEventKey and event.pressed and not event.is_echo():
		get_viewport().set_input_as_handled()
		var action := _awaiting
		_awaiting = &""
		if (event as InputEventKey).physical_keycode != KEY_ESCAPE:
			Settings.set_key(action, int((event as InputEventKey).physical_keycode))
			_show_tab(3)
		else:
			(_key_buttons[action] as Button).text = Settings.key_label(action)
		return
	if event is InputEventKey and event.pressed and not event.is_echo() and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	Settings.save()
	get_tree().paused = _was_paused
	_layer.queue_free()
