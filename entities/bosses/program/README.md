# entities/bosses/program
Chefe de Mercúrio **Pr0gr4m-revive** (`BossProgram`, era `Boss` na branch).
- Fase 1: lança, investida e disparo prismático (`boss_projectile.tscn`, layer 5, mask 3).
- Fase 2: escudo; o mergulho perto de uma bateria (`energy_core.tscn`, `EnergyCore`) a expõe; destruir todas as baterias vence.
- Só se move com `move_and_collide`: layer 3 (4), mask 1 (world). O dano vem das áreas (mask 2).
Barra de vida e letreiro: `ui/boss_bar/program_boss_bar.tscn` (as duas luzes azuis da barra são as baterias).
A arena (portas, gatilho, baterias) está em `levels/platformer/mercury/boss_arena.tscn`. Arte: `assets/characters/bosses/program/`.
