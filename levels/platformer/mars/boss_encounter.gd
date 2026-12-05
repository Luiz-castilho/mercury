class_name BossEncounter
extends Node
## ENCONTRO DO CHEFE: coreografa a entrada cinematográfica e entrega a luta ao BossGolem.
## NÃO é uma fase nova: roda dentro do MarsLevel, numa arena (nó BossArena) montada no fim do mapa.
##
## Sequência (start):
##  1 flash branco (a saída da caverna)  ->  2 herói vai para a arena, câmera recua (zoom)  ->  3 flash some
##  4 o "fundo" (vulcão) se transforma no monstro (um BossGolem em modo `puppet`, só desenho, na camada de fundo)
##  5 ele salta para fora do fundo (sai pelo alto da tela)  ->  6 cai na camada principal diante do herói
##  7 tremor forte, herói liberado, BossGolem.activate().
## Ao morrer o chefe: MarsLevel.finish_after_boss() (o fim de fase de sempre: clareia e completa).
## Teste rápido: tecla F12 em build de debug pula direto para o encontro (de qualquer ponto da fase).

signal boss_defeated

@export var boss_scene: PackedScene
@export var arena_path: NodePath = NodePath("../BossArena")
@export var zone_path: NodePath = NodePath("../BossArena/Zone")
@export var zoom_out: float = 0.55                       ## <1 = câmera recua (chefe 600 px e herói 90 px na mesma tela)
@export var drop_height: float = 1700.0                  ## de que altura o chefe cai
@export var arena_margin: float = 100.0                  ## folga entre a parede e o limite que o chefe usa
@export_group("Cinemática de fundo")
@export var puppet_screen_pos: Vector2 = Vector2(980.0, 640.0)
@export var puppet_scale: float = 0.8

var _running: bool = false
var _boss: BossGolem
var _flash_rect: ColorRect


func _unhandled_input(event: InputEvent) -> void:
	if OS.has_feature("editor") and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F12:
		start()


func start() -> void:
	if _running:
		return
	_running = true
	var hero := get_tree().get_first_node_in_group(&"hero") as PlayerPlatformer
	var lock := get_tree().get_first_node_in_group(&"screen_lock") as ScreenLock
	var arena := get_node(arena_path) as Node2D
	if hero == null or lock == null or arena == null or boss_scene == null:
		push_warning("[BossEncounter] faltam herói/câmera/arena/boss_scene: encontro cancelado.")
		return
	hero.set_physics_process(false)
	if hero.survival != null:
		hero.survival.set_physics_process(false)        # DECISÃO: sobrevivência pausada na luta (traje/frio) — ver README
	await _fade_white(1.0, 1.0)                          # 1 flash branco da saída
	hero.global_position = (arena.get_node("HeroSpawn") as Marker2D).global_position
	hero.velocity = Vector2.ZERO
	lock.zoom = Vector2.ONE * zoom_out                   # 2 recua a câmera
	lock.enter_zone(get_node(zone_path) as FloorZone)
	await _fade_white(0.0, 1.4)                          # 3 volta ao fundo padrão do piso 1
	await _cinematic(arena, hero, lock)
	hero.set_physics_process(true)
	_boss.activate()


func _cinematic(arena: Node2D, hero: PlayerPlatformer, lock: ScreenLock) -> void:
	# 4 — o "vulcão" do fundo vira o monstro
	var back := CanvasLayer.new()
	back.layer = -9                                      # acima do céu (Sky = -10), abaixo do mundo
	add_child(back)
	var volcano := Polygon2D.new()
	volcano.polygon = PackedVector2Array([Vector2(150, 470), Vector2(560, 330), Vector2(900, 262), Vector2(1060, 258),
			Vector2(1400, 330), Vector2(1700, 470)])
	volcano.color = Color(0.55, 0.36, 0.28, 0.9)
	back.add_child(volcano)
	var puppet := boss_scene.instantiate() as BossGolem
	puppet.puppet = true
	puppet.position = puppet_screen_pos + Vector2(0.0, 140.0)
	puppet.scale = Vector2.ONE * puppet_scale
	puppet.modulate.a = 0.0
	back.add_child(puppet)
	lock.shake(6.0, 2.5)
	await get_tree().create_timer(1.0).timeout
	lock.shake(12.0, 2.2)
	var rise := create_tween().set_parallel(true)
	rise.tween_property(puppet, "modulate:a", 1.0, 2.0)
	rise.tween_property(puppet, "position:y", puppet_screen_pos.y, 2.0)
	rise.tween_property(volcano, "modulate:a", 0.0, 2.0)
	await rise.finished
	await get_tree().create_timer(0.5).timeout
	# 5 — salta para fora do fundo (some pelo alto da tela, encolhendo: vai embora "para trás")
	var jump := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	jump.tween_property(puppet, "position:y", -700.0, 0.8)
	jump.tween_property(puppet, "scale", Vector2.ONE * 0.35, 0.8)
	await jump.finished
	back.queue_free()
	await get_tree().create_timer(0.7).timeout
	# 6 — cai na camada principal, diante do herói
	_boss = boss_scene.instantiate() as BossGolem
	var spawn := arena.get_node("BossSpawn") as Marker2D
	get_parent().add_child(_boss)
	_boss.z_index = 3
	_boss.arena_left = arena.global_position.x - 2200.0 + arena_margin
	_boss.arena_right = arena.global_position.x + 2200.0 - arena_margin
	_boss.global_position = spawn.global_position + Vector2(0.0, -drop_height)
	_boss.defeated.connect(_on_boss_defeated)
	var fall := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(_boss, "global_position:y", spawn.global_position.y, 0.6)
	await fall.finished
	lock.shake(70.0, 2.2)                                # 7 — trepidação muito intensa
	for i in 7:
		SandBurst.spawn(get_parent(), spawn.global_position + Vector2(randf_range(-420.0, 420.0), 0.0), 70, 90.0, 800.0, 1.8)
	if absf(hero.global_position.x - _boss.global_position.x) < 650.0:
		hero.apply_push(signf(hero.global_position.x - _boss.global_position.x) * 900.0)
	await get_tree().create_timer(1.8).timeout


func _on_boss_defeated() -> void:
	boss_defeated.emit()
	var level := get_parent()
	if level.has_method("finish_after_boss"):
		level.finish_after_boss()


## Flash branco próprio (a API do ScreenOverlays só tinha fade_to_white, sem "voltar"). alpha 1 = tela branca.
func _fade_white(alpha: float, time: float) -> void:
	if _flash_rect == null:
		var layer := CanvasLayer.new()
		layer.layer = 100
		add_child(layer)
		_flash_rect = ColorRect.new()
		_flash_rect.color = Color(1, 1, 1, 0)
		_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(_flash_rect)
	var tween := create_tween()
	tween.tween_property(_flash_rect, "color:a", alpha, time)
	await tween.finished
