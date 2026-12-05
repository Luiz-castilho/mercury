extends RefCounted
## Ajuda os inimigos a não se jogarem de bordas nem em espinhos (Godot 4.x).
## Uso (no script do inimigo):
##   const Safety = preload("res://entities/enemies/enemy_safety.gd")
##   if Safety.unsafe_ahead(self, facing): virar / parar
##
## "Perigo à frente" = sem chão logo adiante (borda) OU um espinho/vão no caminho.
## Espinhos e vãos são as áreas com spikes.gd (elas entram no grupo "hazard").

## Distância à frente do corpo que é testada.
const LOOK_AHEAD := 28.0
## Profundidade máxima de "degrau" que o inimigo aceita descer.
const MAX_DROP := 48.0
## Camada de chão (etapa 2): 1 world (o chão e as plataformas de Mercúrio ficam nela).
const FLOOR_MASK := 1


static func unsafe_ahead(body: CharacterBody2D, facing: int) -> bool:
	if not body.is_on_floor():
		return false
	var rect := _body_rect(body)
	var front_x := (rect.end.x if facing > 0 else rect.position.x) + facing * LOOK_AHEAD
	var feet_y := rect.end.y
	# 1) borda: raio para baixo logo à frente
	var space := body.get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(
		Vector2(front_x, feet_y - 6.0), Vector2(front_x, feet_y + MAX_DROP), FLOOR_MASK)
	query.exclude = [body.get_rid()]
	if space.intersect_ray(query).is_empty():
		return true
	# 2) espinhos / vãos à frente (na altura dos pés)
	var probe := Rect2(Vector2(minf(front_x, rect.get_center().x), feet_y - rect.size.y * 0.5),
		Vector2(absf(front_x - rect.get_center().x), rect.size.y * 0.5 + 12.0))
	for hazard in body.get_tree().get_nodes_in_group("hazard"):
		var h := _area_rect(hazard)
		if h.size != Vector2.ZERO and h.intersects(probe):
			return true
	return false


static func _body_rect(body: Node2D) -> Rect2:
	for child in body.get_children():
		if child is CollisionShape2D and child.shape:
			var r: Rect2 = child.shape.get_rect()
			var gt: Transform2D = child.global_transform
			return Rect2(gt * r.position, r.size * gt.get_scale().abs()).abs()
	return Rect2(body.global_position - Vector2(16, 16), Vector2(32, 32))


static func _area_rect(area: Node) -> Rect2:
	for child in area.get_children():
		if child is CollisionShape2D and child.shape and not child.disabled:
			var r: Rect2 = child.shape.get_rect()
			var gt: Transform2D = child.global_transform
			return Rect2(gt * r.position, r.size * gt.get_scale().abs()).abs()
	return Rect2()
