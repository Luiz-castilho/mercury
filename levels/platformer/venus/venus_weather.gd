class_name VenusWeather
extends CanvasLayer
## Clima de Vênus (só visual, atrás do cenário): chuva ácida em VIRGA (evapora antes de tocar o solo)
## e relâmpagos constantes que iluminam a tela. Ajuste nos @export.

@export var streak_count: int = 70
@export var lightning_min: float = 2.5
@export var lightning_max: float = 7.0

var _streaks: Array = []
var _canvas: Control
var _flash: ColorRect
var _bolt: PackedVector2Array = PackedVector2Array()
var _bolt_life: float = 0.0
var _next_bolt: float = 3.0
var _view: Vector2 = Vector2(1920, 1080)


func _ready() -> void:
	layer = -6                                       # na frente do fundo, atrás do cenário e do herói
	_view = get_viewport().get_visible_rect().size
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_draw_weather)
	add_child(_canvas)
	for i in streak_count:
		_streaks.append(Vector3(randf() * _view.x, randf() * _view.y * 0.6, randf_range(140.0, 260.0)))
	var flash_layer := CanvasLayer.new()
	flash_layer.layer = 12
	add_child(flash_layer)
	_flash = ColorRect.new()
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.color = Color(1.0, 0.82, 0.55, 0.0)
	flash_layer.add_child(_flash)


func _process(delta: float) -> void:
	for i in _streaks.size():
		var s: Vector3 = _streaks[i]
		s.y += s.z * delta
		s.x += s.z * 0.22 * delta
		if s.y > _view.y * 0.62:                      # a chuva some antes do chão: virga
			s = Vector3(randf() * _view.x, -40.0, randf_range(140.0, 260.0))
		_streaks[i] = s
	_next_bolt -= delta
	if _next_bolt <= 0.0:
		_next_bolt = randf_range(lightning_min, lightning_max)
		_strike()
	if _bolt_life > 0.0:
		_bolt_life -= delta
		if _bolt_life <= 0.0:
			_bolt = PackedVector2Array()
	_canvas.queue_redraw()


func _strike() -> void:
	var x := randf_range(_view.x * 0.1, _view.x * 0.9)
	var pts := PackedVector2Array([Vector2(x, 0.0)])
	var p := Vector2(x, 0.0)
	while p.y < _view.y * 0.5:
		p += Vector2(randf_range(-50.0, 50.0), randf_range(40.0, 80.0))
		pts.append(p)
	_bolt = pts
	_bolt_life = 0.22
	var tween := create_tween()                      # pisca duas vezes
	tween.tween_property(_flash, "color:a", 0.38 * Settings.flash_scale, 0.04)
	tween.tween_property(_flash, "color:a", 0.05 * Settings.flash_scale, 0.06)
	tween.tween_property(_flash, "color:a", 0.28 * Settings.flash_scale, 0.04)
	tween.tween_property(_flash, "color:a", 0.0, 0.35)


func _draw_weather() -> void:
	for s: Vector3 in _streaks:
		var fade := clampf(1.0 - s.y / (_view.y * 0.62), 0.0, 1.0)
		_canvas.draw_line(Vector2(s.x, s.y), Vector2(s.x + 14.0, s.y + 46.0), Color(0.78, 0.9, 0.4, 0.35 * fade), 2.0)
	if _bolt.size() > 1:
		_canvas.draw_polyline(_bolt, Color(1.0, 0.95, 0.8, 0.35), 14.0)
		_canvas.draw_polyline(_bolt, Color(1.0, 0.97, 0.9), 4.0)
