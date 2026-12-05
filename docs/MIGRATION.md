# Unificação RE:SOURCE — histórico

## Etapa 1 (feita): base de Vênus no padrão de Marte — só caminhos, nada de lógica
Origem: `Trabalho_de_Games-branch_venus_development` (463 arquivos — 434 na primeira cópia + 29 props trazidos depois, sem a pasta `.godot/`, que é cache).
Padrão de pastas: o da branch de Marte (`docs/ARCHITECTURE.md` + `docs/MIGRATION.md` de lá, "Fase 1").
**Nada de Mercúrio nem de Marte foi copiado** além destes dois documentos, adaptados.

O que mudou:
- A localização de arquivos e pastas (tabela abaixo).
- Os trechos `res://...` em 14 scripts `.gd` (23 linhas, todas só de caminho: `preload`, `load`, `TRACKS` do `music.gd`,
  `props_dir`, `BURST_FRAMES`) e em 28 cenas/recursos (`.tscn`/`.tres`, linhas `path=`).
- `project.godot`: `config/name="RE:SOURCE"`; `config/features` já era `4.7` (mantido). Autoloads, camadas e display iguais.
- `tools/art/*.py` e `tools/audio/gen_music.py`: só as pastas de saída, para gerarem arte/áudio já nos lugares novos.
- Textos de READMEs (caminhos citados), `assets/README.md`, `data/README.md`, cabeçalho do `README.md` raiz.
- Um comentário em `levels/platformer/venus/venus_layout.gd` (linha 40, cita a pasta de props).

O que **não** mudou: nomes de arquivos, `class_name`, `.uid`, nós das cenas, números, lógica. As cenas não usam `uid=` nas
referências (só `path=`), então os caminhos novos bastam. Os arquivos que não precisavam de ajuste de caminho (392, incluindo
toda a arte e áudio) são byte-idênticos à origem.

Strings fixas citadas no pedido:
- `core/music/music.gd` (`TRACKS`): 6 caminhos → `assets/audio/music/`.
- `data/cutscenes.gd`: sem mudança (as imagens continuam em `assets/cutscenes/`).
- `data/campaign.gd`: sem mudança (`data/levels/*.tres` não mudou de lugar).
- `core/scene_manager/scene_manager.gd`: sem mudança (as cenas de `ui/` não mudaram de lugar).
- `ui/level_select`: `level_select.tscn` atualizado (fundo e botões voltar/config); o `.gd` não tem caminhos.
- `terrain_builder.gd`: não tem caminhos de arquivo; só mudou de pasta (o atlas é ligado em `venus_tileset.tres`, atualizado).

### Mapa antigo → novo
| Antes | Depois |
|---|---|
| `entities/player_platformer/` | `entities/players/platformer/` |
| `entities/player_ship/` | `entities/players/ship/` |
| `entities/enemy/` | `entities/enemies/triangle/` |
| `entities/enemy_flyer/` | `entities/enemies/flyer/` |
| `entities/enemy_lava/` | `entities/enemies/lava/` |
| `entities/boss_magnar/` | `entities/bosses/magnar/` |
| `data/{enemy_data,level_data,wave_plan,weapon_data}.gd` (+ `.uid`) | `data/definitions/` (mesmos nomes) |
| `levels/platformer/{energy_gem,grapple_anchor,hazard_zone,heart_pickup,lava_vent,level_exit,resource_pickup,wind_zone}.gd` | `world/<nome>/<nome>.gd` (uma pasta por objeto) |
| `levels/platformer/terrain_builder.gd` | `components/platformer/terrain_builder/terrain_builder.gd` |
| `levels/platformer/backdrop.gd`, `backdrop_layer.gd` | `components/platformer/backdrop/` |
| `levels/platformer/platformer_hud.gd` | `ui/platformer_hud/platformer_hud.gd` |
| `levels/platformer/venus_weather.gd` | `levels/platformer/venus/venus_weather.gd` |
| `assets/sprites/player/` | `assets/characters/player/` |
| `assets/sprites/enemy_flyer/` | `assets/characters/enemies/flyer/` |
| `assets/sprites/enemy_lava/` | `assets/characters/enemies/lava/` |
| `assets/sprites/boss/` | `assets/characters/bosses/magnar/` |
| `assets/sprites/gem/`, `assets/sprites/heart/` | `assets/objects/gem/`, `assets/objects/heart/` |
| `assets/sprites/geyser/` | `assets/environments/venus/geyser/` |
| `assets/levels/venus/bg_scene.png` | `assets/environments/venus/backgrounds/bg_scene.png` |
| `assets/levels/boss/bg_boss.png` | `assets/environments/venus/backgrounds/bg_boss.png` |
| `assets/levels/venus/tileset.png` | `assets/environments/venus/tiles/tileset.png` |
| `assets/levels/venus/props/` | `assets/environments/venus/props/` |
| `assets/backgrounds/` | `assets/ui/backgrounds/` |
| `assets/ui/btn_*.png` | `assets/ui/buttons/` (junto dos `icon_*.png`) |
| `assets/ui/panel_creditos.png` | `assets/ui/panels/panel_creditos.png` |
| `assets/audio/bgm_*.wav` | `assets/audio/music/` |
| `assets/audio/*.wav` (demais) | `assets/audio/sfx/` |

