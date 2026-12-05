class_name PlasmaShot
extends Area2D
## Projétil de plasma do CANHÃO DE ENERGIA. Muito forte; causa dano em dobro no "núcleo exposto" do MAGNAR.

var direction: float = 1.0
var speed: float = 1150.0
var damage: int = 8
var _t: float = 0.0


static func fire(parent: Node, from: Vector2, dir: float, dmg: int = 8) -> PlasmaShot:
	var shot := PlasmaShot.new()
	shot.position = from
	shot.direction = dir
	shot.damage = dmg
	parent.add_child(shot)
	return shot


func _ready() -> void:
	collision_layer = 0
	collision_mask = 69                     # cenário (1) + inimigos (4) + baterias de Mercúrio (64)
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 30.0
	shape.shape = circle
	add_child(shape)
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	_t += delta
	position.x += direction * speed * delta
	queue_redraw()
	if _t > 2.2:
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	var receiver := Damage.resolve(body, false)           # inimigos de Mercúrio (take_damage no corpo)
	if receiver != null and not receiver is Hurtbox:
		Damage.deal(receiver, damage, global_position)
	if receiver == null or not receiver is Hurtbox:
		queue_free()


func _on_area_entered(area: Area2D) -> void:
	var target := area as Hurtbox
	if target == null:
		var receiver := Damage.resolve(area, false)       # baterias do chefe de Mercúrio
		if receiver != null and Damage.deal(receiver, damage, global_position):
			queue_free()
		return
	if (target.collision_layer & Damage.BREAKABLE_LAYER) != 0:
		return
	var dmg := damage
	var owner_node := area.get_parent()
	if owner_node != null and owner_node.get("core_exposed") == true:
		dmg *= 2                                  # acertou o núcleo exposto
	if target.receive_hit(dmg):
		queue_free()


func _draw() -> void:
	for i in 6:                                    # rastro
		var k := float(i) / 6.0
		draw_circle(Vector2(-direction * i * 22.0, 0.0), 26.0 * (1.0 - k * 0.6), Color(0.4, 0.8, 1.0, 0.35 * (1.0 - k)))
	draw_circle(Vector2.ZERO, 30.0 + sin(_t * 40.0) * 3.0, Color(0.3, 0.7, 1.0, 0.5))
	draw_circle(Vector2.ZERO, 20.0, Color(0.7, 0.95, 1.0))
	draw_circle(Vector2.ZERO, 11.0, Color.WHITE)
