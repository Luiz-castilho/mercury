# data/
Números do jogo fora do código (era o `consts.py`).
- `definitions/` = o **formato** dos dados (scripts `Resource` com `class_name`).
- Demais subpastas = os **valores** (`.tres`).
- `campaign.gd` = ordem das fases (= ordem dos planetas na seleção). `cutscenes.gd` = roteiro das cutscenes.

| Script (`definitions/`) | O que descreve | Arquivos `.tres` |
|---|---|---|
| `enemy_data.gd` | HP, pontos, tamanho do inimigo | `enemies/triangle.tres` |
| `weapon_data.gd` | pente, recarga, cooldown, projétil | `weapons/ship_cannon.tres`, `ship_missile.tres`, `laser_gun.tres` |
| `wave_plan.gd` | ondas, formação, velocidade, tiro inimigo | `waves/level_01_waves.tres`, `level_02_waves.tres` |
| `level_data.gd` | nome e cena de uma fase | `levels/level_01.tres` ... `level_03.tres` |
| `planet_physics.gd` | como o herói se move num planeta (gravidade, pulo, corrida, queda, sobrevivência, melhorias entregues) | `physics/mercury_physics.tres`, `venus_physics.tres`, `mars_physics.tres` |
| `survival_rules.gd` | traje, frio, agachar, sufocar (Marte) | `physics/mars_survival.tres` |

## Mexendo nos números
Dê duplo clique em um `.tres` e edite no Inspector. Ex.: `max_hp` do triângulo para 2; `capacity` do canhão para 20.

## Se um .tres der erro ao abrir, recrie no editor
1. FileSystem > botão direito na pasta > **Create New > Resource**.
2. Escolha o tipo (ex.: `WavePlan`), salve com o mesmo nome.
3. Preencha no Inspector os campos que estão listados no script correspondente.
   (Nos campos de cena, como `enemy_scene`, arraste o `.tscn` do FileSystem.)

## Para escalar
Novo inimigo = novo `EnemyData` + (se o visual mudar) nova cena de inimigo.
Nova arma = novo `WeaponData` + nova cena de projétil.
Novo tipo de dado configurável = script em `definitions/` + instâncias `.tres` em `data/<categoria>/`.
