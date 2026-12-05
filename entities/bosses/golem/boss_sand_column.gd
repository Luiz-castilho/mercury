class_name BossSandColumn
extends Area2D
## Rajada VERTICAL de areia do chute (sobe do chão ~130 px). Aparece, fica `life` s e some. Dano 1 (uma vez).
## A contrajogada é SALTAR antes: a coluna é baixa e curta.

@export var size: Vector2 = Vector2(110.0, 130.0)
@export var life: float = 0.55
@export var damage: int = 1

var _t: float = 0.0
var _hit_done: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var s := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	s.shape = rect
	s.position = Vector2(0.0, -size.y / 2.0)          # origem = chão
	add_child(s)
	z_index = 6


func _physics_process(delta: float) -> void:
	_t += delta
	if not _hit_done:
		for body in get_overlapping_bodies():
			var hero := body as PlayerPlatformer
			if hero != null and hero.is_alive() and not hero.is_anchored() and hero.take_damage(damage):
				_hit_done = true
				hero.launch(500.0)
				break
	if _t >= life:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var grow := clampf(_t / 0.12, 0.0, 1.0)             # sobe rápido
	var fade := clampf((life - _t) / 0.18, 0.0, 1.0)
	var h := size.y * grow
	var w := size.x * 0.5
	var c := Color(0.62, 0.38, 0.18, fade)
	draw_colored_polygon(PackedVector2Array([Vector2(-w, 0), Vector2(-w * 0.55, -h), Vector2(0, -h * 1.05), Vector2(w * 0.55, -h), Vector2(w, 0)]), c)
	draw_colored_polygon(PackedVector2Array([Vector2(-w * 0.5, 0), Vector2(-w * 0.25, -h * 0.9), Vector2(w * 0.25, -h * 0.9), Vector2(w * 0.5, 0)]),
			Color(0.96, 0.8, 0.52, fade))