Ficaram onde estavam: `core/`, `components/{health,hurtbox,shape_visual,weapon}`, `effects/`, `entities/projectiles/`,
`levels/base/`, `levels/shooter/`, `levels/platformer/platformer_level.*`, `levels/platformer/venus/`, `ui/*`,
`data/{campaign,cutscenes}.gd`, `data/{enemies,levels,waves,weapons}/`, `assets/cutscenes/`, `assets/ui/{hud,planetas}`, `tools/`.

### Critérios usados
- `entities/` agrupado por papel (`players/`, `enemies/`, `bosses/`), como em Marte.
- Objetos de mapa genéricos (mesmo os temáticos, como `lava_vent` e `wind_zone`) foram para `world/`; só o que é **de Vênus por
  natureza** (clima, mapa, tileset, arena do MAGNAR) ficou em `levels/platformer/venus/`.
- Ferramentas de plataforma sem regra de jogo (`terrain_builder`, parallax) foram para `components/platformer/`.
- HUD é UI: `platformer_hud` foi para `ui/platformer_hud/` (mesmo lugar que em Marte).
- Assets por tipo e tema; a arte de Vênus vive em `assets/environments/venus/`.

### Como foi verificado (análise estática, sem rodar o Godot)
434 arquivos antes e depois, sem colisão de nomes; todo `res://` das cenas, recursos e scripts aponta para um arquivo existente,
os 5 caminhos montados com `%`
(gema, coração, gêiser, meteoro, ácido) apontam para pastas existentes; nas linhas alteradas só mudou o trecho `res://`.
**Não foi possível abrir o jogo no Godot** — o teste real é o checklist abaixo.

## Checklist de teste (5 minutos, no Godot)
1. Abra o `project.godot` desta pasta (não há `.godot/`; o Godot recria o cache e importa a arte na 1ª abertura).
2. `Project > Reload Current Project` se aparecerem erros de classe na 1ª abertura.
3. F5: menu abre com fundo e botões → JOGAR → cutscenes → seleção de planetas (fundo, molduras, nomes).
4. Mercúrio: cutscene "ativistas" + Space Invaders tocando música; tecla O vence na hora.
5. Vênus: fase de plataforma com fundo, tiles, chuva/raios, gêiseres, gemas, corações, inimigos lava e voador.
6. Arena do MAGNAR: título, barra de vida, ataques (ácido, meteoros, raios com som).
7. Painel **Output**: não deve haver "Cannot open file" / "Invalid scene".

## Pendências
| # | Situação | Proposta |
|---|---|---|
| 1 | ~~Pasta de props de Vênus ausente~~ **Corrigido:** a pasta existia (a primeira varredura parou em 5 níveis de pasta e não a viu). Os 29 PNGs foram copiados para `assets/environments/venus/props/`. | — |
| 2 | Vários scripts não têm `.uid` (ex.: `world/*`, `entities/bosses/magnar/*`). | Nada a fazer: o Godot gera ao abrir. Versione os `.uid` novos. |
| 3 | `tools/art/gen_backgrounds.py` e `gen_venus_bg.py` geram `bg_sky/far/mid/near/fore.png`, que nenhuma cena usa hoje (a fase usa `bg_scene.png`). | Já gravam em `environments/venus/backgrounds/`; decidir se continuam. |
| 4 | Algumas pastas novas (`world/*`, `components/platformer/*`, `ui/platformer_hud`) não têm README próprio; a descrição está em `levels/platformer/README.md`. | Criar READMEs curtos quando essas peças forem fundidas com as de Marte. |
| 5 | Textos que citam teclas são fixos: `data/cutscenes.gd` (C/F/Q), dica e ícones de `ui/platformer_hud/platformer_hud.gd`. Não acompanham o remapeamento. | Trocar a letra por `Settings.key_label(&"special_pulse")` etc. (mudança pequena de código, ainda não feita). |

## Etapa 2 (feita): camadas de colisão e mapa de teclas finais
**Camadas** (`project.godot`): 1 world | 2 player | 3 enemy | 4 player_projectile | 5 enemy_projectile | 6 oneway | 7 breakable.
Só a 7 é nova (nenhuma cena de Vênus a usa ainda). Nenhuma outra camada reservada. Tabela: `docs/ARCHITECTURE.md`, seção 5.

**Teclas** (`core/controls/controls.gd`, único mapa):
| Ação | Antes (Vênus) | Agora |
|---|---|---|
| dash | L ou SHIFT | SHIFT (L passou a ser a estocada) |
| pausa | P ou ESC | ESC |
| estocada / arremessar lança / para cima | — | L / I / U (`attack_thrust`, `throw_spear`, `throw_spear_up`, ações de Marte) |
| gancho de Marte (`hook`), agachar de Marte (`crouch`) | — | apelidos de `grapple` (E) e `move_down` (S/↓) |
| golpe e laser de Mercúrio (`attack`, `laser`) | — | apelidos de `attack_spear` (K) e `attack_laser` (J) |
| demais | iguais | iguais (A/D/setas, ESPAÇO/W/↑, S/↓, J, K, E, C/F/Q, R, M) |

Mercúrio: o player próprio da fase (`levels/platformer/mercury/scripts/player.gd`) cria `attack` (J/X) e `laser` (I/C) **só se ainda
não existirem**. Como colidiriam com laser/arremesso/canhão, viraram apelidos de `attack_spear` (K) e `attack_laser` (J); `grapple`,
`jump` e `move_down` ele já usa com os nomes daqui. As placas de tutorial de Mercúrio leem as teclas do InputMap, então mostram as certas.

