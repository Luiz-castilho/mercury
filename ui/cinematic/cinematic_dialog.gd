class_name CinematicDialog
extends CanvasLayer
## Diálogo cinemático em cima do jogo: barras pretas (letterbox) e texto letra por letra com "blip".
## ENTER / ESPAÇO / clique: completa a frase ou avança. Uso:
##     var d := CinematicDialog.play(self, ["Fala 1", "Fala 2"], "MAGNAR", 0.55)
##     await d.finished
## pitch < 1 deixa o blip mais grave (voz de monstro).

signal finished

const BLIP: AudioStream = preload("res://assets/audio/sfx/blip.wav")
const CHARS_PER_SEC := 30.0

var _lines: Array = []
var _speaker: String = ""
var _pitch: float = 1.0
var _index: int = 0
var _typing: bool = false
var _shown: float = 0.0
var _pause: float = 0.0
var _last_count: int = 0
var _t: float = 0.0
var _text: Label
var _arrow: Label
var _blip: AudioStreamPlayer


static func play(host: Node, lines: Array, speaker: String = "", pitch: float = 1.0) -> CinematicDialog:
	var d := CinematicDialog.new()
	d._lines = lines
	d._speaker = speaker
	d._pitch = pitch
	host.add_child(d)
	return d


func _ready() -> void:
	Music.set_silenced(true)                       # silêncio = atenção ao que está sendo dito
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	var view := get_viewport().get_visible_rect().size
	var top := ColorRect.new()
	top.color = Color.BLACK
	top.position = Vector2(0, 0)
	top.size = Vector2(view.x, 110)
	add_child(top)
	var bottom := ColorRect.new()
	bottom.color = Color.BLACK
	bottom.position = Vector2(0, view.y - 270)
	bottom.size = Vector2(view.x, 270)
	add_child(bottom)
	if _speaker != "":
		var name_label := Label.new()
		name_label.text = _speaker
		name_label.position = Vector2(200, view.y - 255)
		name_label.add_theme_font_size_override(&"font_size", 40)
		name_label.add_theme_color_override(&"font_color", Color(1.0, 0.6, 0.2))
		add_child(name_label)
	_text = Label.new()
	_text.position = Vector2(200, view.y - 200)
	_text.size = Vector2(view.x - 400, 170)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override(&"font_size", 44)
	_text.add_theme_color_override(&"font_color", Color.WHITE)
	add_child(_text)
	_arrow = Label.new()
	_arrow.text = "▼"
	_arrow.position = Vector2(view.x - 150, view.y - 90)
	_arrow.add_theme_font_size_override(&"font_size", 36)
	add_child(_arrow)
	_blip = AudioStreamPlayer.new()
	_blip.stream = BLIP
	_blip.volume_db = -4.0
	add_child(_blip)
	_start_line()


func _process(delta: float) -> void:
	_t += delta
	_arrow.visible = not _typing and int(_t * 2.0) % 2 == 0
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
			_blip.pitch_scale = _pitch * randf_range(0.92, 1.08)
			_blip.play()
		if ch in ".!?…":
			_pause = 0.3
		elif ch in ",:;":
			_pause = 0.14
	if count >= _text.text.length():
		_typing = false


func _input(event: InputEvent) -> void:
	var advance := event.is_action_pressed(&"ui_accept") and not event.is_echo()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance = true
	if not advance:
		return
	get_viewport().set_input_as_handled()
	if _typing:
		_text.visible_characters = -1
		_typing = false
	else:
		_index += 1
		if _index >= _lines.size():
			finished.emit()
			queue_free()
		else:
			_start_line()


func _start_line() -> void:
	_text.text = String(_lines[_index])
	_text.visible_characters = 0
	_shown = 0.0
	_last_count = 0
	_pause = 0.2
	_typing = true
