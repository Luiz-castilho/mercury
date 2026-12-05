class_name BossBar
extends CanvasLayer
## Barra de vida de chefe com letreiro de apresentação (feita para o Pr0gr4m-revive de Mercúrio,
## mas serve para qualquer chefe com os sinais started, health_changed(atual, máximo) e defeated).
##
## - Quando a luta começa (boss.started): o letreiro aparece no meio da tela e some; a barra desce no alto da tela.
## - A vida desce da direita para a esquerda; uma faixa clara mostra por um instante o dano recebido.
## - Luzes (pips): uma por nó do grupo pip_group (no Pr0gr4m, as baterias). Cada uma destruída apaga uma luz,
##   da direita para a esquerda.
## - Chefe derrotado (boss.defeated): a barra sobe e some.
##
## Cena pronta: ui/boss_bar/program_boss_bar.tscn (arte em assets/ui/boss/program/).

@export var boss: Node
## Grupo dos objetos que acendem as luzes (vazio = sem luzes).
@export var pip_group: StringName = &"energy_core"
## Tempo do letreiro na tela (sem contar entrada e saída).
@export var title_hold: float = 2.0
## De onde a barra entra (e para onde sai): negativo = de cima (barra no alto da tela), positivo = de baixo.
@export var slide_offset: float = -140.0

@onready var _title: TextureRect = $Title
@onready var _bar: Control = $Bar
@onready var _fill: TextureProgressBar = $Bar/Fill
@onready var _ghost: TextureProgressBar = $Bar/Ghost
@onready var _pips: Array[CanvasItem] = []

var _bar_home_y: float = 0.0
var _pip_sources: Array[Node] = []
var _ghost_tween: Tween
var _shown := false


func _ready() -> void:
	for child in $Bar/Pips.get_children():
		_pips.append(child as CanvasItem)
	_bar_home_y = _bar.position.y
	_bar.visible = false
	_title.visible = false
	_fill.value = 1.0
	_ghost.value = 1.0
	if boss == null:
		boss = get_tree().get_first_node_in_group(&"boss")
	if boss != null:
		boss.connect(&"started", _on_started)
		boss.connect(&"health_changed", _on_health_changed)
		boss.connect(&"defeated", _on_defeated)
		if boss.has_signal(&"phase_changed"):
			boss.connect(&"phase_changed", func(_p: int) -> void: _flash())
	_bind_pips.call_deferred()


func _bind_pips() -> void:
	if pip_group == &"":
		return
	for node in get_tree().get_nodes_in_group(pip_group):
		if node.has_signal(&"destroyed"):
			node.connect(&"destroyed", _update_pips)
			_pip_sources.append(node)
	_update_pips()


func _update_pips() -> void:
	var alive := 0
	for node in _pip_sources:
		if is_instance_valid(node) and not (node.has_method(&"is_destroyed") and node.call(&"is_destroyed")):
			alive += 1
	for i in _pips.size():
		var on := i < alive
		if _pips[i].visible and not on and _shown:
			_blink_off(_pips[i])
		else:
			_pips[i].visible = on


func _blink_off(pip: CanvasItem) -> void:
	var t := create_tween()
	for i in 3:
		t.tween_property(pip, "modulate:a", 0.15, 0.08)
		t.tween_property(pip, "modulate:a", 1.0, 0.08)
	t.tween_callback(func() -> void:
		pip.visible = false
		pip.modulate.a = 1.0)


func _on_started() -> void:
	_show_title()
	_show_bar()


func _show_title() -> void:
	_title.visible = true
	_title.modulate.a = 0.0
	_title.pivot_offset = _title.size / 2.0
	_title.scale = Vector2(1.15, 1.15)
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(_title, "modulate:a", 1.0, 0.45)
	t.tween_property(_title, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.set_parallel(false)
	t.tween_interval(title_hold)
	t.tween_property(_title, "modulate:a", 0.0, 0.6)
	t.tween_callback(func() -> void: _title.visible = false)


func _show_bar() -> void:
	_shown = true
	_bar.visible = true
	_bar.modulate.a = 0.0
	_bar.position.y = _bar_home_y + slide_offset
	var t := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.3)
	t.set_parallel(true)
	t.tween_property(_bar, "modulate:a", 1.0, 0.5)
	t.tween_property(_bar, "position:y", _bar_home_y, 0.5)


func _on_health_changed(current: float, maximum: float) -> void:
	var ratio := clampf(current / maxf(maximum, 0.001), 0.0, 1.0)
	if ratio > _fill.value:                   # encheu (troca de fase): sobe junto, sem faixa de dano
		if _ghost_tween != null:
			_ghost_tween.kill()
		create_tween().tween_property(_fill, "value", ratio, 0.6)
		_ghost.value = ratio
		return
	_fill.value = ratio
	if _ghost_tween != null:
		_ghost_tween.kill()
	_ghost_tween = create_tween()
	_ghost_tween.tween_interval(0.35)
	_ghost_tween.tween_property(_ghost, "value", ratio, 0.45)


func _flash() -> void:
	var t := create_tween()
	t.tween_property(_bar, "modulate", Color(1.8, 1.8, 1.8), 0.08)
	t.tween_property(_bar, "modulate", Color.WHITE, 0.3)


func _on_defeated() -> void:
	_fill.value = 0.0
	var t := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_interval(0.8)
	t.set_parallel(true)
	t.tween_property(_bar, "modulate:a", 0.0, 0.6)
	t.tween_property(_bar, "position:y", _bar_home_y + slide_offset, 0.6)
	t.set_parallel(false)
	t.tween_callback(func() -> void: _bar.visible = false)
