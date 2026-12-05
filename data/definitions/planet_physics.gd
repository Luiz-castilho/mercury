class_name PlanetPhysics
extends Resource
## Como o herói se move em UM planeta.
##
## O herói é um só (PlayerPlatformer) e o JEITO de se mover é igual em todo planeta: aceleração, coyote time,
## buffer de pulo, pulo variável, parede, dash e gancho seguem as mesmas regras. Só estes números mudam,
## porque cada fase foi desenhada para a gravidade do seu planeta (Mercúrio e Marte flutuam; Vênus é pesado).
## Valores em pixels. Os padrões abaixo são os de Vênus.
##
## Arquivos: data/physics/mercury_physics.tres, venus_physics.tres, mars_physics.tres.
## Cada fase põe o seu no campo "physics" do PlayerPlatformer (Inspector).

@export var planet_name: String = "Vênus"

@export_group("Gravidade e pulo")
@export var gravity: float = 2600.0                ## px/s² (subida)
@export var fall_gravity_multiplier: float = 1.5   ## gravidade na descida = gravity × isto (1 = igual à subida)
@export var max_fall_speed: float = 1400.0         ## px/s
@export var jump_height: float = 196.0             ## px que o pulo sobe segurando o botão
@export var air_jump_height: float = 166.0         ## px do pulo duplo (melhoria "double_jump")

@export_group("Corrida")
@export var run_speed: float = 540.0               ## px/s

@export_group("Queda")
@export var fall_damage_speed: float = 0.0         ## velocidade de pouso que machuca (px/s); 0 = sem dano de queda
@export var fall_damage: int = 1

@export_group("Sobrevivência (Marte)")
## Com regras, o herói ganha um SurvivalManager (traje, frio, agachar, sufocar). Vazio = sem sobrevivência.
@export var survival_rules: SurvivalRules
@export var survival_breach_smoke: PackedScene     ## fumaça ao romper o traje

@export_group("Habilidades")
## Melhorias que a fase precisa e que o planeta já entrega (ficam salvas, como as achadas no mapa).
## Ex.: Vênus foi desenhada com pulo duplo e dash.
@export var granted_upgrades: PackedStringArray = PackedStringArray()


func gravity_px() -> float:
	return gravity


func fall_gravity_px() -> float:
	return gravity * fall_gravity_multiplier


func walk_speed_px() -> float:
	return run_speed


## Velocidade de decolagem (px/s) para subir jump_height: v = raiz(2 · g · h).
func jump_velocity_px() -> float:
	return sqrt(2.0 * gravity * jump_height)


func air_jump_velocity_px() -> float:
	return sqrt(2.0 * gravity * air_jump_height)


func jump_height_px() -> float:
	return jump_height
