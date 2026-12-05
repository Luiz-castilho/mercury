class_name LavaVent
extends Node2D
## Gêiser de lava (arte nova). Ciclo: calmo -> AVISO (borbulha e treme) -> ERUPÇÃO (coluna de lava) -> baixa.
## Só machuca durante a erupção. A posição do nó é a BASE do gêiser (chão).

@export var idle_time: float = 2.6
@export var warn_time: float = 0.9
@export var erupt_time: float = 1.2
@export var settle_time: float = 0.7
@export var column_width: float = 90.0
@export var phase: float = 0.0                 ## deslocamento no ciclo (para os gêiseres não sincronizarem)

enum Phase { IDLE, WARN, ERUPT, SETTLE }

const FRAME_COUNT := 8
## Altura (px) da coluna que machuca em cada quadro da erupção (quadros 3, 4 e 5).
const DAMAGE_HEIGHT := {3: 260.0, 4: 330.0, 5: 320.0}

var _frames: Array[Texture2D] = []
var _sprite: Sprite2D
var _t: float = 0.0
var _zone: Area2D
var _shape: CollisionShape2D
var _rect: RectangleShape2D
var _state: Phase = Phase.IDLE


func _ready() -> void:
	for i in FRAME_COUNT:
		_frames.append(load("res://assets/environments/venus/geyser/geyser_%02d.png" % i) as Texture2D)
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.texture = _frames[0]
	_sprite.offset = Vector2(-150.0, -350.0)      # base do quadro encostada no chão (afunda 10 px)
	z_index = -1                                    # atrás do terreno: a parte afundada some no chão
	add_child(_sprite)
	_t = phase
	_zone = Area2D.new()
	_zone.collision_layer = 0
	_zone.collision_mask = 2
	_rect = RectangleShape2D.new()
	_rect.size = Vector2(column_width, 100.0)
	_shape = CollisionShape2D.new()
	_shape.shape = _rect
	_shape.disabled = true
	_zone.add_child(_shape)
	add_child(_zone)


func _physics_process(delta: float) -> void:
	_t += delta
	var cycle := idle_time + warn_time + erupt_time + settle_time
	var m := fmod(_t, cycle)
	var frame := 0
	var damage_h := 0.0
	if m < idle_time:
		_state = Phase.IDLE
	elif m < idle_time + warn_time:
		_state = Phase.WARN
		frame = 1 if int(m * 9.0) % 2 == 0 else 0
		_sprite.position.x = sin(_t * 70.0) * 2.0
	elif m < idle_time + warn_time + erupt_time:
		_state = Phase.ERUPT
		var e := (m - idle_time - warn_time) / erupt_time
		var seq := [2, 3, 4, 5, 4, 5]
		frame = seq[mini(int(e * seq.size()), seq.size() - 1)]
		damage_h = DAMAGE_HEIGHT.get(frame, 0.0)
	else:
		_state = Phase.SETTLE
		var e2 := (m - idle_time - warn_time - erupt_time) / settle_time
		frame = 6 if e2 < 0.5 else 7
	if _state != Phase.WARN:
		_sprite.position.x = 0.0
	_sprite.texture = _frames[frame]
	if damage_h > 0.0:
		_rect.size = Vector2(column_width, damage_h)
		_shape.position = Vector2(0.0, -damage_h * 0.5)
		_shape.disabled = false
		for body in _zone.get_overlapping_bodies():
			var hero := body as PlayerPlatformer
			if hero != null:
				hero.take_hit(1, global_position.x)
	else:
		_shape.disabled = true
