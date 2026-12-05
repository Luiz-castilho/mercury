class_name GeyserPlatform
extends AnimatableBody2D
## Plataforma sustentada por um jato de gêiser (fica NO FUNDO, desenhado atrás dela).
## Ciclo: SOBE (firme) -> AVISA (treme) -> CAI (cai no buraco) -> SOME -> VOLTA a subir.
## Quem estiver em cima na hora da queda cai no buraco (KillZone) e morre.
## Use "phase" diferente em cada plataforma para elas não caírem todas juntas.

enum State { UP, WARN, FALLING, GONE, RISING }

@export var up_time: float = 5.0        # tempo firme
@export var warn_time: float = 1.5      # tempo tremendo (aviso)
@export var gone_time: float = 3.0      # tempo sumida
@export var phase: float = 0.0          # adianta o ciclo em N segundos
@export var fall_depth: float = 700.0
@export var fall_speed: float = 900.0
@export var rise_speed: float = 350.0    # mais devagar e freando perto do topo (antes 700 jogava o herói para o alto)

@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _visual: Node2D = $Visual
@onready var _jet: Node2D = $Jet

var _state: State = State.UP
var _t: float = 0.0
var _offset: float = 0.0
var _base_y: float = 0.0


func _ready() -> void:
	_base_y = position.y
	var remaining := phase
	while remaining > 0.0:                  # adianta o ciclo
		var step := minf(0.1, remaining)
		_step(step)
		remaining -= step


func _physics_process(delta: float) -> void:
	_step(delta)


func _step(delta: float) -> void:
	_t += delta
	match _state:
		State.UP:
			if _t >= up_time:
				_enter(State.WARN)
		State.WARN:
			_visual.position.x = sin(_t * 60.0) * 6.0
			_jet.visible = int(_t * 10.0) % 2 == 0       # jato falhando
			if _t >= warn_time:
				_enter(State.FALLING)
		State.FALLING:
			_offset += fall_speed * delta
			if _offset >= fall_depth:
				_enter(State.GONE)
		State.GONE:
			if _t >= gone_time:
				_enter(State.RISING)
		State.RISING:
			_offset -= rise_speed * clampf(_offset / 160.0, 0.3, 1.0) * delta   # freia nos últimos 160 px
			if _offset <= 0.0:
				_offset = 0.0
				_enter(State.UP)
	position.y = _base_y + _offset


func _enter(new_state: State) -> void:
	_state = new_state
	_t = 0.0
	_visual.position.x = 0.0
	_jet.visible = new_state == State.UP or new_state == State.WARN
	match new_state:
		State.GONE:
			_shape.set_deferred("disabled", true)
			_visual.visible = false
		State.RISING:
			_shape.set_deferred("disabled", false)
			_visual.visible = true
