# components/kill_zone
`KillZone` (Area2D): morte instantânea (buracos). Quem entrar e tiver o método `kill()` morre.

## Montagem
```
Hole1_KillZone (Area2D)  kill_zone.gd
└─ CollisionShape2D      retângulo ABAIXO do buraco, mais largo que ele
```
Colisão: Layer 0, Mask 2 (o script já configura sozinho).
Para a queda "proposital" (buraco 4, que leva ao piso 2) NÃO coloque KillZone.
