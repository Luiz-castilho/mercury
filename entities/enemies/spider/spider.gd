class_name Spider
extends CharacterBody2D
## Aranha de água e gelo (cuspida pelos gêiseres). A mordida dá 1 de dano e PARALISA o herói.
## attack_interval = tempo entre mordidas (AJUSTÁVEL). Paralisia 1 s => janela de revide =
## attack_interval - paralysis_time. Com 1.5 s sobram 0.5 s; aumente se estiver difícil.
## Ela pisca de amarelo um instante antes de morder (windup).

@export var required_kill: bool = false
@export var aggro_range: float = 1100.0
@export var move_speed: float = 220.0
@export var attack_range: float = 130.0
@export var windup: float = 0.3
@export var attack_interval: float = 1.5
@export var paralysis_time: float = 1.0
@export var damage: int = 1
@export var gravity: float = 1800.0

@onready var _health: HealthComponent = $HealthComponent
@onready var _visual = $Visual     # sem tipo: pode ser MonsterSprite ou o ShapeVisual antigo

var _hero: PlayerPlatformer
var _cooldown: float = 0.8


func _ready() -> void:
	add_to_group(&"enemies")
	if required_kill:
		add_to_group(&"must_kill")
	_health.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta
	if _hero == null or not is_instance_valid(_hero):
		_hero = get_tree().get_first_node_in_group(&"hero") as PlayerPlatformer
	_cooldown = maxf(0.0, _cooldown - delta)

	if _hero != null and _hero.is_alive():
		var dx := _hero.global_position.x - global_position.x
		var dist := absf(dx)
		if dist < aggro_range:
			_visual.scale.x = signf(dx) if dx != 0.0 else _visual.scale.x
			velocity.x = signf(dx) * move_speed if dist > attack_range * 0.8 else 0.0
			var in_range := dist <= attack_range and absf(_hero.global_position.y - global_position.y) < 120.0
			_visual.modulate = Color(1.0, 1.0, 0.5) if in_range and _cooldown <= windup else Color.WHITE
			if in_range and _cooldown <= 0.0:
				_bite()
		else:
			velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
	if _visual.has_method("play_anim") and not _visual.is_busy():     # ARTE
		_visual.play_anim(&"walk" if absf(velocity.x) > 10.0 else &"idle")
	move_and_slide()


func _bite() -> void:
	_cooldown = attack_interval
	if _visual.has_method("play_anim"):
		_visual.play_anim(&"attack")
	if _hero.take_damage(damage):
		_hero.paralyze(paralysis_time)


func _on_died() -> void:
	MonsterSprite.spawn_death(_visual, get_parent())        # ARTE
	EventBus.enemy_killed.emit(global_position, 0)
	queue_free()