Código alterado (só teclas, nada de regra de jogo):
- `core/controls/controls.gd`: novo `BINDINGS`, `ALIASES` e `sync_aliases()`.
- `core/settings/settings.gd`: `REBINDABLE` ganhou agachar, estocada, arremessar e arremessar para cima (e "Lança" virou
  "Golpe corpo a corpo"); `_apply_key()` e `reset_keys()` chamam `Controls.sync_aliases()` para os apelidos seguirem o remapeamento.
- `ui/platformer_hud/platformer_hud.gd`: texto de dica "L dash" → "SHIFT dash".

Cutscenes (`data/cutscenes.gd`): citam C (canhão, Mercúrio), F (escudo, Vênus) e Q (pulso, Marte) — conferem com o mapa.
Atenção: esses textos, a dica do HUD e as letras dos ícones de poder no HUD são **fixos**; se o jogador remapear, eles continuam
mostrando a tecla padrão (pendência 5).

Checklist rápido: Configurações > Controles lista as 15 ações; "Restaurar padrão" volta para a tabela acima; SHIFT dá dash,
L não faz nada em Vênus (estocada só existe com a espada de Marte); ESC pausa e P não pausa mais.

## Etapa 3 (feita): fase de plataforma de Mercúrio no projeto unificado

Origem: branch `mercury`, pasta `levels/platformer/mercury/` (a branch inteira era a base antiga "Invasores" + essa pasta;
só a pasta de Mercúrio foi trazida). 85 arquivos entraram; os autoloads `MercuryManager` e `MusicManager` foram removidos.

### Onde cada peça ficou
| Branch mercury (`levels/platformer/mercury/…`) | Projeto unificado | Classe |
|---|---|---|
| `scripts/player.gd`, `player.tscn`, `grapple.gd` | `entities/players/mercury/player_mercury.*`, `grapple.gd` | `Player` → **`PlayerMercury`**, `Grapple` → `MercuryGrapple` (o `PlayerMars` tem um `enum Grapple`) |
| `scripts/laser_bolt.gd` | `entities/projectiles/mercury_laser_bolt.gd` | `LaserBolt` → `MercuryLaserBolt` |
| `scripts/lampesouro.gd`, `lampisouro.tscn` | `entities/enemies/lampesouro/lampesouro.*` | `Lampesouro` |
| `scripts/robo_minerador.*` | `entities/enemies/robo_minerador/` | `RoboMinerador` |
| `scripts/enemy_safety.gd` | `entities/enemies/enemy_safety.gd` (ajuda dos inimigos a não cair de bordas) | — |
| `scripts/boss.gd`, `boss_projectile.*`, `energy_core.gd`, `batery.tscn` | `entities/bosses/program/` (`boss_program.gd`, `energy_core.tscn`…) | `Boss` → `BossProgram` (Pr0gr4m-revive), `EnergyCore` |
| `scripts/boss_room.gd`, `boss_door.gd` | `world/boss_room/`, `world/boss_door/` | `BossRoom`, `BossDoor` |
| `checkpoint`, `upgrade_pickup`, `spikes`, `breakable_wall`, `vanishing_platform` (+ `vanishplataform.tscn`), `grapple_point`, `bounce_crystal`, `tutorial_sign`, `wind_sign` | `world/<nome>/` | `UpgradePickup`, `TutorialSign`, `WindSign` |
| `scripts/wind_zone.gd` | `world/gust_zone/gust_zone.gd` | `WindZone` → **`GustZone`** (Vênus já tem `WindZone`) |
| `scripts/h_box_container.gd` | `ui/mercury_hud/mercury_health_bar.gd` | `HealthBar` → `MercuryHealthBar` |
| `mercury.tscn`, `scripts/level.gd`, `level_exit.gd`, `boss_scene.tscn` | `levels/platformer/mercury/` (`mercury.tscn`, `mercury_level.gd`, `mercury_exit.gd`, `boss_arena.tscn`) | `MercuryLevel` (agora `extends LevelBase`) |
| `scripts/mercury_manager.gd`, `music_manager.gd` | **removidos** (ver abaixo) | — |
| `images/player_*` | `assets/characters/player_mercury/` | — |
| `images/lampesouro_*`, `images/robo_minerador_*` | `assets/characters/enemies/{lampesouro,robo_minerador}/` | — |
| `images/boss_*` | `assets/characters/bosses/program/` | — |
| `art/backgrounds/arena_boss.png`, `0eb400d7-….png` | `assets/environments/mercury/backgrounds/` (`arena_boss.png`, **`fundo_mercurio.png`**) | — |
| `art/tiles/*`, `cd646e27-….png`, `cenário_2.png`, `scripts/boss_tile1png.png`, `images/fundo_transparente_boss.png` | `assets/environments/mercury/tiles/` (**`tiles_mercurio_v1.png`**, **`cenario_2.png`**, `boss_tile1.png`…) | — |
| `art/props/porta_chefe.png`, `images/vanish_platform.png` | `assets/environments/mercury/props/` | — |
| `art/audio/music/*.mp3` | `assets/audio/music/` | — |

