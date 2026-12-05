extends Control
## Cutscene estilo Undertale: arte em cima, faixa preta embaixo com o texto aparecendo letra por letra
## (com um "blip" a cada letra). ENTER / ESPAÇO / clique: completa a frase, ou passa para a próxima.
## ESC ou TAB: pula a cutscene inteira. O roteiro vem de data/cutscenes.gd.

const CHARS_PER_SEC := 34.0
const PAUSE_SOFT := 0.14       # depois de , : ;
const PAUSE_HARD := 0.30       # depois de . ! ? ...

@onready var _image: TextureRect = $Image
@onready var _text: Label = $Text
@onready var _arrow: Label = $Arrow
@onready var _blip: AudioStreamPlayer = $Blip

var _frames: Array = []
var _frame: int = 0
var _line: int = 0
var _typing: bool = false
var _shown: float = 0.0
var _pause: float = 0.0
var _last_count: int = 0
var _t: float = 0.0
var _done: bool = false


func _ready() -> void:
	Music.set_silenced(true)
	_frames = Cutscenes.get_scene(SceneManager.current_cutscene)
	if _frames.is_empty():
		_finish()
		return
	_show_frame(0)


func _process(delta: float) -> void:
	_t += delta
	_arrow.visible = not _typing and not _done and int(_t * 2.0) % 2 == 0
	if not _typing:
		return
	if _pause > 0.0:
		_pause -= delta
		return
	_shown += CHARS_PER_SEC * Settings.text_speed * delta
	var count := mini(int(_shown), _text.text.length())
	if count != _last_count:
		_last_count = count
		_text.visible_characters = count
		var ch := _text.text[count - 1] if count > 0 else " "
		if ch not in " \n":
			_blip.pitch_scale = randf_range(0.92, 1.10)
			_blip.play()
		if ch in ".!?…":
			_pause = PAUSE_HARD
		elif ch in ",:;":
			_pause = PAUSE_SOFT
	if count >= _text.text.length():
		_typing = false


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event is InputEventKey and event.pressed and not event.is_echo() \
			and (event.physical_keycode == KEY_ESCAPE or event.physical_keycode == KEY_TAB):
		get_viewport().set_input_as_handled()
		_finish()
		return
	var advance := event.is_action_pressed(&"ui_accept") and not event.is_echo()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance = true
	if not advance:
		return
	get_viewport().set_input_as_handled()
	if _typing:                                   # completa a frase na hora
		_text.visible_characters = -1
		_typing = false
	else:
		_next_line()


func _show_frame(index: int) -> void:
	_frame = index
	_line = 0
	var data: Dictionary = _frames[index]
	_image.texture = load(String(data["image"])) as Texture2D
	_image.modulate.a = 0.0
	create_tween().tween_property(_image, "modulate:a", 1.0, 0.6)
	_start_line()


func _start_line() -> void:
	var lines: Array = _frames[_frame]["lines"]
	_text.text = String(lines[_line])
	_text.visible_characters = 0
	_shown = 0.0
	_last_count = 0
	_pause = 0.25
	_typing = true


func _next_line() -> void:
	var lines: Array = _frames[_frame]["lines"]
	if _line + 1 < lines.size():
		_line += 1
		_start_line()
	elif _frame + 1 < _frames.size():
		_show_frame(_frame + 1)
	else:
		_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	SceneManager.cutscene_finished()
