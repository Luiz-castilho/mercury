class_name GameButtons
extends Control
## Botões em jogo (canto superior direito): PAUSA, CONFIGURAÇÕES e SAIR (volta à seleção de planetas).
## Funciona também com o jogo pausado.

const ICON_PAUSE: Texture2D = preload("res://assets/ui/buttons/icon_pausar.png")
const ICON_CONFIG: Texture2D = preload("res://assets/ui/buttons/icon_config.png")
const ICON_EXIT: Texture2D = preload("res://assets/ui/buttons/icon_sair.png")
const BUTTON_SIZE := 72.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var view := get_viewport_rect().size
	var box := HBoxContainer.new()
	box.add_theme_constant_override(&"separation", 14)
	box.position = Vector2(view.x - 3.0 * BUTTON_SIZE - 2.0 * 14.0 - 36.0, 28.0)
	add_child(box)
	box.add_child(_make_button(ICON_PAUSE, _on_pause))
	box.add_child(_make_button(ICON_CONFIG, _on_config))
	box.add_child(_make_button(ICON_EXIT, _on_exit))


func _make_button(icon: Texture2D, action: Callable) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = icon
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	b.custom_minimum_size = Vector2(BUTTON_SIZE, BUTTON_SIZE)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(action)
	b.mouse_entered.connect(func() -> void: b.modulate = Color(1.2, 1.2, 1.28))
	b.mouse_exited.connect(func() -> void: b.modulate = Color.WHITE)
	return b


func _on_pause() -> void:
	var ev := InputEventAction.new()          # reaproveita o menu de pausa que já existe
	ev.action = &"pause"
	ev.pressed = true
	Input.parse_input_event(ev)


func _on_config() -> void:
	SettingsPopup.open(self)


func _on_exit() -> void:
	SceneManager.go_to_level_select()
