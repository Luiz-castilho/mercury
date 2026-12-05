# world/pickup
`Pickup` (Area2D): item que o herói pega encostando. `kind = "sword"` libera a melhoria `sword` no `GameState` (vale para o resto do jogo);
`kind = "hook"` só mostra o aviso (desde o herói único o gancho é básico). `message` aparece na tela.
`hook_item.tscn` (fica na caverna do buraco 1) e `sword_item.tscn` (piso 3, atrás da estalactite).
Espada: K vira CORTE (190x140, dano 3) e L é ESTOCADA longa (280x30, dano 4). Os números estão em `MELEE` no `player_platformer.gd`.
