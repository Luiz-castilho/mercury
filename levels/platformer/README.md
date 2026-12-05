# levels/platformer
Fases de plataforma (a superfície do planeta, jogada DEPOIS da viagem de nave).

## Fluxo
seleção de planeta -> fase de nave (viagem) -> **fase de plataforma do planeta** -> libera o próximo planeta.
Quem liga isso é o `SceneManager` + o campo `planet_scene` do `LevelData`
(`level_01.tres` -> `mercury/mercury.tscn`, `level_02.tres` -> Vênus, `level_03.tres` -> `mars/mars_level.tscn`).
Planeta sem `planet_scene` conclui direto depois da viagem.

## Arquivos
(Desde a unificação, peças genéricas saíram desta pasta: ver `docs/MIGRATION.md`.)

| Arquivo | Função |
|---|---|
| `platformer_level.gd` | Base das fases de plataforma: monta tiles, espinhos, recursos, chegada, props, limites da câmera e HUD a partir de um mapa |
| `components/platformer/terrain_builder/terrain_builder.gd` | Lê o mapa ASCII e escolhe o tile certo (autotile por bordas expostas) |
| `components/platformer/backdrop/` (`backdrop.gd` + `backdrop_layer.gd`) | Parallax em camadas (próprio, sem depender de versão do Godot) |
| `world/resource_pickup/` / `world/hazard_zone/` / `world/level_exit/` | Recurso coletável / espinhos / farol de chegada |
| `ui/platformer_hud/platformer_hud.gd` | Vida, contador de recursos, banners |
| `mercury/` | Fase de Mercúrio: `mercury.tscn` (tiles pintados no editor), `mercury_level.gd`, `boss_arena.tscn`, `mercury_exit.gd`. Ver `mercury/README.md` |
| `venus/` | Fase de Vênus: `venus_level.tscn`, `venus_layout.gd` (mapa + props), `venus_tileset.tres`, `venus_weather.gd`, arena do boss |
| `world/wind_zone/` / `world/lava_vent/` / `venus/venus_weather.gd` | Vento em rajadas / fenda que entra em erupção / chuva virga + relâmpagos |
| `platformer_level.tscn` | Cena de teste antiga (chão reto) — F6 para testar só o movimento |

## Editar o mapa de Vênus
Abra `venus/venus_layout.gd`. Cada caractere = 1 tile de 64 px:
`.` vazio | `#` rocha | `D` poeira | `C` cristal | `M` metal | `-` `~` `=` plataformas finas (dá para descer com ↓+pular)
`^` `v` espinhos | `P` início | `G` chegada | `r` recurso. Salve e rode (F5/F6): não precisa pintar nada no editor.
`PROPS` lista os objetos soltos `[nome, x, y, z]` (x/y em tiles; nomes = PNGs de `assets/environments/venus/props`).

## Nova fase (Vênus, Marte...)
1. Duplique a pasta `venus/` e a cena; troque `_get_layout()`/`_get_props()` e as texturas das camadas.
2. Aponte `planet_scene` do `LevelData` do planeta para a nova cena.
(`tools/art/*.py` geram o atlas, o fundo e os props em outras paletas.)

## Camadas de colisão
1 world (chão sólido) | 2 player | 6 oneway (plataformas finas) | 7 breakable (reservada para Marte). O herói usa máscara 1+32.
Tabela completa: `docs/ARCHITECTURE.md`, seção 5.

## Vênus (fase atual)
Chars extras do mapa: `E` monstro vulcânico (`entities/enemies/lava`), `V` fenda vulcânica. `WIND_ZONES` no fim do `venus_layout.gd`.
Tecla oculta no Space Invaders: **O** pula a viagem (`DEV_SKIP_KEY` em `levels/shooter/shooter_level.gd`).
Parede: segure o direcional contra ela para deslizar e aperte pular para o pulo de parede.
Herói: o mesmo `PlayerPlatformer` nos três planetas; cada fase põe o seu `PlanetPhysics` (`data/physics/`) no campo **physics**.
Vênus entrega pulo duplo e dash (`granted_upgrades` de `venus_physics.tres`).
Arte de Vênus: `tools/art/gen_venus_bg.py`, `gen_venus_tiles.py`, `gen_venus_props.py`, `slice_enemy.py`.

## Novidades (cutscenes, HUD, gancho, créditos)
- **Cutscenes** (`ui/cutscene/`, roteiro em `data/cutscenes.gd`): arte em cima, texto letra por letra com "blip" (`assets/audio/sfx/blip.wav`).
  ENTER/ESPAÇO/clique avança, ESC/TAB pula. Fluxo: Jogar -> intro (3 cenas) -> nave -> Mercúrio -> nave -> "chegando a Vênus" -> Vênus -> nave -> "chegando a Marte".
  Configurado por fase em `data/levels/*.tres` (`intro_cutscene`, `arrival_cutscene`).
- **HUD**: `ui/hud/status_bars.gd` (vida + munição com a arte nova) e `ui/hud/game_buttons.gd` (pausa, configurações, sair). Usados na nave e na plataforma.
- **Pop-ups**: `ui/credits/credits_popup.gd` (botão Créditos do menu) e `ui/settings/settings_popup.gd` (volume e tela cheia).
- **Gancho**: tecla **E** prende no bloco de ancoragem mais próximo (acima/à frente, `g` no mapa); A/D balança; pular ou E solta. Ajustes em `@export` no herói.
- **Arte do cenário**: `tools/art/gen_venus_scene.py` usa `background_venus.png` e `blocos_e_plataformas_venus.png`; tiles em `gen_venus_tiles.py`.

