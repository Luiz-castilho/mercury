extends Control
## Seleção de planetas. Mercúrio começa liberado; cada planeta concluído libera o
## próximo, na ordem Mercúrio > Vênus > Marte (estado em GameState).
## Clicar num planeta liberado começa a viagem (fase de nave) até ele.
##
## Mouse: passar por cima destaca, clicar entra. Teclado: setas escolhem, ENTER entra,
## ESC volta ao menu. Em teste (F5 pelo editor): F9 libera todos, F10 zera o progresso.

const TINT_HOVER := Color(1.2, 1.2, 1.28)
const TINT_PRESSED := Color(0.78, 0.78, 0.84)
const PLANET_HOVER_SCALE := 1.06

@onready var _planets: Array[PlanetButton] = [$Mercurio, $Venus, $Marte]
@onready var _back: TextureButton = $Voltar
@onready var _config: TextureButton = $Config

var _highlighted: int = -1
var _tweens: Dictionary = {}     # índice do planeta -> Tween em andamento


func _ready() -> void:
	for i in _planets.size():
		var planet := _planets[i]
		planet.pivot_offset = planet.size * 0.5
		planet.mouse_entered.connect(_set_highlight.bind(i))
		planet.mouse_exited.connect(_clear_highlight.bind(i))
		planet.pressed.connect(_on_planet_pressed.bind(i))

	_back.pressed.connect(_on_back_pressed)
	_config.pressed.connect(_on_config_pressed)
	for button: TextureButton in [_back, _config]:
		button.mouse_entered.connect(_set_tint.bind(button, TINT_HOVER))
		button.mouse_exited.connect(_set_tint.bind(button, Color.WHITE))
		button.button_down.connect(_set_tint.bind(button, TINT_PRESSED))
		button.button_up.connect(_on_button_up.bind(button))

	var just_unlocked := GameState.newly_unlocked
	GameState.newly_unlocked = -1
	_refresh_locks(just_unlocked)
	if just_unlocked >= 0:
		_play_unlock_animation(just_unlocked)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"ui_cancel"):
		_on_back_pressed()
	elif event.is_action_pressed(&"ui_right"):
		_move_highlight(1)
	elif event.is_action_pressed(&"ui_left"):
		_move_highlight(-1)
	elif event.is_action_pressed(&"ui_accept"):
		_on_planet_pressed(_highlighted if _highlighted >= 0 else _frontier())
	elif OS.is_debug_build() and event is InputEventKey and event.pressed:
		if event.keycode == KEY_F9:
			GameState.unlock_all()
			_refresh_locks()
		elif event.keycode == KEY_F10:
			GameState.reset_progress()
			_refresh_locks()


# --- planetas -------------------------------------------------------------

## O último planeta liberado (o "próximo destino").
func _frontier() -> int:
	return clampi(GameState.unlocked_planets - 1, 0, _planets.size() - 1)


func _lock_of(index: int) -> Control:
	return _planets[index].get_node("Lock") as Control


func _refresh_locks(keep_visible: int = -1) -> void:
	for i in _planets.size():
		_lock_of(i).visible = not GameState.is_planet_unlocked(i) or i == keep_visible


func _set_highlight(index: int) -> void:
	_highlighted = index
	_apply_highlight()


func _clear_highlight(index: int) -> void:
	if _highlighted == index:
		_highlighted = -1
		_apply_highlight()


func _move_highlight(direction: int) -> void:
	if _highlighted < 0:
		_set_highlight(_frontier())
	else:
		_set_highlight(clampi(_highlighted + direction, 0, _planets.size() - 1))


## Planeta liberado e em destaque: cresce um pouco e clareia.
func _apply_highlight() -> void:
	for i in _planets.size():
		var active := i == _highlighted and GameState.is_planet_unlocked(i)
		var scale_to := Vector2.ONE * (PLANET_HOVER_SCALE if active else 1.0)
		var tint_to := TINT_HOVER if active else Color.WHITE
		if _tweens.has(i):
			(_tweens[i] as Tween).kill()
		var tween := create_tween().set_parallel(true)
		tween.tween_property(_planets[i], "scale", scale_to, 0.12)
		tween.tween_property(_planets[i], "modulate", tint_to, 0.12)
		_tweens[i] = tween


func _on_planet_pressed(index: int) -> void:
	if GameState.is_planet_unlocked(index):
		SceneManager.start_planet(index)
	else:
		_shake_lock(index)


func _shake_lock(index: int) -> void:
	var lock := _lock_of(index)
	lock.pivot_offset = lock.size * 0.5
	var tween := create_tween()
	for angle: float in [-9.0, 9.0, -5.0, 5.0, 0.0]:
		tween.tween_property(lock, "rotation_degrees", angle, 0.05)


## O cadeado cresce e some quando o planeta acaba de ser liberado.
func _play_unlock_animation(index: int) -> void:
	var lock := _lock_of(index)
	lock.pivot_offset = lock.size * 0.5
	var tween := create_tween()
	tween.tween_interval(0.5)
	tween.set_parallel(true)
	tween.tween_property(lock, "scale", Vector2(1.3, 1.3), 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(lock, "modulate:a", 0.0, 0.35)
	tween.set_parallel(false)
	tween.tween_callback(lock.hide)


# --- botões do topo ---------------------------------------------------------

func _set_tint(button: TextureButton, color: Color) -> void:
	button.modulate = color


func _on_button_up(button: TextureButton) -> void:
	var over := button.get_global_rect().has_point(button.get_global_mouse_position())
	button.modulate = TINT_HOVER if over else Color.WHITE


func _on_back_pressed() -> void:
	SceneManager.go_to_menu()


func _on_config_pressed() -> void:
	# TODO: criar a tela de configurações e trocar de cena aqui.
	print("Configurações: tela ainda não criada.")
