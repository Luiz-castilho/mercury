extends Node
## SceneManager (autoload) - o "fluxo do jogo":
## menu -> seleção de planetas -> fase (Space Invaders na viagem) -> volta à seleção.
##
## As fases NÃO chamam o SceneManager. Elas emitem EventBus.level_completed
## ou EventBus.level_failed, e este script decide o que vem depois.
##
## Carregamento: o planeta escolhido (LevelData + fases de nave/plataforma/chefe, com texturas e músicas)
## é carregado UMA vez, em segundo plano (a tela mostra "Carregando..." sem congelar), e fica guardado em
## _level até voltar à seleção. Assim as trocas de tela (cutscenes, tela de fim, "tentar de novo") não
## recarregam nada do disco.

const MAIN_MENU_SCENE := "res://ui/main_menu/main_menu.tscn"
const LEVEL_SELECT_SCENE := "res://ui/level_select/level_select.tscn"
const END_SCREEN_SCENE := "res://ui/end_screen/end_screen.tscn"
const CUTSCENE_SCENE := "res://ui/cutscene/cutscene.tscn"

## Em que parte do planeta estamos: viagem (nave) ou superfície (plataforma).
enum Phase { TRAVEL, PLANET, BOSS }
var phase: Phase = Phase.TRAVEL

# Cutscene em andamento (lida por ui/cutscene/cutscene.gd) e o que fazer quando ela acabar.
var current_cutscene: StringName = &""
var _after_cutscene: Callable = Callable()

# Texto da tela final (lido por end_screen.gd).
var end_title: String = ""
var end_subtitle: String = ""
var end_color: Color = Color.WHITE

# Planeta atual já carregado (mantém as cenas e texturas na memória entre as telas).
var _level: LevelData
var _level_index: int = -1
var _loading_path: String = ""
var _waiting: Array[Callable] = []
var _loading_layer: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	EventBus.level_completed.connect(_on_level_completed)
	EventBus.level_failed.connect(_on_level_failed)
	set_process(false)
	_check_project.call_deferred()


# --- checagem do projeto ---------------------------------------------------------
# Quem clona o repositório ou troca de branch com o Godot já aberto fica com o cache da pasta .godot/
# apontando para scripts que mudaram de lugar. Aí vários scripts dão "Parse error" e as fases não
# carregam. Em vez de travar mais tarde, avisa logo na tela o que fazer.

const FIX_HINT := "Feche o Godot, apague a pasta .godot do projeto e abra de novo (Godot 4.7).\nConfira também se está na branch certa e atualizada (git status sem conflitos)."
const CORE_SCRIPTS := [
	"res://data/definitions/level_data.gd",
	"res://data/definitions/wave_plan.gd",
	"res://data/definitions/weapon_data.gd",
	"res://entities/players/platformer/player_platformer.gd",
]


func _check_project() -> void:
	var problems: PackedStringArray = []
	for entry in ProjectSettings.get_global_class_list():
		var path: String = entry.get("path", "")
		if path != "" and not ResourceLoader.exists(path):
			problems.append("classe %s aponta para um arquivo que não existe: %s" % [entry.get("class", "?"), path])
	for path in CORE_SCRIPTS:
		var script := load(path) as Script
		if script == null or not script.can_instantiate():
			problems.append("script com erro: %s" % path)
	if problems.is_empty():
		return
	for p in problems:
		push_error("Projeto: " + p)
	_show_problem("O projeto não abriu direito (%d problema(s), veja a aba Erros)." % problems.size())


## Mostra um aviso por cima de tudo, com o que fazer.
func _show_problem(title: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 120
	var box := PanelContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	box.position = Vector2(-700, 40)
	box.custom_minimum_size = Vector2(1400, 0)
	var label := Label.new()
	label.text = title + "\n\n" + FIX_HINT + "\n\n(clique para fechar)"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", 30)
	label.add_theme_color_override(&"font_color", Color(1.0, 0.8, 0.4))
	box.add_child(label)
	box.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			layer.queue_free())
	layer.add_child(box)
	add_child(layer)