### `tile_set_test/` — os dois são usados, então vieram
- `tile_mercury_1.tres` → camada `TileMapLayer` de `mercury.tscn` (chão antigo, ainda com tiles pintados) → `assets/environments/mercury/tiles/tile_mercury_1.tres`.
- `new_tile_set.tres` → camada `ArenaLayer` da arena do chefe → `assets/environments/mercury/tiles/tiles_arena_chefe.tres`.

### Autoloads removidos e para onde foi cada coisa
| Era do `MercuryManager` / `MusicManager` | Agora |
|---|---|
| checkpoints, melhorias (`double_jump`), coletáveis | `GameState` (`get/set/clear_checkpoint`, `has/unlock_upgrade`, `collect/has_collected`), **salvos** em `user://progress.cfg` junto do progresso |
| `complete_level()` / troca de fase / fade / "fim da demo" | a fase emite `EventBus.level_completed` (contrato `LevelBase`); o `SceneManager` volta à seleção e libera Vênus |
| `restart_from_checkpoint()` ao morrer | `fail_level()` → tela de fim; ENTER = `retry_current()` recarrega a fase e o herói nasce no último checkpoint |
| música da fase e do chefe | autoload `Music`: suporte a MP3/OGG com loop e faixas `under_the_white_sun` (fase) e `mercury_overclocked` (chefe); `play_track(id, true)` recomeça; `current_track()` |

### Decisões desta etapa
- **Checkpoints:** "tentar de novo" mantém o checkpoint; entrar no planeta pela seleção (`start_planet`) zera os checkpoints; vencer a fase também.
- **Melhorias:** o pulo duplo vale para o resto do jogo e fica salvo (antes sumia ao fechar o jogo). F10 na seleção zera junto com o progresso.
  Os heróis de Vênus e Marte ainda não leem `GameState.has_upgrade` (vem com a unificação dos heróis).
- **Placas de tutorial:** mantidas. Os textos usam `{attack}`, `{grapple}`, `{jump}`, `{down}` (e agora `{laser}`, `{dash}`), trocados pelas teclas atuais do `Controls`, então acompanham o remapeamento.
- **Teclas:** `PlayerMercury` lê `attack_spear` (K), `attack_laser` (J), `grapple` (E), `jump`, `move_*` do `Controls`; o `DEFAULT_KEYS` saiu. Em Mercúrio o golpe era J e o gancho K: agora segue o mapa da etapa 2.
  Os apelidos `attack` e `laser` saíram do `Controls.ALIASES` (ninguém mais usa).
- **Planetas liberados:** `GameState.MIN_UNLOCKED` voltou para 1 (só Mercúrio no começo), como o comentário pedia. F9 na seleção libera todos.
- **Pausa:** `mercury.tscn` ganhou o `PauseMenu` padrão (ESC).
- Removidos `uid=` dos `ext_resource` (só caminho, como nas outras cenas). As `.import` vieram com o caminho novo; o Godot reimporta ao abrir.

### Camadas de colisão: Mercúrio → etapa 2
| Mercúrio | Etapa 2 |
|---|---|
| 1 jogador (e o padrão de Áreas/corpos sem camada definida) | 2 `player` |
| 2 chão, paredes, portas, tilesets | 1 `world` |
| 3 plataformas (que somem, camada 2 do tileset da arena) | 1 `world` (são sólidas, não `oneway`) |
| 4 inimigos e chefe | 3 `enemy` |
| 6 objetos que o golpe acerta (cristal de quique, bateria do chefe) | 7 `breakable` |
| 7 barreira invisível que só segura inimigos | 7 `breakable` (os heróis não colidem com ela; o laser de Mercúrio a atravessa) |

Resultado: herói mask 1; golpes mask 68 (enemy + breakable); inimigos layer 4, mask 65 (world + barreira); laser de Mercúrio testa 1 + 4 + 64;
esfera do chefe layer 5 (16), mask 3 (world + player); gatilhos (checkpoint, espinhos, vento, melhoria, sala do chefe, saída) layer 0, mask 2.

### Fluxo de Mercúrio no jogo
Seleção → cutscene "ativistas" → Space Invaders `level_01` → cutscene "mercurio" → **`mercury.tscn`** (música `under_the_white_sun`) →
sala do chefe (portas fecham, música `mercury_overclocked`) → Pr0gr4m-revive cai → portas abrem → saída → `level_completed` → seleção (Vênus liberado).

### Checklist de teste de Mercúrio (no Godot)
1. Seleção: só Mercúrio liberado (ou F9). Jogue até descer no planeta: a música troca para `under_the_white_sun`.
2. J atira laser, K golpeia, E gancho nos pontos azuis, ↓ + K no ar quica no cristal; as placas mostram essas letras.
3. Pegue o pulo duplo (depois do vento), passe um checkpoint, morra: tela de fim → ENTER volta no checkpoint, com o pulo duplo.
4. Sala do chefe: portas fecham, música do chefe, câmera trava; vença e passe pela saída → seleção com Vênus liberado.
5. ESC pausa. Output sem "Cannot open file" / "Invalid scene" / "Could not find type".

### Pendências novas
| # | Situação | Proposta |
|---|---|---|
| ME1 | ~~Três heróis e três HUDs~~ | **Resolvido na Etapa 5** (herói e HUD únicos); as três bases de fase ficaram, ver Etapa 5 |
| ME2 | A placa de vento diz "atravesse com o dash"; o herói agora tem dash, mas só depois de pegar a melhoria `dash` | Pôr o coletável de dash antes da placa (ver `world/upgrade_pickup/README.md`) |
| ME3 | `breakable_wall` em `mercury.tscn` não tem colisão nem sprite ligados (na branch ninguém colidia com ela) | Ficou inerte (layer 0); ligar ou apagar no editor |
| ME4 | ~~`position` repetida no herói de `mercury.tscn`~~ | Resolvido (o nó do herói foi trocado na Etapa 5) |