## Rodada 3 (gêiser novo, coração, voador, gancho, boss MAGNAR)
- **Gêiser** (`world/lava_vent/lava_vent.gd`): usa os quadros de `assets/environments/venus/geyser/`; só machuca na erupção.
- **Coração** (`world/heart_pickup/heart_pickup.gd`, `h` no mapa): cura 1 de vida; só é pego se o astronauta estiver machucado.
- **Voador** (`entities/enemies/flyer`, `F` no mapa): investida aérea e rajada de vento (empurra o herói). 3 unidades.
- **Monstros de lava**: agora 5 (`E`).
- **Gancho**: um "Abismo do gancho" sem plataformas (5 ganchos espaçados, espinhos embaixo). As outras plataformas ficaram como estavam.
- **Cenário**: `fit_props` (em `tools/art/gen_level_layout.py`) garante que todo prop apoie inteiro no chão/teto, sem passar das quinas.
- **Boss MAGNAR** (`entities/bosses/magnar`, arena em `venus/venus_boss_*.gd/.tscn`): soco sísmico, chuva de magma, erupção e fúria (com metade da vida).
  Fluxo: fase de Vênus -> arena do boss -> gema (`world/energy_gem/energy_gem.gd`) -> libera Marte. Configurado em `data/levels/level_02.tres` (`boss_scene`).

## Rodada 4 (cutscenes, boss cinemático, especiais)
- **Fluxo das cutscenes**: JOGAR -> lore (3 cenas) -> seleção. Clicar em Mercúrio (1ª vez) -> "ativistas" -> Space Invaders -> "chegada a Mercúrio".
  Cutscenes "só uma vez" ficam em `Cutscenes.ONCE` e são salvas em `user://progress.cfg`.
- **Boss**: `venus_boss_level.gd` (tremor + urro -> título -> diálogo -> luta -> última fala -> gema). Diálogo reutilizável: `ui/cinematic/cinematic_dialog.gd`.
- **Especiais do astronauta** (`entities/players/platformer/hero_specials.gd`): Q pulso eletromagnético, F escudo de plasma (parry nos primeiros 0,28 s reflete dano), C canhão de energia.
  Inimigos que podem ser atordoados entram no grupo `stunnable` e implementam `stun(segundos)`. Núcleo exposto do MAGNAR: `core_exposed`.
- **Sons gerados**: `assets/audio/sfx/` (blip, urro, pulso, escudo, parry, canhão) — troque pelos seus quando quiser.

## Rodada 5 (música, poderes por planeta, cuspe ácido, raios)
- **Trilha sonora**: autoload `Music` (`core/music/music.gd`). `bgm_space.wav` (tema principal) e `bgm_boss.wav` (luta do MAGNAR), em loop.
  Gerada por `tools/audio/gen_music.py` (síntese em Python); dá para trocar pelos seus arquivos mantendo os nomes.
- **Poderes acumulativos**: vencer o Space Invaders de cada planeta concede o poder (`reward_ability` em `data/levels/*.tres`):
  Mercúrio -> canhão (C), Vênus -> escudo (F), Marte -> pulso (Q). Salvo em `GameState.abilities`.
  Para testar tudo liberado: `GameState.DEV_ALL_ABILITIES = true`. (Tecla oculta **O** vence o Space Invaders na hora.)
- **MAGNAR**: novo ataque CUSPE ÁCIDO (`acid_glob.gd` + `acid_puddle.gd`, até 4 poças) e RAIOS aleatórios (`lightning_strike.gd`) que paralisam.
  Sprites novos em `assets/characters/bosses/magnar/boss_n_*.png` (recortados de `tools/art/` — veja o script de recorte no histórico do projeto).
- **Cutscene "só uma vez"** agora vale por sessão do jogo (não fica gravada em disco).

## Rodada 6 (músicas por nível, nave, configurações)
- **Músicas por nível** (`core/music/music.gd`, definidas em `data/levels/*.tres` -> `travel_music` / `planet_music`):
  menu/seleção = `space` | Space Invaders de Mercúrio (ativistas) = `activists` | de Vênus = `travel_venus` | de Marte = `travel_mars` |
  fase de Vênus = `venus` | MAGNAR = `boss`. Geradas por `tools/audio/gen_music.py` e `gen_music2.py`.
  A música silencia durante cutscenes e diálogos (`Music.set_silenced`) e volta ao trocar de fase.
- **Som ao coletar a Energia Matriz**: `assets/audio/sfx/gem_collect.wav` (tocado em `world/energy_gem/energy_gem.gd`).
- **Nave pousada**: `tools/art/gen_lander.py` (usa a arte enviada; cor quente, sombra de contato e poeira).
- **Configurações** (`core/settings/settings.gd` + `ui/settings/settings_popup.gd`): volumes (geral/música/efeitos) com barramentos próprios,
  tela cheia, VSync, FPS, brilho, reduzir flashes, tremor de tela, dificuldade (vida 8/5/3), velocidade do texto, dicas na tela,
  apagar progresso e **remapear teclas**. Tudo salvo em `user://settings.cfg`.
