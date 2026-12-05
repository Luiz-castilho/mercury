class_name PlatformerLevel
extends LevelBase
## Fase de plataforma. Segue o MESMO contrato da LevelBase: ao chegar no farol -> complete_level();
## se o herói morrer -> fail_level().
##
## Se a fase herdeira devolver um mapa em _get_layout(), este script monta tudo sozinho:
## tiles + colisão (TerrainBuilder), espinhos, recursos, chegada, props, limites da câmera e HUD.
## Sem mapa (como na cena de teste platformer_level.tscn) ele só liga o herói.

@export var level_title: String = "Planeta"
@export var props_dir: String = "res://assets/environments/venus/props/"
@export var pickup_texture: Texture2D
## Cena do inimigo colocado onde o mapa tem "E".
@export var enemy_scene: PackedScene
## Cena do monstro voador (onde o mapa tem "F").
@export var flyer_scene: PackedScene
## Chefe da arena (onde o mapa tem "B"). A fase termina quando o jogador pega a gema que ele dropa.
@export var boss_scene: PackedScene
@export var boss_title: String = "CHEFE"
@export var pickup_points: int = 100
@export var exit_delay: float = 2.2

@onready var _hero: PlayerPlatformer = $PlayerPlatformer

var _hud: PlatformerHud
var _pickups_total: int = 0
var _pickups_got: int = 0
var _hazard_cells: Dictionary = {}
var _map: Array = []
var _finished: bool = false
var _boss_ref: Node2D


## Mapa ASCII da fase (ver terrain_builder.gd). Vazio = fase sem montagem automática.
func _get_layout() -> Array:
	return []


## Zonas de vento: [[x0, y0, x1, y1, força_px_s], ...] em tiles. Vazio = sem vento.
func _get_wind_zones() -> Array:
	return []


## Props soltos: [[nome, x_tiles, y_tiles, z_index], ...]
func _get_props() -> Array:
	return []


func _ready() -> void:
	super()
	_hero.died.connect(_on_hero_died)
	_map = _get_layout()
	if _map.is_empty():
		return
	_build_world()


func _build_world() -> void:
	var info := TerrainBuilder.build(_map, $World/Terrain as TileMapLayer)
	var size: Vector2i = info["size"]
	var world_px := Vector2(size.x, size.y) * TerrainBuilder.TILE

	_hero.global_position = info["start"]
	_hero.set_checkpoint(info["start"])
	_hero.camera.limit_left = 0
	_hero.camera.limit_top = 0
	_hero.camera.limit_right = int(world_px.x)
	_hero.camera.limit_bottom = int(world_px.y)
	_hero.camera.reset_smoothing()
	_hero.safe_spot_validator = _is_safe_spot

	var view_h := float(ProjectSettings.get_setting("display/window/size/viewport_height", 1080))
	for node in get_tree().get_nodes_in_group(&"backdrop"):
		(node as Backdrop).ref_top_y = world_px.y - view_h

	for rect: Rect2 in info["hazards"]:
		var zone := HazardZone.new()
		zone.size = rect.size
		zone.position = rect.get_center()
		$World/Hazards.add_child(zone)
	for y in _map.size():
		for x in String(_map[y]).length():
			if "^v".contains(String(_map[y])[x]):
				_hazard_cells[Vector2i(x, y)] = true

	for pos: Vector2 in info["pickups"]:
		var pickup := ResourcePickup.new()
		pickup.texture = pickup_texture
		pickup.position = pos
		pickup.collected.connect(_on_pickup_collected)
		$World/Pickups.add_child(pickup)
	_pickups_total = info["pickups"].size()

	if enemy_scene != null:
		for pos: Vector2 in info["enemies"]:
			var enemy := enemy_scene.instantiate() as Node2D
			enemy.position = pos
			$World/Enemies.add_child(enemy)
	if flyer_scene != null:
		for pos: Vector2 in info["flyers"]:
			var flyer := flyer_scene.instantiate() as Node2D
			flyer.position = pos
			$World/Enemies.add_child(flyer)
	EventBus.enemy_killed.connect(_on_enemy_killed)
	for pos: Vector2 in info["hearts"]:
		var heart := HeartPickup.new()
		heart.position = pos
		$World/Pickups.add_child(heart)
	var anchor_tex := load(props_dir + "grapple_anchor.png") as Texture2D
	for pos: Vector2 in info["anchors"]:
		var anchor := GrappleAnchor.new()
		anchor.texture = anchor_tex
		anchor.position = pos
		$World/Props.add_child(anchor)
	var vent_index := 0
	for pos: Vector2 in info["vents"]:
		var vent := LavaVent.new()
		vent.position = pos
		vent.phase = vent_index * 1.7              # cada fenda num ponto diferente do ciclo
		vent_index += 1
		$World/Hazards.add_child(vent)
	for z in _get_wind_zones():
		var wind := WindZone.new()
		var tl := Vector2(float(z[0]), float(z[1])) * TerrainBuilder.TILE
		var br := Vector2(float(z[2]), float(z[3])) * TerrainBuilder.TILE
		wind.size = br - tl
		wind.position = (tl + br) * 0.5
		wind.strength = float(z[4])
		$World/Hazards.add_child(wind)

	var goal: Vector2 = info["goal"]
	if goal != Vector2.ZERO:
		var goal_zone := LevelExit.new()
		goal_zone.position = goal + Vector2(0, -90)
		goal_zone.reached.connect(_on_exit_reached)
		$World/Exit.add_child(goal_zone)

	_spawn_props(_get_props())

	_hud = PlatformerHud.new()
	add_child(_hud)
	_hud.bind_hero(_hero)
	_hud.set_resources(0, _pickups_total)
	_hud.show_banner(level_title, 2.2)

	if boss_scene != null:
		for pos: Vector2 in info["bosses"]:
			var boss := boss_scene.instantiate() as Node2D
			boss.position = pos
			$World/Enemies.add_child(boss)
			boss.call("setup", 2.0 * TerrainBuilder.TILE + 110.0, (size.x - 2.0) * TerrainBuilder.TILE - 110.0)
			boss.connect("defeated", _on_boss_defeated)
			_boss_ref = boss
			_hud.show_boss_bar(boss_title, boss.get("health") as HealthComponent)
			_hud.set_boss_bar_visible(false)
			await _boss_intro(boss)
			_hud.set_boss_bar_visible(true)


