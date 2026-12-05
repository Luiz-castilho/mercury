class_name BossRegion
extends Area2D
## UMA REGIÃO DE COLISÃO do chefe (cabeça, braço, mão, pé...). É um Area2D comum com um papel (`kind`).
## Cada região é FILHA DO OSSO que ela representa (Torso, ArmFront, Hand, LegFront...). Como a animação do
## chefe gira/move os ossos, as regiões acompanham SOZINHAS: não existe código de "sincronizar hitbox".
## (Veja o README desta pasta: seção "Sistema de colisões".)
##
##  ARMOR  = só existe para o corpo ter volume/ser reconhecível. Não machuca, não é machucada.
##  DAMAGE = machuca o herói enquanto `active` for true (1 golpe por ativação). O código de ataque liga/desliga.
##  PARRY  = região que o golpe de ESPADA do herói pode "bater" (defender). Detectado por `hero_melee_overlaps`.
##
## Pontos FRACOS (os que o herói consegue ferir) NÃO usam esta classe: são nós `Hurtbox` normais do projeto,
## ligados ao HealthComponent do chefe, e o chefe liga/desliga `enabled` conforme a janela de vulnerabilidade.

enum Kind { ARMOR, DAMAGE, PARRY }

signal hero_hit(hero: PlayerPlatformer, region: BossRegion)

@export var kind: Kind = Kind.ARMOR
@export var damage: int = 1
@export var push_speed: float = 900.0
@export var ignore_anchored: bool = true      ## herói pendurado no gancho não é atingido (regra do jogo)

var active: bool = false:
	set(value):
		active = value
		set_physics_process(kind == Kind.DAMAGE and value)


func _ready() -> void:
	# Camadas: 1 world, 2 player, 3 enemy(valor 4)... PARRY fica na camada 4 (valor 4) para a espada "ver".
	collision_layer = 4 if kind == Kind.PARRY else 0
	collision_mask = 2 if kind == Kind.DAMAGE else 0
	monitoring = kind == Kind.DAMAGE
	monitorable = kind == Kind.PARRY
	set_physics_process(false)


func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		var hero := body as PlayerPlatformer
		if hero == null or not hero.is_alive():
			continue
		if ignore_anchored and hero.is_anchored():
			continue
		if hero.take_damage(damage):                      # false = invulnerável: tenta de novo no próximo quadro
			var away := signf(hero.global_position.x - global_position.x)
			hero.apply_push((away if away != 0.0 else 1.0) * push_speed)
			hero_hit.emit(hero, self)
			active = false
			return


## true se o golpe de espada do herói (SpearHitbox, ligado) está encostando nesta região.
func hero_melee_overlaps(hero: PlayerPlatformer) -> bool:
	var melee := hero.get_node_or_null("SpearHitbox") as Area2D
	return melee != null and melee.monitoring and melee.overlaps_area(self)


## Centro da região no mundo (útil para pontaria/efeitos).
func world_center() -> Vector2:
	var shape_node := get_node_or_null("CollisionShape2D") as CollisionShape2D
	return shape_node.global_position if shape_node != null else global_position


# ---------------------------------------------------------------------------------------------
# EXEMPLOS DIDÁTICOS (não são usados pelo jogo). Alternativas ao Area2D+shape explicadas no README.
# ---------------------------------------------------------------------------------------------

## ALTERNATIVA 1 — hitbox POLIGONAL: troque o RectangleShape2D por um ConvexPolygonShape2D / CollisionPolygon2D.
## Aqui um exemplo de testar um ponto contra um polígono em coordenadas do mundo (sem física).
func example_point_in_polygon(world_point: Vector2, polygon_local: PackedVector2Array) -> bool:
	return Geometry2D.is_point_in_polygon(to_local(world_point), polygon_local)


## ALTERNATIVA 2 — máscara por PIXEL: vale o pixel opaco do sprite naquele ponto. Barato para poucos testes
## (ex.: "o laser acertou o corpo?"), mas NÃO substitui colisão física e não funciona com o desenho provisório.
func example_pixel_hit(world_point: Vector2, image: Image, sprite_origin: Vector2) -> bool:
	var px := Vector2i(to_local(world_point) - sprite_origin)
	if px.x < 0 or px.y < 0 or px.x >= image.get_width() or px.y >= image.get_height():
		return false
	return image.get_pixelv(px).a > 0.5
