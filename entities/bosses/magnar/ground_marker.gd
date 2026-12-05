class_name GroundMarker
extends Node2D
## Aviso no chão (elipse pulsando) de onde vai cair uma bola de magma / emergir o boss.

var life: float = 1.0
var radius: float = 70.0
var tint: Color = Color(1.0, 0.45, 0.1)
var _t: float = 0.0


func _ready() -> void:
	add_to_group(BossHazards.GROUP)
	z_index = -1


func _process(delta: float) -> void:
	_t += delta
	life -= delta
	if life <= 0.0:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var a := 0.35 + 0.35 * sin(_t * 18.0)
	var pts := PackedVector2Array()
	for i in 24:
		pts.append(Vector2(cos(TAU * i / 24.0) * radius, sin(TAU * i / 24.0) * radius * 0.22))
	draw_colored_polygon(pts, Color(tint.r, tint.g, tint.b, a))
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(minf(tint.r + 0.3, 1.0), minf(tint.g + 0.4, 1.0), minf(tint.b + 0.4, 1.0), a + 0.2), 3.0)
