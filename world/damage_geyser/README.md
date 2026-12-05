# world/damage_geyser
`DamageGeyser` (Node2D): gêiser de dano em rachadura do chão. Ciclo de 10 s: quieto > o chão TREME 1,5 s (câmera treme, rachadura pisca) > jato de água branca por 3 s.
O jato dá **1 de dano (1/10)** e **lança o herói para cima**; o pouso depois da queda dá mais 1 (dano de queda: pouso acima de 650 px/s).
A origem do nó fica NA SUPERFÍCIE do chão. Ajustes: `period`, `phase`, `rumble_time`, `jet_time`, `damage`, `launch_speed`.
Na fase de Marte ficam no piso 2 (x 15200 e 16800), "no meio da fase".
