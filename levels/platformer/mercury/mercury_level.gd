class_name MercuryLevel
extends LevelBase
## Fase de plataforma de MERCÚRIO (mercury.tscn). Segue o contrato da LevelBase:
##   - chefe derrotado e saída alcançada -> finish_level() -> complete_level() (EventBus.level_completed)
##   - herói morreu -> fail_level() (EventBus.level_failed) -> tela de fim com "tentar de novo"
## O SceneManager decide o que vem depois; a fase não troca de cena sozinha.
## Herói: o PlayerPlatformer de todos os planetas, com a física de Mercúrio (data/physics/mercury_physics.tres).
## HUD: o padrão (PlatformerHud: vida, munição, poderes), criado aqui.
##
## Checkpoints: o índice alcançado fica no GameState. O "tentar de novo" recarrega esta cena e o
## herói nasce no último checkpoint; entrar no planeta de novo pela seleção começa do início.
## Coloque o jogador no grupo "player" e os checkpoints no grupo "checkpoints"
## (o checkpoint.gd já faz isso).

## Chave da fase no GameState (checkpoints e coletáveis).
@export var level_id := "mercury"
@export var player: Node2D
@export var start_position: Marker2D
## Limites da câmera na fase (dois Marker2D: canto superior esquerdo e inferior direito).
@export var camera_top_left: Marker2D
@export var camera_bottom_right: Marker2D
## Câmera automática: os limites crescem para cobrir todo o terreno pintado (camadas TileMapLayer),
## então aumentar o mapa não exige mover os marcadores. Os marcadores ainda contam (o maior vence).
@export var auto_camera_bounds := true
## Música da fase (id em core/music/music.gd). O SceneManager já toca a planet_music do planeta;
## esta linha garante a música quando a cena é aberta direto no editor (F6). Se já estiver tocando, continua.
@export var music_track: StringName = &"under_the_white_sun"
## Distância abaixo do limite inferior da câmera em que a queda é considerada fatal.
@export var fall_margin := 100.0

var _finished := false
var _hud: PlatformerHud


func _ready() -> void:
	super()
	Music.play_track(music_track)
	player.global_position = _get_spawn_position()
	_setup_camera()
	_hud = PlatformerHud.new()
	add_child(_hud)
	var hero := player as PlayerPlatformer
	if hero != null:
		_hud.bind_hero(hero)
		hero.died.connect(_on_player_died)


func _get_spawn_position() -> Vector2:
	var index := GameState.get_checkpoint(level_id)
	if index >= 0:
		for cp in get_tree().get_nodes_in_group("checkpoints"):
			if cp.index == index:
				return cp.global_position
	return start_position.global_position


func _on_player_died() -> void:
	if _finished:
		return
	_finished = true
	await get_tree().create_timer(1.5).timeout
	fail_level()      # SceneManager: "FIM DE JOGO"; ENTER recarrega a fase no último checkpoint


## Chamado pela saída da arena do chefe (mercury_exit.gd), depois que o chefe cai.
func finish_level() -> void:
	if _finished:
		return
	_finished = true
	GameState.clear_checkpoint(level_id)
	complete_level()


func _setup_camera() -> void:
	var cam := player.get_node_or_null("Camera2D") as Camera2D
	if cam == null:
		return
	var bounds := _camera_bounds()
	if bounds.size == Vector2.ZERO:
		return
	cam.limit_left = int(bounds.position.x)
	cam.limit_top = int(bounds.position.y)
	cam.limit_right = int(bounds.end.x)
	cam.limit_bottom = int(bounds.end.y)
	# Quem cai abaixo da câmera volta logo, em vez de despencar fora da tela.
	if "fall_death_y" in player:
		player.fall_death_y = bounds.end.y + fall_margin
	cam.reset_smoothing()  # a câmera já começa no jogador, sem deslizar de longe


## Retângulo da câmera: os dois marcadores + (se auto_camera_bounds) todo o terreno pintado.
func _camera_bounds() -> Rect2:
	var rect := Rect2()
	var has := false
	if camera_top_left and camera_bottom_right:
		var a := camera_top_left.global_position
		rect = Rect2(a, camera_bottom_right.global_position - a).abs()
		has = true
	if auto_camera_bounds:
		for layer in find_children("*", "TileMapLayer", true, false):
			var r := _layer_rect(layer as TileMapLayer)
			if r.size == Vector2.ZERO:
				continue
			rect = rect.merge(r) if has else r
			has = true
	return rect if has else Rect2()


func _layer_rect(layer: TileMapLayer) -> Rect2:
	if layer == null or layer.tile_set == null or not layer.visible:
		return Rect2()
	var cells := layer.get_used_rect()
	if cells.size == Vector2i.ZERO:
		return Rect2()
	var ts := Vector2(layer.tile_set.tile_size)
	var local := Rect2(Vector2(cells.position) * ts, Vector2(cells.size) * ts)
	return layer.global_transform * local
