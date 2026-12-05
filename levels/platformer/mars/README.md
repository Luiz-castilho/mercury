# levels/platformer/mars - Fase 3: Marte (Lotes A e B)
Cena herdada de `mars_base_level.tscn` (base própria de Marte, classe `MarsBaseLevel`; a base de Vênus é outra). Terreno em CAIXA CINZA (retângulos marrons); a artista troca depois.
1 "tela" = 1920 px. Herói = 90 px de altura. Pulo = 238 px. Entra pela campanha (Marte, depois da viagem `level_03`). Atalhos F1-F11 (`debug/`) só pelo editor.

## Mapa (coordenadas X em px)
**PISO 1 (para a direita)** | zona 0-23200 | vento à esquerda (atrás da nave) e à direita (borda)
| X | O que tem |
|---|---|
| 0-1400 | Nave e começo |
| 1400 | Paredão de 400 px: ESCALAR (chutes de parede) |
| 1400-5760 | Planalto: 3 monstros lama (x 2700, 3800, 4900). Total 3 telas até o buraco 1 |
| 5760-6560 | **Buraco 1** (800 px, dá para pular). Saliência (x 6200-6560, y 800) em frente à **parede trincada** (x 6560, y 680-800); atrás dela, o item de gancho (desde o herói único o gancho é básico: o item só mostra o aviso; ver pendência H3). Cair no fundo = morte |
| 6560-8480 | Terra firme (1 tela) |
| 8480-14240 | **Buraco 2** (3 telas): 5 plataformas de gêiser + 2 nuvens CO2 (x 10800, 12900) |
| 14240-16160 | Terra firme |
| 16160-19300 | **Buraco 3**: 2 plataformas que desintegram, vão de 1190 px que EXIGE o gancho (pedra em x 18700), 2 nuvens CO2 |
| 19300-21000 | Terra firme |
| 21000-22800 | **Buraco 4**: o chão DESABA (1,8 s depois de pisar) e leva ao piso 2 |

**PISO 2 (para a esquerda)** | chão y 1400 | tempestade 1 começa ao cair | vento só à direita; à esquerda, parede
| X | O que tem |
|---|---|
| 14240-23200 | Pouso. Golem 1 (x 19200) com 3 pedras no teto (x 19800-20950). Gêiseres de dano em x 16800 e 15200 |
| 8480-14240 | 5 plataformas de gêiser sobre o buraco (mesmas posições do piso 1) |
| 800-8480 | Gêiser de aranhas (x 6200): 3 aranhas. Golem 2 (x 2400) com 3 pedras (x 3000-4400) |
| 0-800 | **Poço de descida** até o piso 3: escorregue na parede esquerda (cai devagar). Cair livre = dano de queda |

**PISO 3 (para a direita)** | chão y 2750 | vento à direita | tempestade 1 acaba ao entrar
| X | O que tem |
|---|---|
| ~400 | Pouso |
| 1000 | **Espada no teto** atrás da **estalactite**: arremesse a lança PARA CIMA (U) debaixo dela, suba no degrau (x 1160-1360) e pule até a espada |
| 3200, 4800 | 2 monstros lama (obrigatórios) |
| 5600 | Paredão de 300 px |
| 7000 | 1 nuvem CO2 (obrigatória) |
| 7600 | Gatilho da **tempestade 2**; golens em x 9000 e 10800, pedras do teto em x 8800, 9600, 10400 |
| 12400 | **Saída da caverna**: só abre com todos os obrigatórios mortos. Tela clareia até o branco e a fase termina |

## Árvore da cena
`Sky`, `HeroStart`, `Ship`, `Terrain` (blocos), `Decor` (pilastras do piso 2), `Platforms`, `Hazards`, `Anchors`, `Monsters`, `Items`, `Zones` (FloorZones + KillZones), `Triggers` (ZoneTriggers), `Storm1`, `Storm2` (StormControllers com Marker2D dos golens), `MarsDebug`.

## PARA A ARTISTA (sem programar)
- Cada retângulo marrom em `Terrain` é terreno. Para desenhar por cima: adicione um Sprite2D dentro do bloco e apague o nó `Visual` dele. **Nunca mexa no `CollisionShape2D`**: é ele que o herói pisa.
- Paredes de escalada precisam ser RETAS (verticais). Altura do herói = 100 px (era 90 antes do herói único). Uma tela = 1920 x 1080 px.
- Céu: troque `Sky/Color` por uma imagem. Cores de clima: céu caramelo; tempestade avermelha e escurece (`ScreenOverlays`); pôr do sol azul é só arte de fundo.
- **Lembrete:** a PAREDE TRINCADA precisa de um desenho que mostre onde atirar a lança.
- Itens com `Visual` trocável: herói, monstros (lama, nuvem, aranha, golem), plataformas, gêiseres (`Jet`), pedras do gancho, itens.
- **Sons (canais preparados, sem arquivos):** o jogo emite eventos que a artista pode ligar a sons: `enemy_killed`, `player_hit`, `toast_requested`. Em Marte o som viaja devagar e os graves chegam de longe: adicione atraso pequeno e filtro passa-baixa nos efeitos distantes. A criação dos nós `AudioStreamPlayer` fica para depois.

## Arte (etapa visual 1)
Fundo contínuo por profundidade (`Backdrop` = `levels/platformer/mars/backdrop`), céu em `Sky/SkyPlate`, `HoleFX` (sombra e feixes nos buracos) e blocos do `Terrain` com `TerrainSkin` (franja inferior = piso de cima visto de lado no de baixo). Monstros com sprite (`components/monster_sprite`).

## Chefe final (Golem Vulcânico)
- `mars_level.gd` (script da raiz): sair da caverna (`Items/Exit`) dispara `BossEncounter.start()`; ao morrer o chefe, `finish_after_boss()` roda o fim de fase de sempre.
- `boss_encounter.gd` (nó `BossEncounter`): coreografia de entrada (flash, arena, zoom, fundo vira monstro, queda). **F12** (debug) pula direto para o encontro.
- `BossArena` (x local 28100): `Ground` (topo y 950, com `TerrainSkin`), `WallL/R`, `Zone` (FloorZone 4400×1500), `HeroSpawn`, `BossSpawn`.
- Detalhes, ataques e colisões: `entities/bosses/golem/README.md`.


## Base da fase (`mars_base_level.gd` + `.tscn`, classe `MarsBaseLevel`)
Herói (o `PlayerPlatformer` de todos os planetas, com `data/physics/mars_physics.tres`: gravidade de Marte, dano de queda e
sobrevivência), câmera presa ao piso (`ScreenLock`; a câmera do herói fica desligada), HUD padrão (`PlatformerHud`), `ScreenOverlays`,
pausa e o nó `Projectiles`. Os contadores de sobrevivência aparecem numa linha de texto PROVISÓRIA do HUD até o HUD do traje.
Contrato da `LevelBase`: `complete_level()` ao vencer, `fail_level()` ao perder. `MarsLevel` (`mars_level.gd`) herda dela e só acrescenta
o encerramento com o chefe (`BossEncounter`).
```
MarsBaseLevel (Node2D)       mars_base_level.gd (herda LevelBase)
├─ Projectiles (Node2D)      grupo "projectile_container"
├─ PlayerPlatformer          instância de entities/players/platformer/player_platformer.tscn | physics = mars_physics.tres
├─ ScreenLock (Camera2D)     screen_lock.gd | Target = ../PlayerPlatformer
├─ ScreenOverlays / EffectsSpawner
├─ Hud (CanvasLayer)         ui/platformer_hud/platformer_hud.gd
└─ PauseMenu
```