## Etapa 4 (feita): fase de plataforma de Marte no projeto unificado
Origem: `Trabalho_de_Games-branch_mars_development`. Entraram **159 arquivos** (150 novos + 9 renomeados); 67 já eram idênticos;
os demais que diferiam foram **comparados e mesclados** (tabela abaixo). Escolhas nos campos em branco do pedido = as sugestões:
ondas 6→12 com 6 tiros por nave, atalhos de debug só pelo editor, música provisória gerada.

### O que entrou (mesma estrutura de Marte)
`levels/platformer/mars/` (fase, `boss_encounter`, `backdrop/`), `entities/enemies/{cloud,golem,mud,spider}`, `entities/bosses/golem`,
`world/{breakable,crumble_platform,damage_geyser,geyser_platform,hook,pickup,spider_geyser,zone_trigger}`,
`components/platformer/{floor_zone,safe_fall_zone,screen_lock,storm,survival,terrain_skin}`, `components/{kill_zone,monster_sprite}`,
`effects/{red_smoke,sand_burst}`, `data/definitions/{planet_physics,survival_rules}.gd`, `data/physics/*`, `ui/screen_overlays`,
`entities/projectiles/spear_throw.tscn`, `debug/mars_debug.gd`, `assets/environments/mars/*`, `assets/characters/monsters/*` (com os `.import`).

### Mesmo nome, coisa diferente → a versão de Marte ganhou nome próprio
| Em Marte | No unificado | Por quê |
|---|---|---|
| `entities/players/platformer/player_platformer.*` (`PlayerPlatformer`) | `entities/players/mars/player_mars.*` (**`PlayerMars`**) | Herói de Marte continua separado por enquanto |
| `levels/platformer/platformer_level.*` (`PlatformerLevel`) | `levels/platformer/mars/mars_base_level.*` (`MarsBaseLevel`) | Base de Marte (câmera presa ao piso, sobrevivência) ≠ base de Vênus (mapa ASCII) |
| `ui/platformer_hud/platformer_hud.*` (`PlatformerHud`) | `ui/mars_hud/mars_hud.*` (`MarsHud`) | HUD de sobrevivência ≠ HUD de Vênus |
| `world/level_exit/level_exit.*` (`LevelExit`) | `world/cave_exit/cave_exit.*` (`CaveExit`) | Saída de Marte só abre sem inimigos `must_kill` ≠ farol de Vênus |
Os nomes foram trocados em todos os arquivos de Marte (classes, caminhos, nomes de nó nas cenas). Os `uid=` das referências nas cenas
de Marte foram retirados (ficam só os caminhos, como nas cenas de Vênus); nenhum UID repetido no projeto.

### Arquivos com o mesmo caminho e conteúdo diferente — o que foi mesclado
| Arquivo | Diferença | Resultado |
|---|---|---|
| `levels/base/level_base.gd` | Marte grava `GameState.current_level_path` | **Mesclado**: entrou a linha de Marte |
| `core/game_state/game_state.gd` | Marte: só pontuação + `current_level_path`; Vênus: progresso, poderes, cutscenes | **Vênus** + `current_level_path` |
| `core/scene_manager/scene_manager.gd` | Marte: fluxo antigo menu→fase1→2→3, `confirm_end` recarrega pelo caminho | **Vênus** (seleção de planetas, viagem→planeta→chefe). `retry_current()` passou a usar `current_level_path` quando a fase não veio da campanha (ex.: aberta com F6) |
| `entities/projectiles/projectile.gd` | Marte: margem de 250 px e remoção **adiada** ao bater no cenário (o acerto no Hurtbox do mesmo quadro conta) | **Mesclado**: mantém o `_spent` de Vênus + as duas mudanças de Marte |
| `ui/end_screen/end_screen.gd` | Marte: `confirm_end()` / `go_to_menu()` | **Vênus** (`retry_current()` / volta aos planetas); o "tentar de novo" de Marte está coberto pelo item acima |
| `components/health/health_component.gd` | Marte não tem `heal()` | **Vênus** (Marte não usa) |
| `data/definitions/level_data.gd` | Marte não tem `planet_scene`, cutscenes, chefe, poder, músicas | **Vênus** |
| `data/campaign.gd`, `data/levels/level_0{1,2}.tres` | versões antigas em Marte | **Vênus** |
| `data/levels/level_03.tres` | Marte: a fase de plataforma era a própria fase 3 | **Novo**: nave `level_03` + `planet_scene = mars_level.tscn`, `boss_scene` vazio, `planet_music = mars` |
| `levels/shooter/shooter_level.gd`, `ui/hud/hud.gd`, `ui/main_menu/*` | Marte não tem tecla O, barras novas, botões; menu de Marte tinha atalhos 1/2/3 | **Vênus** (atalhos 1/2/3 descartados; a seleção de planetas já tem F9/F10) |
| `core/controls/controls.gd`, `project.godot` | resolvidos na Etapa 2 (apelidos `hook`/`crouch`; camada 7 = breakable) | **Unificado** |
| READMEs de módulos comuns | textos antigos | **Unificado** (os de Marte que importam foram movidos junto com os arquivos renomeados) |

