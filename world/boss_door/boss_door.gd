class_name BossDoor
extends StaticBody2D
## Porta da sala do chefe (Godot 4.x). StaticBody2D com um CollisionShape2D
## (retângulo alto, do tamanho da passagem) e um Sprite2D. Fechada ela bloqueia
## a passagem; aberta libera. Quem controla é o boss_room.gd.
##
## Com "door_frames" (tira com os quadros lado a lado: fechada → ... → aberta),
## a porta anima no lugar: abrir toca os quadros em ordem, fechar toca ao contrário.
## Sem "door_frames", faz o comportamento antigo: desliza por "open_offset".

## true: a porta começa fechada (ex.: a porta de saída, que abre quando o chefe cai).
@export var start_closed := false

@export_group("Arte animada")
@export var door_frames: Texture2D
@export var frame_count := 4
## Tempo de cada quadro da animação de abrir/fechar.
@export var frame_time := 0.08
## Altura da arte na tela (a base da arte fica na base da passagem).
@export var art_height := 230.0
## Ajuste fino da posição da arte em relação à passagem.
@export var art_offset := Vector2(-4, 0)
## Espelha a arte (use na porta do lado direito, com o pilar na parede).
@export var flip_h := false

@export_group("Sem arte (desliza)")
## Quanto a porta se desloca ao abrir (para cima, por padrão).
@export var open_offset := Vector2(0.0, -192.0)
@export var move_time := 0.5

var is_closed := false

var _closed_position := Vector2.ZERO
var _sprite: Sprite2D
var _shape: CollisionShape2D
var _tween: Tween


func _ready() -> void:
	_closed_position = position
	_shape = get_node_or_null("CollisionShape2D") as CollisionShape2D
	is_closed = start_closed
	if door_frames:
		_setup_sprite()
		_show_frame(0 if is_closed else frame_count - 1)
		_set_blocking(is_closed)
	elif not start_closed:
		position = _closed_position + open_offset


func close() -> void:
	is_closed = true
	if door_frames:
		_set_blocking(true)
		_animate(frame_count - 1, 0)
	else:
		_move_to(_closed_position)


func open() -> void:
	is_closed = false
	if door_frames:
		_animate(0, frame_count - 1)
		# libera a passagem quando os painéis já começaram a recolher
		get_tree().create_timer(frame_time * 1.5).timeout.connect(func():
			if not is_closed:
				_set_blocking(false))
	else:
		_move_to(_closed_position + open_offset)


func _setup_sprite() -> void:
	_sprite = get_node_or_null("Sprite2D") as Sprite2D
	if _sprite == null:
		_sprite = Sprite2D.new()
		add_child(_sprite)
	_sprite.texture = door_frames
	_sprite.hframes = frame_count
	_sprite.flip_h = flip_h
	var frame_size := Vector2(door_frames.get_width() / float(frame_count), door_frames.get_height())
	var s := art_height / frame_size.y
	_sprite.scale = Vector2(s, s)
	var bottom := 96.0  # metade da altura da passagem
	if _shape and _shape.shape is RectangleShape2D:
		bottom = _shape.position.y + (_shape.shape as RectangleShape2D).size.y / 2.0
	_sprite.position = Vector2(art_offset.x, bottom - art_height / 2.0 + art_offset.y)


func _show_frame(index: int) -> void:
	if _sprite:
		_sprite.frame = clampi(index, 0, frame_count - 1)


func _animate(from: int, to: int) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	var step := 1 if to >= from else -1
	for i in range(from, to + step, step):
		_tween.tween_callback(_show_frame.bind(i))
		_tween.tween_interval(frame_time)


func _set_blocking(on: bool) -> void:
	if _shape:
		_shape.set_deferred("disabled", not on)


func _move_to(target: Vector2) -> void:
	create_tween().tween_property(self, "position", target, move_time)
