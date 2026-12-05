class_name Magnar
extends CharacterBody2D
## MAGNAR, o guardião de lava de Vênus (chefe final do planeta).
##  1) SOCO SÍSMICO: bate no chão e manda ondas de lava para os dois lados (pule!).
##  2) CHUVA DE MAGMA: lança bolas de lava para cima; elas caem nas marcas laranjas do chão.
##  3) ERUPÇÃO: afunda no chão, some e reaparece embaixo de onde você estava (anda para os lados!).
##  4) CUSPE ÁCIDO: cospe bolas de ácido que deixam POÇAS TÓXICAS no chão (não pise!).
##  5) FÚRIA INCANDESCENTE: com metade da vida perde parte da carapaça, fica mais luminoso, rápido e agressivo.
## Durante a luta caem RAIOS ALEATÓRIOS (avisam antes) que paralisam quem for atingido.
## Ao morrer, a arena entrega a Energia Matriz de Vênus (ver levels/platformer/energy_gem.gd).

signal defeated(world_position: Vector2)

enum State { INTRO, IDLE, SLAM_WIND, SLAM, SLAM_END, CAST, SINK, UNDER, EMERGE, FURY, DEAD, STUN, SPIT_WIND, SPIT }

@export var walk_speed: float = 110.0
@export var gravity: float = 3000.0
@export var contact_damage: int = 1
@export var points: int = 2000

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var _visual: Node2D = $Visual
@onready var _sprite: AnimatedSprite2D = $Visual/Sprite
@onready var _contact: Area2D = $ContactZone

var arena_left: float = 200.0
var arena_right: float = 1800.0
var fury: bool = false
## A fase segura o chefe parado enquanto toca a cena de apresentação.
var intro_hold: bool = false
## Núcleo exposto (janela de dano em dobro do Canhão de Energia): recuperando do soco, na fúria ou atordoado.
var core_exposed: bool = false

var _state: State = State.INTRO
var _timer: float = 1.2
var _dir: float = -1.0
var _hero: PlayerPlatformer
var _last_attack: int = -1
var _pending_fury: bool = false
var _target_x: float = 0.0
var _cast_fired: bool = false
var _second_wave: bool = false
var _time: float = 0.0
var _lightning_timer: float = 6.0


## A fase chama isso logo depois de criar o boss (limites da arena em pixels).
func setup(left: float, right: float) -> void:
	arena_left = left
	arena_right = right


var _roar_player: AudioStreamPlayer


## Urro gutural (som + animação).
func roar(with_anim: bool = true) -> void:
	if _roar_player == null:
		_roar_player = AudioStreamPlayer.new()
		_roar_player.stream = preload("res://assets/audio/sfx/roar.wav")
		_roar_player.volume_db = 2.0
		add_child(_roar_player)
	_roar_player.play()
	if with_anim:
		_sprite.play(&"roar")


## Some devagar (chamado pela fase depois da última fala).
func vanish() -> void:
	var tween := create_tween()
	tween.tween_property(_sprite, "modulate:a", 0.0, 1.0)
	tween.tween_callback(queue_free)


func _ready() -> void:
	add_to_group(&"stunnable")
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)
	hurtbox.hit.connect(_on_hit)
	_sprite.animation_finished.connect(_on_anim_finished)
	_sprite.play(&"roar")


