# world/breakable
`BreakableBlock` (StaticBody2D + Hurtbox na camada 6 "breakable" + HealthComponent 1).
Só quebra com a **LANÇA ARREMESSADA** (I = para a frente, U = para cima). Laser e golpes NÃO quebram.
- `cracked_wall.tscn` 40x120: parede trincada que esconde o gancho (buraco 1).
- `stalactite.tscn` 100x200: esconde a espada (piso 3). Cai antes de sumir.

## PARA A ARTISTA
A parede trincada precisa de um desenho que sugira onde atirar a lança (rachadura/marca). Troque o nó `Visual` por um Sprite2D; mantenha o `CollisionShape2D`.
