extends Area2D
## Bandeira de checkpoint. Use index 0, 1 e 2 (o último fica antes do chefe).
## O índice alcançado fica no GameState (salvo junto do progresso). Ao morrer, o "tentar de novo"
## recarrega a fase e o herói nasce no último checkpoint. Entrar no planeta de novo pela seleção
## de planetas começa do início.
##
## Visual: poste sem bandeira enquanto não foi pego; ao tocar, a bandeira aparece (quadros 3 → 0)
## e fica hasteada. A base do poste é apoiada sozinha no chão abaixo do checkpoint.

@export var index := 0
## Fase dona do checkpoint (chave no GameState). Igual ao level_id da MercuryLevel.
@export var level_id := "mercury"
@export var activated_sprite: Node2D  # opcional: algo que acende ao ativar
## Arte do poste (quadro 0 = bandeira cheia ... último = poste vazio). Vazio = sem arte.
@export var frame_pattern := "res://assets/objects/checkpoint_mercury/checkpoint_%02d.png"
@export var frame_count := 4
@export var flag_scale := 0.26
## Apoia a base do poste no chão (raio para baixo); desligue para usar a posição do nó.
@export var snap_to_floor := true

const FPS := 10.0
const POLE_X := 150.0     # centro do poste dentro do quadro (px)

var _activated := false
var _flag: Sprite2D
var _frames: Array[Texture2D] = []


func _ready() -> void:
	add_to_group("checkpoints")
	collision_layer = 0
	collision_mask = 2            # detecta o herói (camada 2, player)
	body_entered.connect(_on_body_entered)
	_build_flag()
	if GameState.get_checkpoint(level_id) >= index:
		_activate(false)


func _build_flag() -> void:
	if frame_pattern == "":
		return
	for i in frame_count:
		var tex := load(frame_pattern % i) as Texture2D
		if tex == null:
			push_error("Checkpoint: arte não encontrada (%s). Abra o projeto no editor para importar os PNGs." % (frame_pattern % i))
			return
		_frames.append(tex)
	_flag = Sprite2D.new()
	_flag.name = "Flag"
	_flag.z_index = 1             # na frente das camadas de terreno/cenário (que vêm depois na árvore)
	_flag.centered = false
	_flag.texture = _frames[frame_count - 1]
	_flag.offset = Vector2(-POLE_X, -_flag.texture.get_height())
	_flag.scale = Vector2(flag_scale, flag_scale)
	add_child(_flag)
	if snap_to_floor:
		_flag.visible = false     # aparece já apoiado no chão
		_snap_flag()


func _snap_flag() -> void:
	# Espera a física registrar as colisões do terreno: um raio logo no _ready não acha nada.
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree() or _flag == null:
		return
	var from := global_position + Vector2(0.0, -20.0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, 600.0), 1)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		_flag.global_position = hit["position"]
	_flag.visible = true


func _on_body_entered(body: Node2D) -> void:
	if _activated or not body.is_in_group("player"):
		return
	_activate(true)


func _activate(save: bool) -> void:
	_activated = true
	if save:
		GameState.set_checkpoint(level_id, index)
	if activated_sprite:
		activated_sprite.visible = true
	if _flag == null:
		return
	if not save:                  # já estava pego (recarregou a fase): bandeira hasteada direto
		_flag.texture = _frames[0]
		return
	for i in range(frame_count - 2, -1, -1):
		await get_tree().create_timer(1.0 / FPS).timeout
		_flag.texture = _frames[i]