### Outras mudanças desta etapa
- **Camada 7**: `cracked_wall`/`stalactite` 32 → 64; a lança arremessada (`spear_throw`) máscara 37 → 69 (1+4+64).
- **Onda de Marte**: `data/waves/level_03_waves.tres` + `levels/shooter/level_03/level_03.tscn` + inimigo `data/enemies/triangle_mars.tres`
  (6 de vida). Ondas de 6 a 12 naves (igual à 2), porém naves com 6 tiros, mais rápidas (170 + 26/onda; Vênus 150 + 22) e atirando
  mais (1,2 s → mín. 0,5 s; Vênus 1,4 s → 0,6 s).
- **`terrain_skin.gd`**: `const DIR` virou `@export_dir var skin_dir` (padrão = pasta de Marte; comportamento igual).
- **`sand_blast`**: não existe mais na branch de Marte (já tinha sido apagado); nada a fazer.
- **Debug**: `debug/mars_debug.gd` (F1–F11, Home) e F12 do `boss_encounter.gd` só funcionam com `OS.has_feature("editor")`, isto é,
  rodando pelo editor. No jogo exportado não fazem nada. O nó `MarsDebug` continua na cena.
- **Música**: `assets/audio/music/bgm_mars.wav` (34 s, loop) gerada por `tools/audio/gen_music2.py` (nova entrada `bgm_mars.wav`; agora
  dá para gerar só uma faixa: `python tools/audio/gen_music2.py bgm_mars.wav`). Registrada como `mars` em `core/music/music.gd`.

### Fluxo de Marte no jogo
Seleção → Marte → viagem (`level_03`, música `travel_mars`) → poder PULSO → cutscene "marte" → `mars_level` (música `mars`) →
sair da caverna dispara o Golem → Golem derrotado → clareia → volta à seleção (é o último planeta). Morrer: "FIM DE JOGO", ENTER repete a fase de Marte.

### Checklist de teste de Marte (no Godot)
1. Seleção de planetas → Marte (F9 na seleção libera todos os planetas; F10 zera o progresso) → a viagem tem naves mais resistentes.
2. Na superfície: céu/cânions, plataformas que desabam, gêiseres, monstros de lama/nuvem/aranha, tempestade, frio e "agache".
3. Gancho no **E**, agachar **S/↓**, estocada **L** (com a espada), arremessar lança **I/U**: a lança quebra a parede trincada e a estalactite.
4. Atalhos F1–F11 (só pelo editor) para pular pontos; saia da caverna e confirme que o Golem aparece e ataca.
5. Output sem "Cannot open file" / "Invalid scene" / "Could not find type".

### Pendências novas
| # | Situação | Proposta |
|---|---|---|
| M1 | ~~Dois heróis~~ | **Resolvido na Etapa 5** (C/F/Q e HUD de Vênus valem em Marte) |
| M2 | ~~Dois HUDs~~ resolvido na Etapa 5. Bases de fase continuam separadas (cada planeta monta o mapa de um jeito) | Só unificar se aparecer código repetido entre elas |
| M3 | A arte dos monstros de Marte está em `assets/characters/monsters/<nome>/`, fora do padrão `characters/enemies/<nome>/` | Mover junto com os caminhos do `monster_sprite`/cenas numa etapa de arte |
| M4 | `bgm_mars.wav` é provisória (gerada) | Trocar pelo arquivo final mantendo o nome, ou mudar o caminho em `TRACKS` |
| M5 | Ao vencer Marte (último planeta) o jogo volta à seleção, sem tela de vitória | Decidir o final (os finais dependem dos itens-chave, segundo o GDD) |

## Etapa 5 (feita): um herói só e o HUD de Vênus nos três planetas

### O que mudou
- **Herói único:** `PlayerPlatformer` (`entities/players/platformer/`) agora joga Mercúrio, Vênus e Marte.
  `entities/players/mars/` (`PlayerMars`) e `entities/players/mercury/` (`PlayerMercury`, `MercuryGrapple`) foram **apagados**,
  junto com `entities/projectiles/mercury_laser_bolt.gd`. Todas as referências (inimigos, objetos, chefes, fases) apontam para `PlayerPlatformer`.
- **Movimento padrão:** um único jeito de se mover (o de Vênus: aceleração rápida, coyote time, buffer, pulo variável,
  deslizar/pular na parede, dash, gancho com balanço). Os números por planeta ficam no `PlanetPhysics` (`data/physics/*_physics.tres`),
  que cada fase põe no campo **physics** do herói. Os valores reproduzem a gravidade, a altura do pulo e a velocidade que cada fase já usava.
- **Melhorias valem para o resto do jogo:** `double_jump`, `dash` e `sword` ficam no `GameState`. O dash entrou em Mercúrio como melhoria
  (coloquem o coletável onde quiserem; ver `world/upgrade_pickup/README.md`). Vênus entrega pulo duplo e dash (`granted_upgrades`),
  porque a fase foi desenhada com eles. A espada de Marte também passa a valer nos outros planetas.
- **HUD padrão nos três:** `PlatformerHud` (vida + munição + poderes Q/F/C + avisos). `ui/mars_hud/` e `ui/mercury_hud/` foram apagados.
  Em Marte, uma linha de texto **provisória** mostra traje/frio/agachar/sufocar até o HUD do traje.
