# Arquitetura do projeto (RE:SOURCE)

Objetivo: qualquer pessoa nova no projeto acha o que procura em poucos segundos e sabe **onde colocar** algo novo sem perguntar.
Este é o projeto **unificado** dos três planetas. O padrão de pastas veio da branch de Marte; o conteúdo atual é o de Vênus
(Marte entrou na Etapa 4, Mercúrio na Etapa 3 e o herói único na Etapa 5 — ver `docs/MIGRATION.md`).

## 1. Mapa de pastas (uma linha por pasta)

| Pasta | O que mora aqui | Regra de ouro |
|---|---|---|
| `assets/` | Arte final e áudio. Sem lógica. | Organizada por **tipo e tema**: `characters/{player,player_mercury (sem uso desde o herói único),enemies/<nome>,bosses/<nome>}`, `objects/` (itens genéricos), `environments/<planeta>/`, `ui/`, `audio/{music,sfx}`, `cutscenes/`. Ver `assets/README.md`. |
| `core/` | Autoloads (serviços globais): `EventBus`, `GameState`, `Controls`, `SceneManager`, `Music`, `Settings`. | Sem cenas. Só o que precisa existir o jogo inteiro. |
| `data/` | Números e configuração do jogo. `definitions/` = o *formato* (scripts `Resource`); demais subpastas = os *valores* (`.tres`). `campaign.gd` = ordem das fases; `cutscenes.gd` = roteiro das cutscenes. | Balancear o jogo = editar `.tres`, nunca código. |
| `components/` | Blocos reutilizáveis que se **encaixam** em qualquer cena (`HealthComponent`, `Hurtbox`, `WeaponComponent`, `ShapeVisual`, `KillZone`, `MonsterSprite`, `Damage` = como um ataque acha quem recebe o dano). | Se serve a qualquer gênero, fica na raiz de `components/`. |
| `components/platformer/` | Blocos que só fazem sentido em fases de plataforma: `terrain_builder/` (mapa ASCII → tiles), `backdrop/` (parallax), `terrain_skin/`, `floor_zone/`, `safe_fall_zone/`, `screen_lock/` (câmera), `storm/`, `survival/`. | Se um dia houver outro gênero, ele não deve precisar disto. |
| `entities/` | Personagens vivos. `players/{platformer,ship}` (`platformer` = o herói único dos três planetas), `enemies/<nome>` (`triangle`, `flyer`, `lava`, `cloud`, `golem`, `mud`, `spider`, `lampesouro`, `robo_minerador`; `enemy_safety.gd` = ajuda para não cair de bordas), `bosses/<nome>` (`magnar`, `golem`, `program`), `projectiles/`. | Um jogador, inimigo ou chefe = uma pasta com cena + script (+ README). |
| `world/` | Objetos do mapa que **não são personagens**: Vênus: `energy_gem`, `grapple_anchor`, `hazard_zone`, `heart_pickup`, `lava_vent`, `level_exit`, `resource_pickup`, `wind_zone`. Marte: `breakable`, `cave_exit`, `crumble_platform`, `damage_geyser`, `geyser_platform`, `hook`, `pickup`, `spider_geyser`, `zone_trigger`. Mercúrio: `boss_door`, `boss_room`, `bounce_crystal`, `breakable_wall`, `checkpoint`, `grapple_point`, `gust_zone`, `spikes`, `tutorial_sign`, `upgrade_pickup`, `vanishing_platform`, `wind_sign`. | Reutilizáveis em qualquer fase. |
| `effects/` | Efeitos visuais (explosão, estrelas, fumaça vermelha, areia). | Só aparência; não decidem regras do jogo. |
| `levels/` | Fases. `base/` = contrato (`LevelBase`); `shooter/` e `platformer/` = gêneros; dentro de `platformer/<planeta>/` ficam as peças **exclusivas** de cada planeta (Mercúrio: `mercury.tscn`, `mercury_level`, `mercury_exit`, `boss_arena.tscn`; Vênus: `venus_level`, `venus_layout`, `venus_tileset`, `venus_weather`, arena do boss; Marte: `mars_level`, `mars_base_level`, `boss_encounter`, `backdrop/`). | Coisa usada por **uma só fase** mora com a fase. |
| `ui/` | HUD, menus, overlays, cutscenes, popups (`platformer_hud/` = HUD das fases de plataforma dos três planetas, `boss_bar/` = barra de vida + letreiro de chefe, `screen_overlays/`). | Uma pasta por tela/elemento. |
| `debug/` | Atalhos de teste (`mars_debug.gd`). Só funcionam rodando pelo editor. | Nunca dependa disto no jogo. |
| `tools/` | Scripts Python que geram arte/áudio (`tools/art`, `tools/audio`). Não fazem parte do jogo. | Já gravam nas pastas novas de `assets/`. |
| `docs/` | Documentação de arquitetura e histórico. | |

## 2. Direção das dependências (a regra que mantém tudo escalável)

```
levels  ──►  entities / world / ui / effects  ──►  components  ──►  core + data
(específico)                                                      (genérico)
```

- **Setas só apontam para a direita.** `components/` nunca importa de `entities/`, `world/` ou `levels/`.
- Algo genérico **não pode** depender de algo específico de uma fase (ex.: `world/` não deve citar `levels/platformer/venus/`).
- Comunicação entre partes distantes: **sinais** pelo `EventBus`, não referência direta. Pai chama filho; filho avisa pai (sinal).
- Dados vêm de `data/` (`.tres`); código não tem número de balanceamento.

## 3. Onde colocar algo novo

