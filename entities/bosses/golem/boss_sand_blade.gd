class_name BossSandBlade
extends Area2D
## "Lâmina" de areia que cai do céu durante a erupção. Aviso (linha no chão) -> queda rápida -> some no chão.
## Dano 1 ao tocar o herói (uma vez). Quem está pendurado no gancho é atingido também (vem de cima).

@export var warn_time: float = 0.85
@export var fall_speed: float = 1900.0
@export var damage: int = 1

var ground_y: float = 0.0
var top_y: float = 0.0
var _t: float = 0.0
var _falling: bool = false
var _hit_done: bool = false
var _shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(58.0, 240.0)
	_shape.shape = rect
	_shape.disabled = true
	add_child(_shape)
	z_index = 6
	global_position.y = top_y


func _physics_process(delta: float) -> void:
	_t += delta
	if not _falling:
		if _t >= warn_time:
			_falling = true
			_shape.disabled = false
	else:
		global_position.y += fall_speed * delta
		_try_hit()
		if global_position.y >= ground_y:
			SandBurst.spawn(get_parent(), Vector2(global_position.x, ground_y), 30, 55.0, 420.0, 0.9)
			queue_free()
			return
	queue_redraw()


func _try_hit() -> void:
	if _hit_done:
		return
	for body in get_overlapping_bodies():
		var hero := body as PlayerPlatformer
		if hero != null and hero.is_alive() and hero.take_damage(damage):
			_hit_done = true
			return


func _draw() -> void:
	if not _falling:                                   # aviso: marca fina do céu até o chão + poeira
		var local_ground := ground_y - global_position.y
		var pulse := 0.35 + 0.35 * sin(_t * 18.0)
		draw_line(Vector2(0.0, 0.0), Vector2(0.0, local_ground), Color(1.0, 0.55, 0.2, pulse), 6.0)
		draw_circle(Vector2(0.0, local_ground), 26.0, Color(1.0, 0.55, 0.2, pulse * 0.6))
		return
	var h := 240.0
	draw_colored_polygon(PackedVector2Array([Vector2(0, h / 2.0), Vector2(-29, -h * 0.2), Vector2(0, -h / 2.0), Vector2(29, -h * 0.2)]),
			Color(0.55, 0.33, 0.16))
	draw_colored_polygon(PackedVector2Array([Vector2(0, h * 0.4), Vector2(-14, -h * 0.15), Vector2(0, -h * 0.42), Vector2(14, -h * 0.15)]),
			Color(0.95, 0.78, 0.5))
