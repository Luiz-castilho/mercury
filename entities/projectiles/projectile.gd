class_name Projectile
extends Area2D
## Projétil genérico: anda em linha reta e causa dano ao primeiro Hurtbox que tocar.
##
## Quem ele pode acertar é definido pelas COLLISION LAYERS na cena:
##   tiro do jogador:  layer = player_projectile (4), mask = enemy (3)
##   tiro inimigo:     layer = enemy_projectile (5), mask = player (2)

@export var speed: float = 1000.0
@export var damage: int = 1
@export var direction: Vector2 = Vector2.UP
## Tiros do herói: também acertam quem tem take_damage() (inimigos, chefe e baterias de Mercúrio).
@export var hits_take_damage: bool = false
## false = ignora os blocos de Marte que só quebram com a lança arremessada (Hurtbox na camada 7).
@export var breaks_blocks: bool = true

var _spent: bool = false


## Cria um projétil na árvore. Estático: qualquer um pode chamar sem ter referência.
## O projétil vai para um nó do grupo "projectile_container" (se a fase tiver um),
## para não se mover junto com quem atirou.
static func spawn(scene: PackedScene, tree: SceneTree, world_position: Vector2, dir: Vector2) -> Projectile:
	if scene == null:
		return null
	var projectile := scene.instantiate() as Projectile
	var parent: Node = tree.get_first_node_in_group(&"projectile_container")
	if parent == null:
		parent = tree.current_scene
	parent.add_child(projectile)
	projectile.global_position = world_position
	projectile.direction = dir.normalized()
	projectile.rotation = dir.angle() + PI / 2.0   # o desenho aponta para CIMA
	return projectile


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	# Saiu da tela? Remove (senão objetos se acumulam para sempre).
	# retângulo visível EM COORDENADAS DO MUNDO (a câmera da fase de plataforma rola)
	var visible_world: Rect2 = get_canvas_transform().affine_inverse() * get_viewport_rect()
	if not visible_world.grow(250.0).has_point(global_position):
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	if _spent:
		return
	var hurtbox := area as Hurtbox
	if hurtbox != null:
		if not breaks_blocks and (hurtbox.collision_layer & Damage.BREAKABLE_LAYER) != 0:
			return
		if hurtbox.receive_hit(damage):
			_spent = true
			queue_free()
		return
	if hits_take_damage:
		_try_take_damage(area)


func _try_take_damage(target: Node) -> void:
	var receiver := Damage.resolve(target, breaks_blocks)
	if receiver != null and not receiver is Hurtbox and Damage.deal(receiver, damage, global_position):
		_spent = true
		queue_free()


## Tiros que têm "world" na máscara (ex.: laser do astronauta, lança de Marte) somem ao bater no cenário.
## A remoção é ADIADA: se no mesmo quadro o tiro também tocou um Hurtbox, o acerto conta primeiro.
func _on_body_entered(body: Node2D) -> void:
	if _spent:
		return
	if hits_take_damage:
		_try_take_damage(body)
		if _spent:
			return
		# atravessa corpos que não são cenário nem inimigo (barreira invisível que só segura inimigos)
		if body is CollisionObject2D and ((body as CollisionObject2D).collision_layer & 5) == 0:
			return
	_despawn_if_unspent.call_deferred()


func _despawn_if_unspent() -> void:
	if not _spent and is_inside_tree():
		_spent = true
		queue_free()
