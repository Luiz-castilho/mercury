# levels/platformer/mercury
Fase de plataforma de **Mercúrio** (veio da branch `mercury` na Etapa 3). Ligada ao planeta por `data/levels/level_01.tres`
(`planet_scene` = `mercury.tscn`, `planet_music` = `under_the_white_sun`).

| Arquivo | Função |
|---|---|
| `mercury.tscn` | A fase: tiles pintados no editor (`TerrenoNovo`, `PecasMercurio`, `CenarioFundo`, `TileMapLayer`), inimigos, placas, checkpoints, melhoria de pulo duplo, arena do chefe e pausa |
| `mercury_level.gd` | `MercuryLevel extends LevelBase`: posiciona o herói (último checkpoint do `GameState`), limita a câmera, morte → `fail_level()`, `finish_level()` → `complete_level()` |
| `boss_arena.tscn` | Sala do chefe Pr0gr4m-revive: chefe, 2 baterias (`EnergyCore`), portas, gatilho `BossRoom`, saída, barreiras que só seguram inimigos, barra de vida + letreiro (`ProgramBossBar`) |
| `mercury_exit.gd` | Saída atrás da porta da arena: chama `MercuryLevel.finish_level()` |

Herói: o `PlayerPlatformer` de todos os planetas, com `data/physics/mercury_physics.tres`. HUD: o padrão (`PlatformerHud`), criado pela
`MercuryLevel`. Peças reutilizáveis ficam fora desta pasta: inimigos em `entities/enemies/{lampesouro,robo_minerador}/`,
chefe em `entities/bosses/program/`, objetos em `world/`, arte em `assets/environments/mercury/` e `assets/characters/`.

Morte: tela de fim (ENTER tenta de novo do último checkpoint, ESC volta aos planetas). Checkpoint e pulo duplo ficam no `GameState`.

Câmera: os limites cobrem sozinhos todo o terreno pintado (qualquer `TileMapLayer` da fase, inclusive a arena) somado aos
marcadores `CameraTopLeft`/`CameraBottomRight`. Aumentar o mapa não exige mover os marcadores; desligue `auto_camera_bounds`
para voltar a usar só os marcadores. A queda é fatal `fall_margin` px abaixo do limite inferior.
