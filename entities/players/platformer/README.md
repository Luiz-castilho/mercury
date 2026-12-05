# entities/players/platformer
O astronauta de **todas** as fases de plataforma (Mercúrio, Vênus e Marte): `PlayerPlatformer`.
Desde a Etapa 5 é o único herói: substituiu o `PlayerMars` e o `PlayerMercury`.

## O que é igual em todo planeta e o que muda
- **Igual (o "jeito"):** controles, aceleração, coyote time, buffer de pulo, pulo variável (solte o botão = pulo baixo),
  deslizar e pular na parede, dash, gancho com balanço, golpes, laser com munição, poderes Q/F/C, dano e invulnerabilidade.
- **Muda (os números):** gravidade, altura do pulo, velocidade, dano de queda e sobrevivência vêm do `PlanetPhysics`
  do planeta (campo **physics** no Inspector; arquivos em `data/physics/`). Mercúrio e Marte flutuam; Vênus é pesado.

| Planeta | Gravidade | Pulo | Corrida | Extras |
|---|---|---|---|---|
| Mercúrio (`mercury_physics.tres`) | 420 | 230 px | 450 px/s | — |
| Vênus (`venus_physics.tres`) | 2600 (×1,5 na queda) | 196 px | 540 px/s | entrega pulo duplo e dash |
| Marte (`mars_physics.tres`) | 185 | 238 px | 320 px/s | dano de queda, sobrevivência (traje/frio/agachar/sufocar) |

## Controles
A/D andar · ESPAÇO/W/↑ pular · S/↓ agachar (↓ + pular desce de plataforma fina) · SHIFT dash* · J laser (R recarrega)
· K golpe (↓ + K no ar = golpe para baixo que quica) · L estocada* · I/U lança arremessada (frente/cima) · E gancho · Q/F/C poderes.

\* Melhorias no `GameState` (valem para o resto do jogo): `double_jump`, `dash`, `sword`. Vêm de `UpgradePickup`/`Pickup` no mapa
ou da lista `granted_upgrades` do planeta. Para testar sem pegar: marque **always_all_upgrades** no herói.

## Árvore de nós
```
PlayerPlatformer (CharacterBody2D)  player_platformer.gd | layer 2 | mask 33 (world + oneway)
├─ CollisionShape2D          retângulo 50x100 (encolhe ao agachar)
├─ Visual (Node2D)           pos (0,50) = pés | └─ Sprite (AnimatedSprite2D) player_frames.tres
├─ Muzzle (Marker2D)         pos (60, -5)
├─ HealthComponent (Node)    vida = dificuldade (Settings.hero_max_health)
├─ Hurtbox (Area2D)          layer 2 | mask 0 | Health = ../HealthComponent
├─ LaserGun (Node)           weapon_component.gd | data/weapons/laser_gun.tres (10 tiros, R recarrega)
├─ SpearHitbox (Area2D)      layer 0 | mask 68 (enemy + breakable) | ligado só durante o golpe
├─ Camera2D                  platformer_camera.gd (em Marte fica desligada: quem filma é a ScreenLock)
└─ criados por código: HeroSpecials (Q/F/C), corda do gancho, SurvivalManager (só se o planeta tiver regras)
```

## API (quem fala com o herói)
- Dano: `take_hit(dano, x_origem, voltar_ao_seguro)` (Vênus), `take_damage(dano, bypass)` (Marte), `take_damage(dano, posição)` (Mercúrio).
  Ataques do herói acham o alvo por `components/damage/damage.gd` (Hurtbox ou `take_damage`).
- Estado: `is_alive()`, `is_anchored()` (no gancho), `is_standing_still()`, `is_stunned()`, `crouching`, `death_reason`.
- Efeitos: `paralyze(s)`, `launch(vy)`, `apply_push(vx)`, `grab(monstro)`/`release_grab()`, `kill()`, `die_from(motivo)`.
- Vento: `wind_x` (Vênus), `set_wind(fonte, força)` (Mercúrio), `wind_push` (bordas de Marte), `push_x` (rajadas).
- Fase: `set_checkpoint(pos)`, `return_to_safe_position()`, `fall_death_y`, `safe_spot_validator`, `refresh_upgrades()`, `shake()`.

## Gancho
Mira o ponto mais próximo **acima** do herói (até 900 px, sem parede no meio) nos grupos `grapple_anchor` (Vênus),
`grapple_point` (Mercúrio) e `hook_anchors` (Marte). Balance com A/D; pular solta com impulso; E ou SHIFT soltam.

## Testar
Abra a fase de qualquer planeta (ver `levels/platformer/README.md`) e aperte F6.