func _physics_process(delta: float) -> void:
	_time += delta
	if not is_on_floor():
		velocity.y += gravity * delta
	if _hero == null or not is_instance_valid(_hero):
		_hero = get_tree().get_first_node_in_group(&"player") as PlayerPlatformer
	_timer -= delta
	if _state != State.DEAD and _state != State.INTRO and not intro_hold and _hero != null:
		_lightning_timer -= delta                        # raios aleatórios durante a luta
		if _lightning_timer <= 0.0:
			_lightning_timer = randf_range(2.6, 4.4) if fury else randf_range(4.5, 7.5)
			_spawn_lightning(2 if fury else 1)
	match _state:
		State.INTRO: _do_intro()
		State.IDLE: _do_idle()
		State.SLAM_WIND: _do_slam_wind()
		State.SLAM: _do_slam()
		State.SLAM_END: _do_slam_end()
		State.CAST: _do_cast()
		State.SINK: _do_sink()
		State.UNDER: _do_under()
		State.EMERGE: _do_emerge()
		State.FURY: _do_fury()
		State.STUN: _do_stun()
		State.SPIT_WIND: _do_spit_wind()
		State.SPIT: _do_spit()
		State.DEAD: velocity.x = 0.0
	move_and_slide()
	global_position.x = clampf(global_position.x, arena_left, arena_right)
	_check_contact()
	_visual.scale.x = _dir
	var exposed := _state == State.SLAM_END or _state == State.FURY or _state == State.STUN
	if exposed or exposed != core_exposed:
		queue_redraw()
	core_exposed = exposed
	_update_glow()


# ----------------------------------------------------------------- estados
func _do_intro() -> void:
	velocity.x = 0.0
	if _timer <= 0.0 and not intro_hold:
		_enter_idle(0.8)


func _do_idle() -> void:
	_face_hero()
	var dx := 0.0
	if _hero != null:
		dx = _hero.global_position.x - global_position.x
	velocity.x = signf(dx) * walk_speed * (1.5 if fury else 1.0) if absf(dx) > 380.0 else 0.0
	_play(&"idle")
	if _timer <= 0.0:
		_choose_attack()


func _choose_attack() -> void:
	if _pending_fury:
		_pending_fury = false
		fury = true
		_begin(State.FURY, 1.4)
		roar()
		_shake(14.0, 0.8)
		return
	var pick := randi() % 4
	if pick == _last_attack:
		pick = (pick + 1 + randi() % 3) % 4
	_last_attack = pick
	match pick:
		0:
			_begin(State.SLAM_WIND, 0.55 if fury else 0.8)
			_play(&"windup")
		1:
			_begin(State.CAST, 1.0)
			_cast_fired = false
			_play(&"cast")
		3:
			_begin(State.SPIT_WIND, 0.5 if fury else 0.7)
			_play(&"spitwind")
		_:
			_begin(State.SINK, 0.5)
			hurtbox.enabled = false
			_contact.monitoring = false
			_play(&"sink")


func _do_slam_wind() -> void:
	velocity.x = 0.0
	_face_hero()
	_sprite.modulate = Color(1.5, 0.8, 0.6) if int(_time * 16.0) % 2 == 0 else Color.WHITE
	if _timer <= 0.0:
		_sprite.modulate = Color.WHITE
		_spawn_waves()
		_shake(14.0, 0.35)
		_second_wave = fury
		_begin(State.SLAM, 0.45)
		_play(&"slam")


func _do_slam() -> void:
	if _second_wave and _timer <= 0.2:
		_second_wave = false
		_spawn_waves()
	if _timer <= 0.0:
		_begin(State.SLAM_END, 0.9)
		_play(&"recover")


func _do_slam_end() -> void:
	if _timer <= 0.0:
		_enter_idle(0.7 if fury else 1.4)


func _do_cast() -> void:
	velocity.x = 0.0
	_face_hero()
	if not _cast_fired and _timer <= 0.5:
		_cast_fired = true
		var count := 7 if fury else 4
		for i in count:
			var tx := clampf(_hero.global_position.x + randf_range(-380.0, 380.0), arena_left, arena_right) if _hero != null else global_position.x
			MagmaBall.launch(get_parent(), global_position + Vector2(_dir * 40.0, -150.0), tx, _ground_y())
	if _timer <= 0.0:
		_enter_idle(0.7 if fury else 1.3)