- **Ataques acham o alvo nos três planetas:** `components/damage/damage.gd` (Hurtbox de Vênus/Marte ou `take_damage` de Mercúrio).
  O laser e a lança arremessada (`Projectile`) ganharam `hits_take_damage` e `breaks_blocks`. Pulso e canhão também acertam inimigos de Marte e Mercúrio.
- `Controls.ALIASES` ficou vazio (`hook`, `crouch` saíram; ninguém mais usa).

### De onde veio cada mecânica
| Mecânica | Veio de | Observação |
|---|---|---|
| Corrida, pulo variável, coyote, buffer, parede, dash, câmera | Vênus | dash agora é melhoria |
| Pulo duplo | Vênus/Mercúrio | melhoria `double_jump` |
| Gancho com balanço | Vênus + Mercúrio | mira nos grupos `grapple_anchor`, `grapple_point` e `hook_anchors`; o balanço tem gravidade mínima de 980 (ideia de Mercúrio) |
| Golpe para baixo que quica (cristais) | Mercúrio | ↓ + K no ar |
| Agachar, golpe rente ao chão, espada (corte/estocada), lança arremessada | Marte | lança arremessada agora vale em todo planeta |
| Agarrão da lama, paralisia, gêiser, empurrões, dano de queda, sobrevivência | Marte | queda e sobrevivência só onde o `PlanetPhysics` liga |
| Vento | os três | `wind_x` (Vênus), `set_wind` (Mercúrio), `wind_push` (bordas de Marte) |
| Poderes Q/F/C | Vênus | agora em todo planeta |

### Decisões
- **Pulo de parede:** ficou o de Vênus (segure contra a parede e pule). Em Mercúrio e Marte era "virar para o outro lado e pular"; com o novo dá para subir
  uma parede só voltando para ela no ar.
- **Gancho:** é habilidade básica nos três planetas (era sempre ligado em Vênus e Mercúrio). Em Marte ele **balança** em vez de puxar até a pedra e ficar
  pendurado; `is_anchored()` vale enquanto estiver no gancho (o golem continua sem conseguir derrubar).
- **Vida:** a mesma em todo planeta, pela dificuldade (8 / 5 / 3). Marte usava 10.
- **Visual:** a arte do astronauta de Vênus em todo planeta. A de Mercúrio ficou guardada em `assets/characters/player_mercury/` (sem uso).
- **Tamanho:** 50×100 px (Marte usava 45×90; Mercúrio, uma cápsula de 92 px).
- **Golpe:** dano 2 (Mercúrio usava 1).
- **Mercúrio:** o `StartPosition` andou 73 px para a direita (o herói antigo tinha a origem deslocada); morrer espera 1,5 s antes da tela de fim, como nos outros.
- **Câmera em Marte:** a do herói fica desligada e a `ScreenLock` filma; `PlayerPlatformer.shake()` treme a câmera que estiver ativa.

### Pendências novas
| # | Situação | Proposta |
|---|---|---|
| H1 | HUD do traje (Marte) ainda é uma linha de texto provisória | Desenhar o HUD do traje (próxima etapa combinada) |
| H2 | Marte, Mercúrio e Vênus precisam ser rejogados com o herói novo (pulo de parede, gancho com balanço, golpe 2, vida pela dificuldade) | Testar o checklist abaixo e ajustar os números no `PlanetPhysics`/herói |
| H3 | O item de gancho de Marte (atrás da parede trincada) não libera mais nada | Trocar por outro item (ex.: munição, vida) ou apagar |
| H4 | Com as melhorias valendo para sempre, Marte fica mais fácil (pulo duplo/dash de Mercúrio e Vênus) | Avaliar no teste; se precisar, o `PlanetPhysics` pode ganhar uma lista de melhorias bloqueadas |
| H5 | A dica de teclas do HUD é texto fixo (não segue o remapeamento) | Mesmo caso da pendência 5 |

### Checklist de teste (no Godot)
1. **Mercúrio (F6 em `mercury.tscn`):** corre, pula alto e devagar, J laser com munição (R recarrega), K golpe, ↓+K no cristal quica, E gancho nos pontos
   azuis (balança), pulo duplo depois da melhoria, sala do chefe, vida/munição no canto. Morrer → tela de fim → ENTER volta no checkpoint.
2. **Vênus (F6 em `venus_level.tscn`):** igual a antes; pulo duplo e dash já liberados; Q/F/C se ganhos.
3. **Marte (F6 em `mars_level.tscn`):** gravidade de Marte, dano de queda, linha de sobrevivência no HUD, lama agarra (aperte pulo para soltar),
   gêiser lança, I/U lança arremessada quebra parede trincada e estalactite (golpe e laser não quebram), espada (corte/estocada), gancho no vão de 1190 px.
4. Output sem erros vermelhos.

## Extra: barra de vida e letreiro do Pr0gr4m-revive (Mercúrio)
- `ui/boss_bar/boss_bar.gd` (`BossBar`) + `program_boss_bar.tscn`, instanciada em `boss_arena.tscn`.
- Ao começar a luta: letreiro "PROGR4M-REVIVE — O último bastião de Mercúrio" no meio da tela; a barra (60% do tamanho) desce no alto, ao centro.
- Vida desce da direita para a esquerda (com faixa clara do dano); as duas luzes azuis = baterias (`EnergyCore`): cada uma destruída apaga uma.
- Arte recortada por `tools/art/slice_boss_bar.py` a partir dos originais em `assets/ui/boss/program/source/`.

