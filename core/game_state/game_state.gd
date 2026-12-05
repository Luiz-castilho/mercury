extends Node
## GameState (autoload) - só o que SOBREVIVE entre fases.
##
## Regra do projeto: cada fase começa do zero (munição, mísseis, vidas).
## Fica aqui a pontuação, o índice da fase atual e o PROGRESSO (planetas liberados),
## que é salvo em disco para continuar de onde parou.

const SAVE_PATH := "user://progress.cfg"

var total_score: int = 0
var level_index: int = 0          # fase em andamento = índice do planeta
## Cena da fase em andamento (LevelBase preenche). Usada pelo "tentar de novo" quando a fase
## foi aberta direto no editor (F6) e não pelo fluxo da campanha.
var current_level_path: String = ""

## Quantos planetas estão liberados, em ordem (1 = só Mercúrio).
## Mercúrio já tem fase de plataforma, então o jogo começa só com ele. Para testar os outros:
## F9 na seleção de planetas libera todos (F10 zera o progresso).
const MIN_UNLOCKED := 1
var unlocked_planets: int = MIN_UNLOCKED
## Planeta recém-liberado (a tela de seleção toca a animação e volta para -1).
var newly_unlocked: int = -1
## Cutscenes "só uma vez" já exibidas NESTA sessão do jogo (zera ao fechar o jogo).
var seen_cutscenes: Array = []

## Poderes do astronauta (ganhos ao vencer o Space Invaders de cada planeta; acumulativos):
## Mercúrio -> "cannon" (canhão), Vênus -> "shield" (escudo), Marte -> "pulse" (pulso).
## Ponha DEV_ALL_ABILITIES = true para testar com tudo liberado.
const DEV_ALL_ABILITIES := false
var abilities: Array = []

## Melhorias achadas nas fases (ex.: "double_jump" em Mercúrio). Valem para o resto do jogo.
## (Vieram do antigo autoload MercuryManager.)
var upgrades: Array = []
## Estado por fase de plataforma: { "mercury": {"checkpoint": -1, "collected": []} }.
## checkpoint = -1 significa "começar do início da fase".
var level_states: Dictionary = {}


func _ready() -> void:
	load_progress()


func reset_run() -> void:
	total_score = 0
	level_index = 0


func is_planet_unlocked(index: int) -> bool:
	return index < unlocked_planets


## Libera o planeta `index` (e, por consequência, todos os anteriores).
func unlock_planet(index: int) -> void:
	if index >= Campaign.count() or index < unlocked_planets:
		return
	unlocked_planets = index + 1
	newly_unlocked = index
	save_progress()


func unlock_all() -> void:
	unlocked_planets = Campaign.count()
	save_progress()


func reset_progress() -> void:
	unlocked_planets = MIN_UNLOCKED
	newly_unlocked = -1
	seen_cutscenes = []
	abilities = []
	upgrades = []
	level_states = {}
	save_progress()


func save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "unlocked_planets", unlocked_planets)
	cfg.set_value("progress", "abilities", abilities)
	cfg.set_value("progress", "upgrades", upgrades)
	cfg.set_value("progress", "levels", level_states)
	cfg.save(SAVE_PATH)


func load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	abilities = cfg.get_value("progress", "abilities", [])
	upgrades = cfg.get_value("progress", "upgrades", [])
	var levels = cfg.get_value("progress", "levels", {})
	level_states = levels if levels is Dictionary else {}
	unlocked_planets = clampi(int(cfg.get_value("progress", "unlocked_planets", MIN_UNLOCKED)), MIN_UNLOCKED, Campaign.count())


func has_ability(id: StringName) -> bool:
	return DEV_ALL_ABILITIES or String(id) in abilities


func grant_ability(id: StringName) -> void:
	if id != &"" and not has_ability(id):
		abilities.append(String(id))
		save_progress()


func has_seen(id: StringName) -> bool:
	return String(id) in seen_cutscenes


func mark_seen(id: StringName) -> void:
	if not has_seen(id):
		seen_cutscenes.append(String(id))


# --- Melhorias (upgrades) ------------------------------------------------------

func has_upgrade(id: String) -> bool:
	return id in upgrades


func unlock_upgrade(id: String) -> void:
	if id != "" and not has_upgrade(id):
		upgrades.append(id)
		save_progress()


# --- Checkpoints e coletáveis das fases de plataforma --------------------------

func get_level_state(level_id: String) -> Dictionary:
	if not level_states.has(level_id):
		level_states[level_id] = {"checkpoint": -1, "collected": []}
	return level_states[level_id]


func get_checkpoint(level_id: String) -> int:
	return int(get_level_state(level_id).get("checkpoint", -1))


## Só avança (pegar de novo um checkpoint anterior não volta o progresso).
func set_checkpoint(level_id: String, index: int) -> void:
	var state := get_level_state(level_id)
	if index > int(state.get("checkpoint", -1)):
		state["checkpoint"] = index
		save_progress()


func clear_checkpoint(level_id: String) -> void:
	if get_checkpoint(level_id) != -1:
		get_level_state(level_id)["checkpoint"] = -1
		save_progress()


## Nova visita a um planeta: todas as fases voltam a começar do início.
func clear_checkpoints() -> void:
	for id in level_states:
		level_states[id]["checkpoint"] = -1
	save_progress()


## Coletáveis (espaço reservado; ainda sem contador/HUD).
func collect(level_id: String, item_id: String) -> void:
	var collected: Array = get_level_state(level_id)["collected"]
	if not item_id in collected:
		collected.append(item_id)
		save_progress()


func has_collected(level_id: String, item_id: String) -> bool:
	return item_id in get_level_state(level_id)["collected"]