# --- carregamento do planeta ---------------------------------------------------

## LevelData do planeta atual (já carregado). Fora da campanha (F6), carrega na hora.
func _ld(index: int) -> LevelData:
	if _level != null and _level_index == index:
		return _level
	_level = Campaign.get_level(index)
	_level_index = index
	return _level


## Começa a carregar o planeta em segundo plano (não trava a tela).
func _preload_level(index: int) -> void:
	if (_level != null and _level_index == index) or _loading_path != "":
		return
	_level = null
	_level_index = index
	_loading_path = Campaign.LEVELS[index]
	if ResourceLoader.load_threaded_request(_loading_path, "", true) != OK:
		_loading_path = ""
		return
	set_process(true)


## Executa `then` quando o planeta atual estiver carregado (na hora, se já estiver).
func _when_level_ready(then: Callable) -> void:
	if _loading_path == "":
		then.call()
		return
	_waiting.append(then)
	_show_loading(true)


func _process(_delta: float) -> void:
	if _loading_path == "":
		set_process(false)
		return
	var status := ResourceLoader.load_threaded_get_status(_loading_path)
	if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		_level = ResourceLoader.load_threaded_get(_loading_path) as LevelData
	_loading_path = ""
	set_process(false)
	_show_loading(false)
	var calls := _waiting.duplicate()
	_waiting.clear()
	for c in calls:
		c.call()


func _forget_level() -> void:
	if _loading_path == "":
		_level = null
		_level_index = -1


func _show_loading(on: bool) -> void:
	if on and _loading_layer == null:
		_loading_layer = CanvasLayer.new()
		_loading_layer.layer = 100
		var dim := ColorRect.new()
		dim.color = Color(0, 0, 0, 0.75)
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_STOP
		_loading_layer.add_child(dim)
		var label := Label.new()
		label.text = "Carregando..."
		label.set_anchors_preset(Control.PRESET_CENTER)
		label.add_theme_font_size_override(&"font_size", 44)
		dim.add_child(label)
		add_child(_loading_layer)
	elif not on and _loading_layer != null:
		_loading_layer.queue_free()
		_loading_layer = null


func go_to_menu() -> void:
	_forget_level()
	Music.play_track(&"space")
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func go_to_level_select() -> void:
	_forget_level()
	Music.play_track(&"space")
	get_tree().paused = false
	get_tree().change_scene_to_file(LEVEL_SELECT_SCENE)


## Começa a viagem até o planeta `index` (0 = Mercúrio, 1 = Vênus, 2 = Marte).
## Botão JOGAR do menu: toca a lore (3 cenas) e vai para a seleção de planetas.
func start_game() -> void:
	_play_cutscene(&"intro", go_to_level_select)


func start_planet(index: int) -> void:
	if _loading_path != "":
		return                           # já está carregando um planeta
	GameState.reset_run()
	GameState.clear_checkpoints()        # nova visita: a fase de plataforma começa do início
	GameState.level_index = index
	_preload_level(index)                # carrega em segundo plano ("Carregando..." por cima da seleção)
	_when_level_ready(_begin_planet.bind(index))


func _begin_planet(index: int) -> void:
	var ld := _ld(index)
	if ld == null:
		push_error("SceneManager: não consegui carregar %s." % Campaign.LEVELS[index])
		_show_problem("Não consegui carregar o planeta (%s)." % Campaign.LEVELS[index])
		return
	var intro: StringName = ld.intro_cutscene
	if intro in Cutscenes.ONCE:
		if GameState.has_seen(intro):
			intro = &""
		else:
			GameState.mark_seen(intro)
	_play_cutscene(intro, _load_level.bind(index))


