class_name SandBurst
extends Node2D
## Explosão de areia de uso geral (impacto da rajada do golem, pisadas e socos do chefe...).
## Uso:  SandBurst.spawn(get_parent(), posicao_global, 80, 70.0, 600.0, 1.4)
## É um CPUParticles2D criado em código (sem textura: quadradinhos coloridos) que se apaga sozinho.

const SAND_COLORS: Array[Color] = [Color(0.86, 0.62, 0.34), Color(0.74, 0.5, 0.26), Color(0.93, 0.74, 0.46)]


## amount = partículas | spread = abertura do leque (graus) | power = velocidade (px/s) | size = escala dos grãos
static func spawn(host: Node, pos: Vector2, amount: int = 60, spread: float = 70.0,
		power: float = 500.0, size: float = 1.0, direction: Vector2 = Vector2.UP) -> void:
	if host == null or not host.is_inside_tree():
		return
	var p := CPUParticles2D.new()
	p.amount = amount
	p.lifetime = 0.9
	p.one_shot = true
	p.explosiveness = 0.95
	p.direction = direction
	p.spread = spread
	p.initial_velocity_min = power * 0.45
	p.initial_velocity_max = power
	p.gravity = Vector2(0.0, 1300.0)
	p.scale_amount_min = 5.0 * size
	p.scale_amount_max = 13.0 * size
	p.color = SAND_COLORS[randi() % SAND_COLORS.size()]
	p.z_index = 6
	host.add_child(p)
	p.global_position = pos
	p.emitting = true
	var timer := host.get_tree().create_timer(p.lifetime + 0.3)
	timer.timeout.connect(p.queue_free)
