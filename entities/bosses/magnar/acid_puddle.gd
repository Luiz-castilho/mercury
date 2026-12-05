class_name AcidPuddle
extends Area2D
## Poça tóxica deixada pelo cuspe ácido do MAGNAR. Quem pisa (ou encosta) nela leva dano.
## Dura alguns segundos e some devagar. No máximo 4 poças ao mesmo tempo (a mais antiga some).

const MAX_ALIVE := 4
static var _alive: Array = []

var lifetime: float = 7.0
var _t: float = 0.0
var _sprite: Sprite2D
var _frames: Array[Texture2D] = []


static func spawn(parent: Node, x: float, ground_y: float, life: float) -> AcidPuddle:
	_alive = _alive.filter(func(p: Variant) -> bool: return is_instance_valid(p))
	while _alive.size() >= MAX_ALIVE:
		var oldest: Variant = _alive.pop_front()
		if is_instance_valid(oldest):
			(oldest as Node).queue_free()
	var puddle := AcidPuddle.new()
	puddle.position = Vector2(x, ground_y)
	puddle.lifetime = life
	parent.add_child(puddle)
	_alive.append(puddle)
	return puddle


func _ready() -> void:
	add_to_group(BossHazards.GROUP)
	collision_layer = 0
	collision_mask = 2
	for i in 7:
		_frames.append(load("res://assets/characters/bosses/magnar/acid_%d.png" % i) as Texture2D)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(150.0, 30.0)
	shape.shape = rect
	shape.position = Vector2(0.0, -15.0)
	add_child(shape)
	_sprite = Sprite2D.new()
	_sprite.centered = false
	add_child(_sprite)
	z_index = -1
	_set_frame(0)


func _set_frame(i: int) -> void:
	var tex := _frames[i]
	_sprite.texture = tex
	var w := minf(float(tex.get_width()), 230.0)
	_sprite.scale = Vector2(w / float(tex.get_width()), w / float(tex.get_width()))
	_sprite.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height() + 8.0)


func _process(delta: float) -> void:
	_t += delta
	var n := int(_t * 10.0)
	_set_frame(n if n < 3 else 3 + (n - 3) % 4)           # cresce (3 quadros) e depois borbulha em loop
	if _t > lifetime - 1.0:
		modulate.a = clampf(lifetime - _t, 0.0, 1.0)
	if _t >= lifetime:
		queue_free()


func _physics_process(_delta: float) -> void:
	if _t < 0.25:
		return                                              # ainda "espirrando": dá um instante para reagir
	for body in get_overlapping_bodies():
		var hero := body as PlayerPlatformer
		if hero != null:
			hero.take_hit(1, global_position.x)