## Toca uma cutscene e depois executa `then`. Sem id (vazio), executa `then` direto.
func _play_cutscene(id: StringName, then: Callable) -> void:
	if id == &"" or Cutscenes.get_scene(id).is_empty():
		then.call()
		return
	current_cutscene = id
	_after_cutscene = then
	get_tree().paused = false
	get_tree().change_scene_to_file(CUTSCENE_SCENE)


## Chamado pela cena de cutscene quando termina (ou é pulada).
func cutscene_finished() -> void:
	current_cutscene = &""
	var then := _after_cutscene
	_after_cutscene = Callable()
	if then.is_valid():
		then.call_deferred()


func _load_level(index: int) -> void:
	var level_data: LevelData = _ld(index)
	Music.play_track(level_data.travel_music)
	phase = Phase.TRAVEL
	GameState.level_index = index
	get_tree().change_scene_to_packed(level_data.scene)


## Chegou ao planeta: carrega a fase de plataforma dele (se existir).
func _load_planet(index: int) -> void:
	var level_data: LevelData = _ld(index)
	_play_cutscene(level_data.arrival_cutscene, _enter_planet.bind(index))


func _enter_planet(index: int) -> void:
	var level_data: LevelData = _ld(index)
	Music.play_track(level_data.planet_music)
	if level_data.planet_scene == null:
		_finish_planet()                 # planeta ainda sem fase de plataforma: conta como concluído
		return
	phase = Phase.PLANET
	get_tree().change_scene_to_packed(level_data.planet_scene)


## Depois da fase de plataforma, entra a arena do chefe (se o planeta tiver uma).
func _enter_boss(index: int) -> void:
	Music.set_silenced(true)                       # a arena do chefe começa em silêncio (a música entra na luta)
	var level_data: LevelData = _ld(index)
	if level_data.boss_scene == null:
		_finish_planet()
		return
	phase = Phase.BOSS
	get_tree().change_scene_to_packed(level_data.boss_scene)


func _finish_planet() -> void:
	GameState.unlock_planet(GameState.level_index + 1)
	go_to_level_select()


## "Tentar de novo" da tela de fim: repete a parte em que o jogador caiu.
func retry_current() -> void:
	var path := GameState.current_level_path
	if path != "" and path != _campaign_scene_path():
		get_tree().change_scene_to_file(path)     # fase aberta direto (F6) ou fora da campanha: recarrega a mesma
		return
	if phase == Phase.BOSS:
		_enter_boss(GameState.level_index)
	elif phase == Phase.PLANET:
		_enter_planet(GameState.level_index)      # sem repetir a cutscene
	else:
		_load_level(GameState.level_index)


## Cena que o fluxo da campanha carregou para a parte atual (viagem, planeta ou chefe).
func _campaign_scene_path() -> String:
	var ld: LevelData = _ld(GameState.level_index)
	var scene: PackedScene = ld.scene
	if phase == Phase.PLANET:
		scene = ld.planet_scene
	elif phase == Phase.BOSS:
		scene = ld.boss_scene
	return scene.resource_path if scene != null else ""


func _on_level_completed(score: int) -> void:
	GameState.total_score += score
	if phase == Phase.TRAVEL:
		var ld: LevelData = _ld(GameState.level_index)
		GameState.grant_ability(ld.reward_ability)       # venceu o Space Invaders: ganha o poder
		_load_planet(GameState.level_index)      # viagem concluída -> desce no planeta
	elif phase == Phase.PLANET:
		_enter_boss(GameState.level_index)       # fase concluída -> desbloqueia a arena do chefe
	else:
		_finish_planet()                         # chefe derrotado -> libera o próximo planeta


func _on_level_failed(score: int) -> void:
	_show_end("FIM DE JOGO", GameState.total_score + score, Color(0.92, 0.35, 0.35))


func _show_end(title: String, points: int, color: Color) -> void:
	end_title = title
	end_subtitle = "Pontos: %d    -    ENTER tenta de novo    -    ESC volta aos planetas" % points
	end_color = color
	get_tree().change_scene_to_file(END_SCREEN_SCENE)
