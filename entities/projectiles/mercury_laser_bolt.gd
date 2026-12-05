class_name MercuryLaserBolt
extends Node2D
## Tiro da pistola de laser (Godot 4.x). Criado pelo player.gd; não precisa de cena.
## Anda em linha reta e, a cada quadro, faz um raio do ponto anterior até o novo
## (assim não atravessa nada mesmo sendo rápido).
## - Acerta qualquer coisa com take_damage(): inimigos, chefe (respeita as
##   janelas de vulnerabilidade dele) e baterias.
## - Para em paredes e no chão (camada 1, world). Atravessa objetos sem take_damage
##   que não sejam chão (cristais, gatilhos, a barreira invisível que só segura inimigos).

@export var speed := 1100.0
@export var max_distance := 650.0
@export var damage := 1
## Camadas que o tiro testa (etapa 2): 1 world + 3 enemy (valor 4) + 7 breakable (valor 64).
@export_flags_2d_physics var hit_mask := 1 | 4 | 64
@export var color := Color("5ad1ff")
## "Espessura" do tiro para acertar: testa três raios paralelos (centro e ±metade).
## Ajuda a acertar inimigos baixos, como os besouros.
@export var hit_thickness := 16.0

var direction := Vector2.RIGHT
var shooter: Node2D  # quem atirou (o tiro ignora)

var _travelled := 0.0
var _dead := false


func _ready() -> void:
	z_index = 5
	rotation = direction.angle()


func _physics_process(delta: float) -> void:
	if _dead:
		return
	var step := direction * speed * delta
	var from := global_position
	var to := from + step
	var hit := {}
	var best := INF
	var side := direction.orthogonal() * (hit_thickness / 2.0)
	for o in [Vector2.ZERO, side, -side]:
		var h := _cast(from + o, to + o)
		if not h.is_empty():
			var dist: float = (h.position - (from + o)).length()
			if dist < best:
				best = dist
				h.position -= o
				hit = h
	if not hit.is_empty():
		global_position = hit.position
		var target := _damage_receiver(hit.collider)
		if target:
			target.take_damage(damage, from)
		_explode(hit.normal)
		return
	global_position = to
	_travelled += step.length()
	if _travelled >= max_distance:
		_fade_out()


func _cast(from: Vector2, to: Vector2) -> Dictionary:
	var space := get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(from, to, hit_mask)
	query.collide_with_areas = true
	var exclude: Array[RID] = []
	if shooter is CollisionObject2D:
		exclude.append(shooter.get_rid())
	for _i in 6:
		query.exclude = exclude
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return {}
		# Sem dano e sem ser chão (áreas, barreira de inimigos na camada 7) não seguram o tiro.
		if _damage_receiver(hit.collider) == null and _passes_through(hit.collider):
			exclude.append(hit.rid)
			continue
		return hit
	return {}


func _passes_through(collider: Object) -> bool:
	if collider is Area2D:
		return true
	return collider is CollisionObject2D and (collider.collision_layer & 1) == 0


## Sobe alguns níveis procurando quem tem take_damage (o colisor pode ser um filho).
func _damage_receiver(node: Object) -> Node:
	var n := node as Node
	for _i in 3:
		if n == null:
			return null
		if n == shooter:
			return null
		if n.has_method("take_damage"):
			return n
		n = n.get_parent()
	return null


func _draw() -> void:
	# Feixe curto com brilho (desenhado por código, sem arte).
	draw_line(Vector2(-34, 0), Vector2(6, 0), Color(color, 0.25), 12.0)
	draw_line(Vector2(-28, 0), Vector2(4, 0), Color(color, 0.7), 6.0)
	draw_line(Vector2(-22, 0), Vector2(2, 0), Color(1, 1, 1, 0.95), 2.5)
	draw_circle(Vector2(4, 0), 4.0, Color(1, 1, 1, 0.9))


func _explode(normal: Vector2) -> void:
	_dead = true
	var sparks := CPUParticles2D.new()
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = 12
	sparks.lifetime = 0.25
	sparks.direction = normal if normal != Vector2.ZERO else -direction
	sparks.spread = 70.0
	sparks.gravity = Vector2.ZERO
	sparks.initial_velocity_min = 120.0
	sparks.initial_velocity_max = 260.0
	sparks.scale_amount_min = 2.0
	sparks.scale_amount_max = 3.5
	sparks.color = color.lightened(0.3)
	get_parent().add_child(sparks)
	sparks.global_position = global_position
	sparks.emitting = true
	sparks.finished.connect(sparks.queue_free)
	queue_free()


func _fade_out() -> void:
	_dead = true
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.08)
	tween.tween_callback(queue_free)
