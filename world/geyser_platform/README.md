# world/geyser_platform
`GeyserPlatform` (AnimatableBody2D): plataforma sustentada por um jato de gêiser (o jato é desenhado ATRÁS dela).
Ciclo: SOBE (5 s firme) > AVISA (1,5 s tremendo e o jato pisca) > CAI (no buraco) > SOME (3 s) > VOLTA.
Quem estiver em cima quando cai, cai no buraco e morre (KillZone).

```
GeyserPlatform (AnimatableBody2D)  geyser_platform.gd | layer 1
├─ CollisionShape2D   320x40
├─ Visual (ShapeVisual)           a plataforma
└─ Jet (ShapeVisual, z -3)        o jato no fundo
```
Ajustes: `up_time`, `warn_time`, `gone_time`, `phase` (use um valor diferente em cada plataforma!), `fall_depth`.
A origem do nó fica no CENTRO da plataforma.
