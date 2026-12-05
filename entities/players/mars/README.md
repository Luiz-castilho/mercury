# entities/players/mars (classe `PlayerMars`)
> Herói da fase de Marte, separado do herói de Vênus (`entities/players/platformer`) até a unificação (pendência M1).
O astronauta. `PlayerMars` (CharacterBody2D). 90 px de altura, 10 pontos de vida (1 ponto = 1/10).

## Controles
| Tecla | Ação |
|---|---|
| A/D ou setas | andar |
| ESPAÇO / W / ↑ | pular (e chute de parede) |
| S / ↓ | agachar (só no chão; fica parado) |
| J (R recarrega) | laser |
| K | lança (golpe curto) ou CORTE (com a espada) |
| L | estocada longa (só com a espada) |
| I / U | arremessar a lança para a frente / para cima (quebra parede trincada / estalactite) |
| Q | gancho (precisa do item) |
| P / ESC | pausa |

## Mecânicas do herói
- **Escalada:** contra a parede, pule; ainda encostado, pule de novo (chute); repita.
- **Dano de queda:** pousar a mais de 650 px/s tira 1. Deslizar na parede (140 px/s) evita.
- **Invulnerabilidade** de 0,6 s depois de um golpe (pisca).
- **Agarrão** (monstro lama): preso; 8 pulos em 1 s escapam. **Paralisia** (aranha): 1 s sem agir.
- **Gancho:** Q prende na pedra mais próxima (até 900 px); pendurado = imune ao golem; pular ou Q solta com impulso.
- **Morte:** `death_reason` (CONGELOU, TRAJE ROMPIDO, SUFOCOU, QUEDA FATAL, SEM VIDA) aparece na tela.
- Atalhos de teste: `god_mode`, `has_hook`, `has_sword` (ver `debug/`).

## Árvore de nós
```
PlayerMars (CharacterBody2D)  player_platformer.gd | layer 2 | mask 1 | Physics = mars_physics.tres | Spear Throw Scene = spear_throw.tscn
├─ CollisionShape2D          45x90 (encolhe ao agachar)
├─ Visual (ShapeVisual)      scale 0.9
├─ Muzzle (Marker2D)         de onde sai o laser
├─ HealthComponent (Node)    max_health = 10
├─ Hurtbox (Area2D)          layer 2 | mask 0 | monitoring OFF  (SEM Health: o herói trata o dano em take_damage)
│   └─ CollisionShape2D      49x94
├─ LaserGun (Node)           weapon_component.gd | laser_gun.tres
├─ SpearHitbox (Area2D)      layer 0 | mask 3 (enemy) | monitoring OFF; vira lança/corte/estocada mudando o tamanho
│   ├─ CollisionShape2D
│   └─ Visual
├─ SurvivalManager (Node)    survival_manager.gd | Rules = mars_survival.tres | Breach Smoke = red_smoke.tscn
└─ HookRope (Line2D)         corda do gancho
```
Ajustes no Inspector: grupos Movimento, Parede, Queda, Agarrão, Gancho, Outros.
**Para a artista:** troque `Visual` por AnimatedSprite2D (desenho olhando para a DIREITA; o jogo espelha sozinho).
