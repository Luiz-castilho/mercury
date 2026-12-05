# world/crumble_platform
`CrumblePlatform` (StaticBody2D): "desintegra ao pisar". Treme por `warn_time` e some.
- `crumble_platform.tscn` 320x40 (0,6 s). Usada no buraco 3.
- `collapse_floor.tscn` 1800x600, `fall_instead = true`, 1,8 s: o chão que DESABA no fim do piso 1 e leva o herói ao piso 2.
`respawn_time > 0` faz a plataforma voltar depois de N segundos.
O `Trigger` (Area2D, mask 2) fica logo ACIMA da superfície para detectar os pés do herói.
