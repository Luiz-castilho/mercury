class_name StormController
extends Node
## UMA tempestade de areia. Dura (freeze_time x storm_duration_factor) = 150 s por padrão.
## Enquanto dura: céu escuro avermelhado + rajadas de areia na tela, ativa o FRIO
## (parado = congela) e põe um GOLEM em cada Marker2D filho deste nó.
##
## Montagem: Node com este script; filhos = Marker2D (um por golem), no chão.
## Ligue um ZoneTrigger.triggered a start_storm() e outro a end_storm() (opcional).

signal storm_started
signal storm_ended

@export var rules: SurvivalRules
@export var golem_scene: PackedScene

var active: bool = false

var _time_left: float = 0.0
var _golems: Array[Node] = []


func start_storm() -> void:
	if active:
		return
	active = true
	_time_left = rules.freeze_time * rules.storm_duration_factor
	_set_hero_storm(true)
	var overlays := get_tree().get_first_node_in_group(&"screen_overlays") as ScreenOverlays
	if overlays != null:
		overlays.set_storm(true)
	for child in get_children():
		if child is Marker2D and golem_scene != null:
			var golem := golem_scene.instantiate() as Node2D
			get_tree().current_scene.add_child(golem)
			golem.global_position = (child as Marker2D).global_position
			_golems.append(golem)
	EventBus.toast_requested.emit("TEMPESTADE DE AREIA! Não fique parado.")
	storm_started.emit()


func end_storm() -> void:
	if not active:
		return
	active = false
	_set_hero_storm(false)
	var overlays := get_tree().get_first_node_in_group(&"screen_overlays") as ScreenOverlays
	if overlays != null:
		overlays.set_storm(false)
	for golem in _golems:
		if is_instance_valid(golem) and golem.has_method(&"retreat"):
			golem.call(&"retreat")
	_golems.clear()
	EventBus.toast_requested.emit("A tempestade passou.")
	storm_ended.emit()


func _process(delta: float) -> void:
	if active:
		_time_left -= delta
		if _time_left <= 0.0:
			end_storm()


func _set_hero_storm(on: bool) -> void:
	var hero := get_tree().get_first_node_in_group(&"hero") as PlayerPlatformer
	if hero != null and hero.survival != null:
		hero.survival.storm_active = on