func _do_sink() -> void:
	velocity.x = 0.0
	_visual.scale.y = clampf(_timer / 0.5, 0.05, 1.0)
	if _timer <= 0.0:
		_visual.visible = false
		_visual.scale.y = 1.0
		_target_x = _hero.global_position.x if _hero != null else global_position.x
		_begin(State.UNDER, 0.8 if fury else 1.1)
		_spawn_marker()


func _do_under() -> void:
	velocity.x = 0.0
	if _hero != null and _timer > 0.4:                # a marca acompanha você; nos últimos 0.4 s ela trava
		_target_x = clampf(_hero.global_position.x, arena_left, arena_right)
		for node in get_tree().get_nodes_in_group(BossHazards.GROUP):
			if node is GroundMarker and node.has_meta(&"boss_marker"):
				node.position.x = _target_x
				node.life = _timer + 0.1
	if _timer <= 0.0:
		global_position.x = _target_x
		_visual.visible = true
		BurstFx.spawn(get_parent(), Vector2(_target_x, _ground_y()), 1.4, 150.0, 230.0)
		_shake(10.0, 0.3)
		_begin(State.EMERGE, 0.6)
		_visual.scale.y = 0.05
		_play(&"idle")


func _do_emerge() -> void:
	_visual.scale.y = clampf(1.0 - _timer / 0.6 * 1.0 + 0.05, 0.05, 1.0)
	if _timer <= 0.25:
		hurtbox.enabled = true
		_contact.monitoring = true
	if _timer <= 0.0:
		_visual.scale.y = 1.0
		_enter_idle(0.6 if fury else 1.2)


func _do_fury() -> void:
	velocity.x = 0.0
	if _timer <= 0.0:
		_enter_idle(0.5)


# ----------------------------------------------------------------- cuspe ácido
func _do_spit_wind() -> void:
	velocity.x = 0.0
	_face_hero()
	_sprite.modulate = Color(0.75, 1.4, 0.7) if int(_time * 16.0) % 2 == 0 else Color.WHITE
	if _timer <= 0.0:
		_sprite.modulate = Color.WHITE
		_begin(State.SPIT, 0.8)
		_play(&"spit")
		_fire_acid()


func _do_spit() -> void:
	velocity.x = 0.0
	if _timer <= 0.0:
		_enter_idle(0.8 if fury else 1.4)


func _fire_acid() -> void:
	var mouth := global_position + Vector2(_dir * 130.0, -50.0)
	var base_x := _hero.global_position.x if _hero != null else global_position.x
	var offsets: Array = [-240.0, 0.0, 240.0] if fury else [0.0]
	for off in offsets:
		AcidGlob.launch(get_parent(), mouth, clampf(base_x + off, arena_left, arena_right), _ground_y(), fury)


# ----------------------------------------------------------------- raios aleatórios
func _spawn_lightning(count: int) -> void:
	for i in count:
		var x := arena_left + randf() * (arena_right - arena_left)
		if _hero != null and randf() < 0.6:
			x = clampf(_hero.global_position.x + randf_range(-140.0, 140.0), arena_left, arena_right)
		LightningStrike.spawn(get_parent(), x, _ground_y())


# ----------------------------------------------------------------- atordoamento (pulso eletromagnético)
## Interrompe os movimentos e ataques do chefe por alguns segundos (e expõe o núcleo).
func stun(seconds: float) -> void:
	if _state in [State.DEAD, State.INTRO, State.UNDER, State.SINK, State.EMERGE]:
		return
	_visual.scale.y = 1.0
	velocity.x = 0.0
	_begin(State.STUN, seconds)
	_sprite.modulate = Color(0.6, 0.85, 1.7)
	_sprite.speed_scale = 0.15


func _do_stun() -> void:
	velocity.x = 0.0
	if _timer <= 0.0:
		_sprite.modulate = Color.WHITE
		_sprite.speed_scale = 1.0
		_enter_idle(0.7)


