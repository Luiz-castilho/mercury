# entities/players/mercury
Herói da fase de Mercúrio: `PlayerMercury` (era `Player` na branch `mercury`). **Provisório** até unificar os três heróis.

- `player_mercury.tscn` / `.gd`: corrida, pulo variável, wall jump "vira e pula", pulo duplo (melhoria `double_jump` do `GameState`),
  golpe (K, `attack_spear`) e golpe para baixo que quica (↓ + K no ar), laser (J, `attack_laser`), vento (`set_wind`), vida e quedas.
- `grapple.gd` (`MercuryGrapple`): gancho nos `GrapplePoint` (E, `grapple`); pular ou E solta.
- Teclas vêm do `Controls` (remapeáveis). Camadas: corpo layer 2 / mask 1; golpes mask 68 (enemy + breakable).
- Arte: `assets/characters/player_mercury/` (`player_frames.tres`). Tiro: `entities/projectiles/mercury_laser_bolt.gd`.