| Quero adicionar... | Coloque em... |
|---|---|
| Um inimigo comum | `entities/enemies/<nome>/` (cena + script + README); arte em `assets/characters/enemies/<nome>/` |
| Um chefe | `entities/bosses/<nome>/`; arte em `assets/characters/bosses/<nome>/` |
| Um componente reutilizável | `components/<nome>/` (ou `components/platformer/<nome>/` se for só de plataforma) |
| Uma peça usada por **uma única** fase | `levels/<gênero>/<fase>/` |
| Uma plataforma, item, armadilha | `world/<nome>/`; arte genérica em `assets/objects/<nome>/` |
| Uma fase nova de nave | `levels/shooter/level_NN/` + `data/levels/level_NN.tres` + linha em `data/campaign.gd` |
| Um planeta/ambiente novo | `assets/environments/<planeta>/` e `levels/platformer/<planeta>/` |
| Uma música / um efeito sonoro | `assets/audio/music/` (+ entrada em `TRACKS` de `core/music/music.gd`) / `assets/audio/sfx/` |
| Um novo tipo de dado configurável | script em `data/definitions/` + instâncias `.tres` em `data/<categoria>/` |

## 4. Convenções

- **Pastas** em `snake_case`; **uma pasta por módulo**, com `README.md` curto.
- **Arquivos** em `snake_case`; `class_name` em `PascalCase`. Os `class_name` são globais: mover um arquivo de pasta **não** quebra o código.
- Cena e script do mesmo módulo têm o mesmo nome base (`hud.tscn` + `hud.gd`).
- Comece pelo `README.md` da pasta; ele traz a árvore de nós e como remontar a cena.
- Caminhos fixos no código (`"res://..."`) só onde não há alternativa: `core/music/music.gd` (`TRACKS`), `data/cutscenes.gd`,
  `data/campaign.gd`, `core/scene_manager/scene_manager.gd`, `preload`/`load` de arte e som nos scripts. Ao mover arte, procure o caminho
  antigo em todo o projeto (`.gd`, `.tscn`, `.tres`).
- **Fases não criam autoloads.** Checkpoints, melhorias e coletáveis ficam no `GameState`; troca de cena no `SceneManager`;
  música no `Music`. (Mercúrio tinha `MercuryManager` e `MusicManager`; foram absorvidos na Etapa 3.)
- Camadas de colisão e teclas: ver seção 5 abaixo (fonte da verdade: `project.godot` e `core/controls/controls.gd`).

## 5. Camadas de colisão e teclas (finais do projeto unificado)

### Camadas (nomeadas em `project.godot` > `[layer_names]`)
| Camada | Nome | Valor (bit) | Quem usa |
|---|---|---|---|
| 1 | `world` | 1 | Cenário sólido (tiles, chão) |
| 2 | `player` | 2 | Corpo e hurtbox do jogador (nave e astronauta) |
| 3 | `enemy` | 4 | Corpo e hurtbox dos inimigos e chefes |
| 4 | `player_projectile` | 8 | Tiros do jogador |
| 5 | `enemy_projectile` | 16 | Tiros dos inimigos |
| 6 | `oneway` | 32 | Plataformas finas (atravessa por baixo; ↓ + pular desce) |
| 7 | `breakable` | 64 | Coisas que o golpe acerta e não são inimigos: parede trincada e estalactite (Marte), cristal de quique e bateria do chefe (Mercúrio); também a barreira invisível que só segura os inimigos de Mercúrio |
| 8–32 | — | — | Livres (nenhuma reservada por enquanto) |

Regras: tiro do jogador = layer 4, mask 3 (+1 se para no cenário). Tiro inimigo = layer 5, mask 2.
Hurtbox = layer da facção do dono, mask 0. Áreas de perigo/itens = layer 0, mask 2.
Personagens que andam no chão: mask 33 (world + oneway).

### Teclas (único mapa: `core/controls/controls.gd`)
| Ação | Tecla padrão | Nome da ação |
|---|---|---|
| andar | A/D ou ←/→ | `move_left`, `move_right` |
| pular | ESPAÇO, W ou ↑ | `jump` |
| agachar / descer plataforma | S ou ↓ | `move_down` |
| laser | J | `attack_laser` |
| golpe corpo a corpo | K | `attack_spear` |
| dash | SHIFT | `dash` |
| gancho | E | `grapple` |
| estocada (espada de Marte) | L | `attack_thrust` |
| arremessar lança / para cima | I / U | `throw_spear` / `throw_spear_up` |
| poder canhão / escudo / pulso | C / F / Q | `special_cannon` / `special_shield` / `special_pulse` |
| recarregar | R | `reload` |
| pausa | ESC | `pause` |
| nave: atirar / míssil / mover | ESPAÇO / M / A-D ou ←→ | `shoot` / `missile` |

Todas são remapeáveis em Configurações > Controles, menos `pause` (ESC também fecha menus) e as da nave
(`shoot`, `missile`), que seguem as teclas padrão.

- Código usa **sempre o nome principal** da ação. `Controls.ALIASES` está vazio desde o herói único.
- Nunca teste teclas diretas (`KEY_X`) em código de jogo; só ações. Exceções aceitas: atalhos de debug e ESC/ENTER em menus.

## 6. Pendências de arquitetura

Herói e HUD já são um só (Etapa 5). Continuam três bases de fase, porque cada planeta monta o mapa de um jeito
(Vênus: mapa em texto; Marte: pisos com ScreenLock; Mercúrio: tiles pintados no editor). HUD do traje de Marte: pendente.


Veja `docs/MIGRATION.md`, seções "Pendências" e "Conflitos previstos para as próximas etapas".
