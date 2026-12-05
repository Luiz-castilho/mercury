# entities/bosses/golem — Golem Vulcânico (chefe final de Marte)

Chefe funcional com **silhueta provisória**. Não é uma fase: roda dentro de `MarsLevel`, numa arena (`BossArena`) no fim do mapa,
coreografado por `levels/platformer/mars/boss_encounter.gd`. Visual e lógica são separados: trocar a arte não mexe nos ataques.

| Arquivo | Papel |
|---|---|
| `boss_golem.tscn` | Esqueleto de nós (ossos) + regiões de colisão.
| `boss_golem.gd` | Poses, ataques (corrotinas), IK do braço, vulnerabilidade, fases, morte. |
| `boss_region.gd` | Uma região de colisão (`ARMOR` / `DAMAGE` / `PARRY`). |
| `boss_sand_column.gd` | Coluna de areia do chute (130 px). |
| `boss_sand_blade.gd` | Lâmina de areia que cai na erupção. |
| `effects/sand_burst/sand_burst.gd` | Explosão de areia (partículas em código). |

---
## 1. Sistema de colisões (a parte para ESTUDAR)

### A decisão: **vários `Area2D` filhos dos ossos**
O corpo é uma hierarquia de nós: `Rig > Torso > (Head, ArmFront > Forearm > Hand, ArmBack)` e `Rig > (LegFront, LegBack)`.
Cada região (`HandDamage`, `FootWeak`, `HeadBody`...) é um `Area2D` + `CollisionShape2D` **filho do osso correspondente**.
Quando a animação gira o `ArmFront`, o `Forearm`, a `Hand` e todas as regiões dentro deles se movem junto — **não existe código de
"sincronizar hitbox"**: a árvore de transformações do Godot faz isso. A animação é por poses (dicionários em `boss_golem.gd`) ou IK, ambas só mexem nos ossos.

### Os 4 papéis das regiões
| Papel | Classe | Camada/máscara | Para quê |
|---|---|---|---|
| ARMOR | `BossRegion` kind 0 | nenhuma | Dar volume ao corpo; não machuca nem é machucada (blinda). |
| DAMAGE | `BossRegion` kind 1 | máscara 2 (herói) | Machuca o herói quando `active = true` (1 golpe por ativação). O ataque liga/desliga. |
| PARRY | `BossRegion` kind 2 | camada 4 | A **espada** do herói "enxerga"; `hero_melee_overlaps()` decide a defesa. |
| WEAK | nó **`Hurtbox`** do projeto | camada 4 | Ponto fraco: usa o HealthComponent do chefe. Só vale se `enabled` (janela de vulnerabilidade). |

Pontos fracos reaproveitam o `Hurtbox` existente de propósito: laser, lança arremessada e espada já sabem acertá-lo.
Cabeça/peito são ARMOR: o herói (90 px) não alcança 500 px de altura; só mãos e pés (ao chão) são fracos.

### Alternativas consideradas
| Opção | Vantagens | Desvantagens | Veredito |
|---|---|---|---|
| **Vários Area2D/CollisionShape2D por osso** (escolhida) | Nativo, editável no editor, acompanha animação sozinho, cada parte com papel/dano próprio, barato | Muitos nós; formas simples (retângulo/cápsula/círculo) | **Adotada** |
| Um único `CollisionPolygon2D` composto | Poucos nós | Não separa partes (não dá "só a mão machuca"); precisa recalcular pontos a cada pose | Descartada |
| *Composite collider* (vários shapes num só `CollisionObject2D`) | 1 corpo, várias formas; bom para corpo estático | Tudo tem o mesmo papel/camada; ligar/desligar uma forma exige `shape_owner`/`set_shape_disabled` | Boa para o corpo sólido; **não** para ataques |
| Máscara por **pixel** (`Image.get_pixel`) | Preciso ao desenho final | Lento em muitas consultas, não gera sinais/física, depende do sprite (não existe no provisório) | Só como complemento (exemplo abaixo) |
| Hitbox **poligonal** (`ConvexPolygonShape2D`) | Segue formas inclinadas (lâminas, cunhas) | Polígonos convexos; mais trabalhoso de editar; custo maior que retângulo | Usada na rajada do golem pequeno (`SandBeam`) |
| Hitboxes por **frame** (lista de retângulos por quadro de sprite) | Padrão de jogos 2D de luta; precisão total | Exige arte final + tabela por quadro | Caminho futuro quando houver sprites |