## Correções: travadas e plataformas de Marte
- **Travadas ao escolher o planeta, depois das cutscenes e no "tentar de novo":** cada troca de tela carregava o planeta inteiro de novo do disco
  (`Campaign.get_level()` = `load()` com todas as cenas, texturas e músicas, e nada segurava na memória). Agora o `SceneManager` carrega o planeta
  **uma vez, em segundo plano** (tela "Carregando..." sem congelar) e guarda em `_level` até voltar à seleção. O `Music` guarda as faixas já lidas
  e a sala do chefe pré-carrega a música da luta (`Music.preload_track`).
- **Plataformas de gêiser de Marte lançando o herói:** sair/pular de uma plataforma subindo somava a velocidade dela (700 px/s) ao pulo, e com a
  gravidade de Marte o herói subia mais de 1300 px e morria na queda. O herói agora usa `platform_on_leave = DO_NOTHING`, e a plataforma sobe a
  350 px/s freando nos últimos 160 px.

## Extra: cristal de Mercúrio
- O Pr0gr4m-revive agora deixa um cristal azul ao morrer (`EnergyGem.mercury()`, mesmo comportamento da Energia Matriz de Vênus).
- As portas da arena só abrem depois que o jogador coleta o cristal (`BossRoom.drop_crystal`).
- Arte: `assets/objects/gem_mercury/gem_00..32.png` (200x230), recortada da folha em `assets/objects/gem_mercury/source/`.
  Quadros: aparecer 0–3, materializar 4–8, flutuar 9–16, brilho 17–24, sumir 25–32.
- `EnergyGem` ficou configurável (arte, quantidade de quadros, listas por etapa, escala); `EnergyGem.new()` continua sendo o de Vênus.

## Extra: checkpoint de Mercúrio
- Arte nova do checkpoint: poste vazio antes de ser pego; ao tocar, a bandeira azul aparece e fica hasteada.
- `assets/objects/checkpoint_mercury/checkpoint_00..03.png` (00 = bandeira cheia, 03 = poste vazio).
- `checkpoint.gd` cria o sprite sozinho e apoia a base no chão; `Checkpoint1` e `Checkpoint2` deixaram de ser invisíveis.

## Extra: correções em Mercúrio (bandeira, câmera, cristal)
- Checkpoint: a bandeira tem `z_index = 1` (as camadas de tiles vêm depois na árvore e cobriam o poste); aviso claro se a arte não foi importada.
- Câmera: `MercuryLevel.auto_camera_bounds` estende os limites para cobrir todo o terreno pintado (marcadores continuam valendo).
- Cristal do chefe: o raio que acha o chão parte da altura do chefe (antes partia do topo da arena e podia bater no teto,
  deixando o cristal fora da tela); o cristal tem `z_index = 5`.

## Extra: arte dos espinhos de Mercúrio
- `world/spikes/spikes.gd` monta uma fileira de espinhos de chão com a largura do retângulo de colisão (substitui o Polygon2D provisório).
- Arte em `assets/objects/spikes_mercury/` (pontas + peça do meio, recortadas da folha em `source/`), mais 12 peças soltas em `pieces/`.
- Só as peças de chão foram usadas (as de parede/teto da folha ficaram de fora).

## Conflitos previstos antes das etapas 3 e 4 (todos resolvidos — mantido como histórico)
- **Mesmos caminhos** já existem em Marte (prova de que o padrão bate, mas exigem fusão manual, não cópia): `core/*`, `data/campaign.gd`,
  `data/definitions/*`, `data/levels/*.tres`, `entities/players/*`, `entities/enemies/triangle/*`, `levels/platformer/platformer_level.*`,
  `ui/platformer_hud/platformer_hud.gd`, `world/level_exit/level_exit.gd`, `ui/{hud,main_menu,pause_menu,end_screen}/*`, `project.godot`.
- **Camada de colisão 6** (resolvido na Etapa 2): fica `oneway`; `breakable` passou para a **camada 7 (valor 64)**. Ao trazer Marte,
  troque nas cenas/scripts de Marte o valor 32 dos blocos quebráveis (layer/mask) por 64.
- **Teclas de Marte** (resolvido na Etapa 2): o gancho de Marte era Q (`hook`) e colidia com o pulso; agora é E, via apelido
  `hook` → `grapple`. `crouch` virou apelido de `move_down`. Nenhuma linha de Marte precisa mudar por causa disso.
- **Atalhos de debug de Marte** (`debug/mars_debug.gd` F1–F11, Home; `boss_encounter.gd` F12; menu 1/2/3) colidem com F9/F10
  da seleção de planetas de Vênus. Decidir ao trazer Marte (sugestão: só ativos em `OS.is_debug_build()`, como o F12).
- **Autoloads**: Vênus tem `Music` e `Settings`, que Marte não tem; manter os dois.
- **Parallax**: Vênus usa `components/platformer/backdrop/`; Marte tem `levels/platformer/mars/backdrop/`. Avaliar se Marte passa a usar o genérico.
- **`terrain_skin.gd` de Marte** tem caminho fixo de Marte (pendência 1 da Fase 2 de Marte); com Vênus no mesmo projeto, vale fazer o `@export var skin_dir`.
