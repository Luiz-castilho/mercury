class_name Golem
extends CharacterBody2D
## Golem de areia (só existe durante a tempestade; NÃO morre, some quando ela acaba).
## A cada punch_interval segundos avisa (pisca vermelho por windup_time) e dispara uma RAJADA contínua
## de areia (SandBeam, estilo Kamehameha) na direção do herói: nasce na boca, avança e engrossa.
## DEFESA: estar PENDURADO numa pedra pelo gancho (tecla Q), acima/fora da rajada.
##
## Visual: silhueta provisória (ShapeVisual "Visual"). Pode ser trocada por Sprite2D chamado "Visual".

@export var punch_interval: float = 7.0
@export var windup_time: float = 1.2
@export var sight_range: float = 1900.0
@export var beam_scene: PackedScene
@export var gravity: float = 1800.0
@export var mouth_offset: Vector2 = Vector2(60.0, -150.0)   ## de onde sai a rajada (relativo aos pés)

@onready var _visual: Node2D = $Visual

var _cooldown: float = 3.0
var _windup_left: float = -1.0
var _dir: float = 1.0


func _ready() -> void:
	# BLINDAGEM ANTI-SUMIÇO: garante que ele nunca nasce escondido/transparente/atrás de camadas de fundo.
	visible = true
	modulate = Color.WHITE
	z_index = 5
	add_to_group(&"golems")
	print("[Golem] nasceu em ", global_position, " | visivel=", is_visible_in_tree(), " | piso? ", is_on_floor())


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta
	velocity.x = 0.0
	move_and_slide()

	var hero := get_tree().get_first_node_in_group(&"hero") as PlayerPlatformer
	if hero == null or not hero.is_alive():
		return
	var dx := hero.global_position.x - global_position.x
	if absf(dx) > sight_range:
		return
	_dir = signf(dx) if dx != 0.0 else 1.0
	_visual.scale.x = _dir

	if _windup_left >= 0.0:
		_windup_left -= delta
		_visual.modulate = Color(1.0, 0.45, 0.35) if int(_windup_left * 8.0) % 2 == 0 else Color.WHITE
		if _windup_left < 0.0:
			_fire()
	else:
		_cooldown -= delta
		if _cooldown <= 0.0:
			_windup_left = windup_time


func _fire() -> void:
	_cooldown = punch_interval
	_visual.modulate = Color.WHITE
	var shake_time := 1.3
	if beam_scene != null:
		var beam := beam_scene.instantiate() as SandBeam
		get_tree().current_scene.add_child(beam)
		beam.start(global_position, _dir)             # global_position = pés do golem (chão)
		shake_time = beam.jet_time
	var lock := get_tree().get_first_node_in_group(&"screen_lock") as ScreenLock
	if lock != null:
		lock.shake(8.0, shake_time)


## Chamado pela StormController quando a tempestade acaba.
func retreat() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 1.5)
	tween.tween_callback(queue_free)
