extends Control
## Menu principal (RE:SOURCE). Botões clicáveis + atalhos: ENTER/ESPAÇO joga, ESC sai.

const TINT_HOVER := Color(1.2, 1.2, 1.28)
const TINT_PRESSED := Color(0.78, 0.78, 0.84)

@onready var _play: TextureButton = $Jogar
@onready var _credits: TextureButton = $Creditos
@onready var _exit: TextureButton = $Sair
@onready var _config: TextureButton = $Config


func _ready() -> void:
	_play.pressed.connect(_on_play_pressed)
	_credits.pressed.connect(_on_credits_pressed)
	_exit.pressed.connect(_on_exit_pressed)
	_config.pressed.connect(_on_config_pressed)

	# Feedback visual: clareia no hover, escurece enquanto o botão está apertado.
	for button: TextureButton in [_play, _credits, _exit, _config]:
		button.mouse_entered.connect(_set_tint.bind(button, TINT_HOVER))
		button.mouse_exited.connect(_set_tint.bind(button, Color.WHITE))
		button.button_down.connect(_set_tint.bind(button, TINT_PRESSED))
		button.button_up.connect(_on_button_up.bind(button))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"ui_accept"):
		_on_play_pressed()
	elif event.is_action_pressed(&"ui_cancel"):
		_on_exit_pressed()


func _set_tint(button: TextureButton, color: Color) -> void:
	button.modulate = color


func _on_button_up(button: TextureButton) -> void:
	var over := button.get_global_rect().has_point(button.get_global_mouse_position())
	button.modulate = TINT_HOVER if over else Color.WHITE


func _on_play_pressed() -> void:
	SceneManager.start_game()


func _on_credits_pressed() -> void:
	CreditsPopup.open(self)


func _on_config_pressed() -> void:
	SettingsPopup.open(self)


func _on_exit_pressed() -> void:
	get_tree().quit()
