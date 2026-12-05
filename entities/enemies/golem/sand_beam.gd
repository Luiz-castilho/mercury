class_name SandBeam
extends Area2D
## RAJADA CONTÍNUA de areia do golem (estilo Kamehameha). Substitui o antigo SandBlast (projétil/faixa).
##
## Nasce na boca do golem, ESTENDE-SE progressivamente na direção em que ele mira e ENGROSSA enquanto
## avança (cunha). Fica `hold_time` s no comprimento máximo e some. Muito densa: 3 camadas de cor + grãos
## correndo para a frente + borda irregular. Ao atingir o herói: dano, empurrão e uma explosão de areia
## extra no ponto de impacto.
## DEFESA (regra antiga mantida): quem está PENDURADO pelo gancho nunca é atingido.
##
## Geometria (espaço local, origem = PÉS do golem, +x = direção do disparo, y negativo = para cima):
##   boca = faixa de y [-mouth_top, -mouth_bottom] em x = 0;  ponta = faixa [-thickness*k, 0] em x = length.

@export var max_length: float = 2600.0
@export var thickness: float = 300.0          ## altura da ponta (do chão para cima) quando totalmente aberta
@export var mouth_top: float = 200.0          ## altura da boca (borda de cima)
@export var mouth_bottom: float = 110.0       ## altura da boca (borda de baixo)
@export var grow_time: float = 0.9            ## tempo até chegar ao comprimento máximo
@export var hold_time: float = 1.6
@export var fade_out: float = 0.35
@export var damage: int = 1
@export var push_speed: float = 900.0
@export var grain_count: int = 170

## Duração total em que está ativa (o golem usa para a duração do tremor de tela).
var jet_time: float:
	get:
		return grow_time + hold_time

@onready var _shape: CollisionShape2D = $CollisionShape2D

var _dir: float = 1.0
var _t: float = 0.0
var _length: float = 0.0
var _k: float = 0.0                           # 0..1: quanto já abriu
var _hit_done: bool = false
var _grains: Array[Vector3] = []              # x = fase 0..1 ao longo do jato, y = altura relativa 0..1, z = tamanho


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_shape.shape = ConvexPolygonShape2D.new()
	_update_shape()
	for i in grain_count:
		_grains.append(Vector3(randf(), randf(), randf_range(3.0, 9.0)))


## feet_position = pés do golem. direction_x = +1 (direita) ou -1 (esquerda).
func start(feet_position: Vector2, direction_x: float) -> void:
	global_position = feet_position
	_dir = direction_x if direction_x != 0.0 else 1.0
	var hero := get_tree().get_first_node_in_group(&"hero") as PlayerPlatformer
	if hero != null and hero.is_anchored():
		EventBus.toast_requested.emit("Você se segurou!")


func _physics_process(delta: float) -> void:
	_t += delta
	var total := grow_time + hold_time
	_k = clampf(_t / grow_time, 0.0, 1.0)
	_length = max_length * (1.0 - pow(1.0 - _k, 2.5))         # arranca rápido e desacelera na ponta
	if _t <= total:
		_update_shape()
		_try_hit()
	elif _t > total + fade_out:
		queue_free()
		return
	modulate.a = 1.0 if _t <= total else 1.0 - (_t - total) / fade_out
	queue_redraw()


## Polígono do jato (4 pontos): é o MESMO usado na colisão e no desenho.
func _outline() -> PackedVector2Array:
	var tip_top := -thickness * _k
	var l := maxf(_length, 8.0) * _dir
	return PackedVector2Array([Vector2(0, -mouth_top), Vector2(l, tip_top), Vector2(l, 0.0), Vector2(0, -mouth_bottom)])


func _update_shape() -> void:
	var pts := _outline()
	if _dir < 0.0:
		pts.reverse()                                           # mantém o sentido horário (polígono convexo válido)
	(_shape.shape as ConvexPolygonShape2D).points = pts


func _try_hit() -> void:
	if _hit_done:
		return
	for body in get_overlapping_bodies():
		var hero := body as PlayerPlatformer
		if hero == null or not hero.is_alive() or hero.is_anchored():
			continue
		if hero.take_damage(damage):                            # false = invulnerável: tenta de novo no próximo quadro
			hero.apply_push(_dir * push_speed)
			_hit_done = true
			var spot := hero.global_position + Vector2(0.0, -45.0)
			SandBurst.spawn(get_parent(), spot, 110, 90.0, 720.0, 1.5)            # areia espalhada no impacto
			SandBurst.spawn(get_parent(), spot, 60, 160.0, 420.0, 1.0, Vector2(_dir, -0.4))
			return


func _draw() -> void:
	var outer := _outline()
	var jag := PackedVector2Array()
	for p in outer:                                             # borda irregular (turbulência)
		jag.append(p + Vector2(randf_range(-6.0, 6.0), randf_range(-8.0, 8.0)))
	draw_colored_polygon(jag, Color(0.55, 0.33, 0.16, 0.95))                    # camada escura (borda)
	draw_colored_polygon(_shrink(outer, 0.72), Color(0.76, 0.52, 0.27, 1.0))    # miolo
	draw_colored_polygon(_shrink(outer, 0.38), Color(0.96, 0.8, 0.52, 1.0))     # núcleo claro e denso
	for g in _grains:                                           # grãos correndo para a frente
		var along := fposmod(g.x + _t * 1.6, 1.0)
		var x := along * _length * _dir
		var top := lerpf(-(mouth_top), -thickness * _k, along)
		var bot := lerpf(-mouth_bottom, 0.0, along)
		var y := lerpf(bot, top, g.y)
		draw_rect(Rect2(x, y, g.z * _dir, g.z * 0.7), Color(0.98, 0.86, 0.6, 0.85))


## Encolhe o polígono rumo à sua linha central (camadas internas mais claras).
func _shrink(poly: PackedVector2Array, factor: float) -> PackedVector2Array:
	var center := Vector2.ZERO
	for p in poly:
		center += p
	center /= float(poly.size())
	var out := PackedVector2Array()
	for p in poly:
		out.append(center + (p - center) * factor)
	return out
