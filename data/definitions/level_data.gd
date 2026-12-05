class_name LevelData
extends Resource
## Descreve UMA fase da campanha. A lista de fases está em campaign.gd.

@export var display_name: String = "Fase"
@export var level_type: String = "shooter"    # "shooter" ou "platformer" (para menus futuros)
@export var scene: PackedScene
## Fase de PLATAFORMA do planeta, jogada depois da viagem (fase de nave). Vazio = pula direto.
@export var planet_scene: PackedScene
## Cutscene tocada ANTES da viagem de nave (id de data/cutscenes.gd). Vazio = nenhuma.
@export var intro_cutscene: StringName = &""
## Cutscene tocada DEPOIS da viagem, antes de descer no planeta ("chegando a ..."). Vazio = nenhuma.
@export var arrival_cutscene: StringName = &""
## Chefe do planeta (arena jogada DEPOIS da fase de plataforma). A gema dele conclui o planeta. Vazio = sem chefe.
@export var boss_scene: PackedScene
## Poder ganho ao VENCER a fase de nave (Space Invaders) deste planeta: "cannon", "shield" ou "pulse".
@export var reward_ability: StringName = &""
## Música da fase de nave (Space Invaders) e da fase de plataforma do planeta (ids em core/music/music.gd).
@export var travel_music: StringName = &"space"
@export var planet_music: StringName = &"space"
