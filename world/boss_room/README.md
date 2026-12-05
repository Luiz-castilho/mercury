# world/boss_room
`BossRoom`: sala de chefe estilo Mega Man. Ao entrar (mask 2), fecha as portas, trava a câmera na arena, troca a música
(`boss_music`, id do `Music`, recomeça do início) e começa a luta.

Quando o chefe cai, aparece o **cristal de Mercúrio** (`EnergyGem.mercury()`, mesmo comportamento da Energia Matriz de Vênus)
na coluna onde o chefe caiu, `crystal_height` px acima do chão da arena. **Só depois que o jogador coleta o cristal** as portas
abrem, a câmera destrava e volta a música anterior. Desligue `drop_crystal` para abrir as portas direto.
(Veio da fase de Mercúrio na Etapa 3.)
