class_name LightningStrike
extends Node2D
## Raio aleatório da luta com o MAGNAR: avisa com uma linha tremida e uma marca amarela no chão (~1 s),
## depois cai. Quem estiver embaixo leva dano e fica PARALISADO por um instante. O escudo de plasma bloqueia.

const WARN_TIME := 1.0
const STRIKE_TIME := 0.35
const SFX: AudioStream = preload("res://assets/audio/sfx/thunder.wav")

var ground_y: float = 900.0
var top_y: float = -400.0
var paralysis: float = 1.3
var _t: float = 0.0
var _bolt: PackedVector2Array = PackedVector2Array()
var _zone: Area2D
var _shape: CollisionShape2D
var _struck: bool = false
var _hit_done: bool = false


static func spawn(parent: Node, x: float, ground: float) -> LightningStrike:
	var strike := LightningStrike.new()
	strike.position = Vector2(x, 0.0)
	strike.ground_y = ground
	strike.top_y = ground - 1200.0
	parent.add_child(strike)
	var marker := GroundMarker.new()
	marker.position = Vector2(x, ground)
	marker.life = WARN_TIME + 0.05
	marker.radius = 60.0
	marker.tint = Color(1.0, 0.95, 0.3)
	parent.add_child(marker)
	return strike


func _ready() -> void:
	add_to_group(BossHazards.GROUP)
	z_index = 20
	_zone = Area2D.new()
	_zone.collision_layer = 0
	_zone.collision_mask = 2
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(100.0, ground_y - top_y)
	_shape.shape = rect
	_shape.position = Vector2(0.0, (top_y + ground_y) * 0.5)
	_shape.disabled = true
	_zone.add_child(_shape)
	add_child(_zone)


func _process(delta: float) -> void:
	_t += delta
	if not _struck and _t >= WARN_TIME:
		_struck = true
		_make_bolt()
		_shape.disabled = false
		var audio := AudioStreamPlayer.new()
		audio.stream = SFX
		audio.volume_db = 0.0
		add_child(audio)
		audio.play()
		var hero := get_tree().get_first_node_in_group(&"player") as PlayerPlatformer
		if hero != null:
			hero.camera.shake(9.0, 0.3)
	if _t >= WARN_TIME + STRIKE_TIME:
		queue_free()
	queue_redraw()


func _physics_process(_delta: float) -> void:
	if not _struck or _hit_done or _t > WARN_TIME + 0.2:
		return
	for body in _zone.get_overlapping_bodies():
		var hero := body as PlayerPlatformer
		if hero != null:
			_hit_done = true
			if hero.take_hit(1, global_position.x):          # o escudo bloqueia: sem dano e sem paralisia
				hero.paralyze(paralysis)


func _make_bolt() -> void:
	_bolt = PackedVector2Array()
	var y := top_y
	var x := 0.0
	while y < ground_y:
		_bolt.append(Vector2(x, y))
		y += randf_range(50.0, 90.0)
		x = randf_range(-45.0, 45.0)
	_bolt.append(Vector2(0.0, ground_y))


func _draw() -> void:
	if not _struck:                                          # aviso: linha amarela tremida
		var a := 0.25 + 0.35 * sin(_t * 30.0)
		var shake := sin(_t * 70.0) * 3.0
		draw_line(Vector2(shake, ground_y - 700.0), Vector2(-shake, ground_y), Color(1.0, 0.95, 0.4, a), 3.0)
		return
	var k := 1.0 - (_t - WARN_TIME) / STRIKE_TIME
	draw_polyline(_bolt, Color(1.0, 0.9, 0.3, 0.45 * k), 34.0)
	draw_polyline(_bolt, Color(1.0, 1.0, 0.8, 0.9 * k), 14.0)
	draw_polyline(_bolt, Color(1.0, 1.0, 1.0, k), 5.0)