### Exemplos didáticos (sem impacto no jogo) — em `boss_region.gd`
- `example_point_in_polygon(world_point, polygon_local)` — testar um ponto contra um polígono sem física.
- `example_pixel_hit(world_point, image, sprite_origin)` — alfa do pixel como máscara.

### Como mexer
- **Ajustar tamanho/posição:** abra `boss_golem.tscn`, selecione o `CollisionShape2D` da região, arraste/altere `size`; a posição é a do `Area2D` (relativa ao osso).
- **Adicionar uma região:** adicione um `Area2D` filho do osso, script `boss_region.gd`, `kind`, e um `CollisionShape2D`. Para ligá-la num ataque, dê `unique_name_in_owner` e use `%Nome.active = true` (veja `_foot_damage` em `_atk_stomp`). Para ponto fraco: copie `HandWeak` e acrescente em `_weak_spots`.
- **Sincronizar com animação:** não precisa; mova o osso (`_pose`) e a região vai junto. Para janelas de dano use `active` em momentos específicos (ex.: só na descida do punho).
- **Ver as formas:** Debug > Visible Collision Shapes.
- **Trocar a silhueta:** cada osso tem um filho `Visual` (ShapeVisual). Troque por `Sprite2D` chamado `Visual` com o pivô no mesmo lugar; ossos e regiões ficam.

---
## 2. Ataques (preparação > execução > impacto > recuperação)
Todos são corrotinas `_atk_*` em `boss_golem.gd`; números nos `@export` (grupos do Inspector). Fase 2 (≥ 50 % de vida perdida) = ×1,3 de velocidade.

| # | Ataque | Preparação | Execução / impacto | Contrajogada | Recuperação (fraco) |
|---|---|---|---|---|---|
| 1 | Pisada de sumô | 1,7 s: perna sobe, **cotovelo estendido vira âncora** do gancho (`hook_anchors`) | Perna desce; tremor, rachaduras. Herói **no chão** a ≤ 720 px: engolido até a cabeça, 1 de dano, cuspido | Gancho no cotovelo (ou estar no ar) | 1,9 s, **pé** |
| 2 | Chute | 1,0 s: perna para trás, pé "acende" | 3 colunas de areia (130 px) correm para a frente; 1 de dano | Saltar antes | 1,2 s |
| 3 | Gêiser do peito | 1,3 s: tronco para trás, chefe se ergue (Rig y ×1,2) | Jato do peito varre a arena (5 s); piso atingido **escorregadio por 10 s** (`ground_accel` do herói cai para 380 enquanto estiver sobre o trecho) | Afastar e saltar | 1,6 s |
| 4 | Erupção | 1,3 s: curva-se, bico do vulcão aponta para cima | Cortina de areia desce pela tela (4,6 s); 9 lâminas caem com aviso no chão | Ler os avisos | 1,6 s |
| 5 | Socos | passo até ≤ 390 px; punho sobe; **alvo travado** | 3 golpes alternando rápido (0,4 s + 0,16 s) / lento (1,1 s + 0,5 s); IK leva a mão ao alvo | Correr para trás e saltar; **espada na mão** durante a descida = defesa (sem dano, herói é arremessado, mão atordoada) | 1,3 s, **mão** |

## 3. Entrada (BossEncounter) e câmera
Flash branco > herói na arena + câmera recua (`zoom_out` 0,55) > fundo volta ao padrão > um `BossGolem` em modo `puppet` surge sobre o vulcão do fundo, salta pelo alto da tela > o chefe real cai (1700 px) diante do herói com tremor 70. Zoom: o `ScreenLock` já usa `zoom` no cálculo da zona, então a arena (`BossArena/Zone`, 4400×1500) mantém a câmera centrada.

## 4. Decisões e pendências
- Sobrevivência (traje/frio) **pausada** durante a luta (`BossEncounter.start`). Reative em `hero.survival.set_physics_process(true)` se quiser.
- O flash usa um `ColorRect` próprio (o `ScreenOverlays` só tinha `fade_to_white`, sem "voltar").
- Vida do chefe 60 (`Health` na cena). Espada tira 3 → ~20 golpes; ajuste em `max_health` ou nos tempos de recuperação.
- Não testado no Godot (sem motor no ambiente). Itens a observar: sinais `died/damaged` do HealthComponent, propriedade `enabled` do Hurtbox, nome dos nós do herói (`SpearHitbox`).