func _spawn_props(props: Array) -> void:
	var holder: Node2D = $World/Props
	for entry in props:
		var tex := load(props_dir + String(entry[0]) + ".png") as Texture2D
		if tex == null:
			continue
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.centered = false
		var hanging := String(entry[0]).begins_with("stalactite")
		# base-centro no chão (afundado 6 px para "plantar"); estalactites ficam presas pelo topo
		sprite.offset = Vector2(-tex.get_width() * 0.5, 0.0 if hanging else -tex.get_height() + 6.0)
		sprite.position = Vector2(float(entry[1]), float(entry[2])) * TerrainBuilder.TILE
		sprite.z_index = int(entry[3])
		holder.add_child(sprite)


## Impede que o "último ponto seguro" fique perto de espinhos.
func _is_safe_spot(pos: Vector2) -> bool:
	var cx := int(floor(pos.x / TerrainBuilder.TILE))
	var cy := int(floor(pos.y / TerrainBuilder.TILE))
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			if _hazard_cells.has(Vector2i(cx + dx, cy + dy)):
				return false
	return true


func _on_enemy_killed(_world_position: Vector2, points: int) -> void:
	add_score(points)


## Cena antes da luta (a fase do chefe sobrescreve). O jogo só segue quando esta função terminar.
func _boss_intro(_boss: Node2D) -> void:
	pass


## Cena depois que o chefe cai, antes dele sumir e dropar a gema.
func _boss_outro(_boss: Node2D) -> void:
	pass


func _on_boss_defeated(world_position: Vector2) -> void:
	await _boss_outro(_boss_ref)
	if _boss_ref != null and is_instance_valid(_boss_ref) and _boss_ref.has_method("vanish"):
		_boss_ref.call("vanish")
		await get_tree().create_timer(1.1).timeout
	var gem := EnergyGem.new()
	gem.position = world_position + Vector2(0.0, -110.0)
	gem.collected.connect(_on_exit_reached)
	$World/Pickups.add_child(gem)


func _on_pickup_collected() -> void:
	_pickups_got += 1
	add_score(pickup_points)
	if _hud != null:
		_hud.set_resources(_pickups_got, _pickups_total)


func _on_exit_reached() -> void:
	if _finished:
		return
	_finished = true
	_hero.set_physics_process(false)
	_hero.velocity = Vector2.ZERO
	if _hud != null:
		if _pickups_total > 0:
			_hud.show_banner("PLANETA EXPLORADO\nRecursos: %d / %d" % [_pickups_got, _pickups_total], exit_delay - 1.0)
		else:
			_hud.show_banner("ENERGIA MATRIZ CONQUISTADA", exit_delay - 1.0)
	await get_tree().create_timer(exit_delay).timeout
	complete_level()


func _on_hero_died() -> void:
	await get_tree().create_timer(1.5).timeout
	if not _finished:
		fail_level()
