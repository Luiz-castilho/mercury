class_name WindZone
extends Area2D
## Zona de vento (Vênus: rajadas de ~300 km/h). Empurra o herói enquanto ele está NO AR.
## strength: velocidade extra em px/s (negativo = para a esquerda). A força oscila em rajadas.

@export var size: Vector2 = Vector2(640, 640)
@export var strength: float = -160.0
@export var gust_period: float = 4.0           ## segundos de um ciclo de rajada
@export var base_fraction: float = 0.35        ## força mínima (0.35 = nunca para totalmente)

var _t: float = 0.0
var _streaks: Array = []


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	add_child(shape)
	_t = randf() * gust_period
	for i in 22:                                   # riscos de vento (só visual)
		_streaks.append(Vector2(randf() * size.x, randf() * size.y))


func current_strength() -> float:
	var wave := 0.5 + 0.5 * sin(TAU * _t / gust_period)
	return strength * (base_fraction + (1.0 - base_fraction) * wave)


func _physics_process(delta: float) -> void:
	_t += delta
	var force := current_strength()
	for body in get_overlapping_bodies():
		var hero := body as PlayerPlatformer
		if hero != null:
			hero.wind_x = force
	queue_redraw()


func _draw() -> void:
	var f := absf(current_strength() / strength) if strength != 0.0 else 0.0
	var dir := signf(strength)
	for i in _streaks.size():
		var p: Vector2 = _streaks[i]
		p.x = fposmod(p.x + dir * (260.0 + 520.0 * f) * get_physics_process_delta_time() * (0.6 + float(i % 5) * 0.2), size.x)
		_streaks[i] = p
		var len_ := (60.0 + 90.0 * f) * dir
		var a := (0.10 + 0.30 * f)
		var o := p - size * 0.5
		draw_line(o, o + Vector2(len_, 0.0), Color(1.0, 0.85, 0.6, a), 3.0)
