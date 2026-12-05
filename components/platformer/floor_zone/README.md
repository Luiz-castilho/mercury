# components/platformer/floor_zone
`FloorZone` (Area2D): a região de UM piso. A câmera fica presa dentro dela.

## Montagem
```
Floor1_Zone (Area2D)     floor_zone.gd | Floor Index 1 | Wind Left ON | Wind Right ON
└─ CollisionShape2D      retângulo que cobre o piso INTEIRO (largura x altura do piso)
```
`Wind Left` / `Wind Right` ligam o vento na borda ESQUERDA / DIREITA da zona.
**Regra:** vento só onde NÃO há parede de verdade.

| Piso | Vento esquerda | Vento direita | Observação |
|---|---|---|---|
| 1 | ON (atrás da nave) | ON (borda do abismo) | |
| 2 | OFF | ON (onde o herói cai) | esquerda = parede de escalada |
| 3 | a definir | a definir | quando o mapa estiver pronto |

Zonas de pisos diferentes não devem se sobrepor (só encostar).
