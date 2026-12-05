class_name SurvivalRules
extends Resource
## TODOS os números das mecânicas de sobrevivência de Marte. Edite o .tres no Inspector.

@export_group("Frio (só durante tempestade de areia)")
@export var freeze_time: float = 30.0            # parado por este tempo = congela
@export var storm_duration_factor: float = 5.0   # tempestade dura (fator x freeze_time) = 150 s
@export var cold_recover_rate: float = 3.0       # quão rápido o frio some ao se mover

@export_group("Traje (contato com o chão)")
@export var suit_ground_limit: float = 15.0      # segundos seguidos no chão até romper
@export var suit_air_reset_time: float = 0.25    # tempo no ar que "zera" o contador

@export_group("Agachar (diferença de temperatura cabeça-pés)")
@export var crouch_required: float = 5.0         # segundos agachado para resolver
@export var crouch_interval: float = 75.0        # de quanto em quanto tempo o aviso aparece
@export var crouch_grace: float = 20.0           # tempo para agachar antes de levar dano (1/s)

@export_group("Sufocar (monstro CO2)")
@export var suffocation_limit: float = 8.0       # segundos dentro da nuvem = morte
@export var suffocation_recover_rate: float = 2.0
