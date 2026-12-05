# components/platformer/storm
`StormController` (Node): UMA tempestade de areia.
- Dura `freeze_time x storm_duration_factor` = 30 x 5 = **150 s** (em `mars_survival.tres`).
- Ao começar: tela escurece/avermelha, rajadas de areia, liga o FRIO e cria um **golem** em cada `Marker2D` filho.
- Ao acabar (por tempo ou `end_storm()`): tudo volta ao normal e os golens somem.

## Montagem
```
Storm1 (Node)         storm_controller.gd | Rules = mars_survival.tres | Golem Scene = entities/enemies/golem/golem.tscn
├─ Golem1 (Marker2D)  onde o golem 1 aparece (no chão)
└─ Golem2 (Marker2D)
```
Ligue um `ZoneTrigger` ao método `start_storm()` (aba Nó > Sinais > triggered). Na fase de Marte: `Storm1` (piso 2) e `Storm2` (piso 3).