# ----------------------------------------------------------------- ataques (peças)
func _spawn_waves() -> void:
	for d in [-1.0, 1.0]:
		var wave := LavaWave.new()
		wave.position = Vector2(global_position.x + d * 120.0, _ground_y())
		wave.direction = d
		wave.speed = 640.0 if fury else 470.0
		wave.min_x = arena_left
		wave.max_x = arena_right
		get_parent().add_child(wave)


func _spawn_marker() -> void:
	var marker := GroundMarker.new()
	marker.position = Vector2(_target_x, _ground_y())
	marker.life = _timer + 0.1
	marker.radius = 90.0
	marker.set_meta(&"boss_marker", true)
	get_parent().add_child(marker)


func _ground_y() -> float:
	return global_position.y + 110.0                     # os pés (a caixa de colisão tem 220 de altura)


# ----------------------------------------------------------------- reações
func _on_health_changed(current: int, maximum: int) -> void:
	if not fury and not _pending_fury and current > 0 and current <= maximum / 2:
		_pending_fury = true


func _on_hit(_damage: int) -> void:
	if _state == State.DEAD:
		return
	_sprite.modulate = Color(2.4, 2.4, 2.4)
	create_tween().tween_property(_sprite, "modulate", Color.WHITE, 0.12)


func _on_died() -> void:
	_state = State.DEAD
	hurtbox.enabled = false
	_contact.set_deferred(&"monitoring", false)
	_visual.visible = true
	_visual.scale.y = 1.0
	for node in get_tree().get_nodes_in_group(BossHazards.GROUP):
		node.queue_free()                                  # some com ondas, bolas e marcas
	_sprite.modulate = Color.WHITE
	_sprite.play(&"die")
	roar(false)                                         # urro de agonia enquanto desaba
	_shake(16.0, 1.0)
	EventBus.enemy_killed.emit(global_position, points)


func _on_anim_finished() -> void:
	if _state != State.DEAD:
		return
	defeated.emit(global_position)               # a fase toca a última fala e depois chama vanish()


func _check_contact() -> void:
	if _state == State.DEAD or _state == State.UNDER or _state == State.SINK:
		return
	for body in _contact.get_overlapping_bodies():
		var hero := body as PlayerPlatformer
		if hero != null:
			hero.take_hit(contact_damage, global_position.x)


# ----------------------------------------------------------------- utilidades
func _begin(new_state: State, duration: float) -> void:
	_state = new_state
	_timer = duration


func _enter_idle(wait: float) -> void:
	_begin(State.IDLE, wait)
	_play(&"idle")


func _play(anim: StringName) -> void:
	if _sprite.animation != anim or not _sprite.is_playing():
		_sprite.play(anim)


func _face_hero() -> void:
	if _hero != null:
		var s := signf(_hero.global_position.x - global_position.x)
		if s != 0.0:
			_dir = s


func _shake(power: float, duration: float) -> void:
	if _hero != null and _hero.camera != null:
		_hero.camera.shake(power, duration)


## Fúria: o corpo fica mais luminoso (brilho pulsando) e "perde" parte da carapaça (mais claro/quente).
func _update_glow() -> void:
	if fury and _state != State.DEAD and _sprite.modulate == Color.WHITE:
		var p := 0.5 + 0.5 * sin(_time * 6.0)
		_sprite.self_modulate = Color(1.0, 1.0, 1.0).lerp(Color(1.55, 1.3, 0.9), 0.55 + 0.35 * p)


## Marca brilhante no peito quando o núcleo está exposto (mire o Canhão de Energia aqui!).
func _draw() -> void:
	if not core_exposed:
		return
	var p := 0.5 + 0.5 * sin(_time * 14.0)
	var c := Vector2(0.0, -10.0)
	draw_circle(c, 46.0 + 8.0 * p, Color(0.5, 0.9, 1.0, 0.25))
	draw_arc(c, 34.0 + 6.0 * p, 0.0, TAU, 32, Color(0.7, 1.0, 1.0, 0.9), 4.0)
	draw_circle(c, 12.0, Color(1.0, 1.0, 1.0, 0.9))
