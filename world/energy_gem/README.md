# world/energy_gem
`EnergyGem` (Area2D, feito por código): o cristal que o chefe deixa ao morrer. Animação em 5 etapas:
aparece → materializa → brilha → flutua (até o herói encostar) → some, e então emite `collected`.

| Planeta | Como criar | Arte |
|---|---|---|
| Vênus (MAGNAR) | `EnergyGem.new()` | `assets/objects/gem/` (28 quadros 150x176) — a fase termina ao coletar |
| Mercúrio (Pr0gr4m-revive) | `EnergyGem.mercury()` | `assets/objects/gem_mercury/` (33 quadros 200x230) — a sala do chefe abre as portas ao coletar |

Para outro planeta: crie uma função como `mercury()` mudando `frame_pattern`, `frame_count`, as listas de quadros de cada etapa
e `sprite_scale`.
