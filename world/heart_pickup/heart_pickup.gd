class_name HeartPickup
extends Area2D
## Coração: recupera 1 de vida do astronauta. Só é pego se ele estiver machucado (senão fica esperando).
## Animação: aparece (brilhos) -> pulsa em loop -> some em brilhos ao ser pego.

signal collected

const SPAWN := [0, 1, 2, 3, 4, 5]
const LOOP := [6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17]
const VANISH := [18, 19, 20, 21, 22, 23]
const FPS := 12.0

var _frames: Array[Texture2D] = []
var _sprite: Sprite2D
var _t: float = 0.0
var _taken: bool = false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	for i in 24:
		_frames.append(load("res://assets/objects/heart/heart_%02d.png" % i) as Texture2D)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 34.0
	shape.shape = circle
	add_child(shape)
	_sprite = Sprite2D.new()
	_sprite.texture = _frames[0]
	add_child(_sprite)


func _process(delta: float) -> void:
	if _taken:
		return
	_t += delta
	var n := int(_t * FPS)
	if n < SPAWN.size():
		_sprite.texture = _frames[SPAWN[n]]
	else:
		_sprite.texture = _frames[LOOP[(n - SPAWN.size()) % LOOP.size()]]
	_sprite.position.y = sin(_t * 2.6) * 6.0


func _physics_process(_delta: float) -> void:
	if _taken:
		return
	for body in get_overlapping_bodies():
		var hero := body as PlayerPlatformer
		if hero != null and hero.health.heal(1):
			_collect()
			return


func _collect() -> void:
	_taken = true
	collected.emit()
	for i in VANISH.size():
		_sprite.texture = _frames[VANISH[i]]
		await get_tree().create_timer(1.0 / FPS).timeout
	queue_free()
