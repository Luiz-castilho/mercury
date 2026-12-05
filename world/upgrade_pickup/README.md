# world/upgrade_pickup
`UpgradePickup`: melhoria achada no mapa. Libera no `GameState` (vale para o resto do jogo, salva junto do progresso) e mostra um aviso
com a dica de teclas. `upgrade_id`: `double_jump`, `dash` ou `sword` (o `PlayerPlatformer` entende as três).

**Pôr um dash num planeta:** duplique o nó `Melhoria_PuloDuplo` de `mercury.tscn` (ou arraste o script num Area2D com
CollisionShape2D), mude `upgrade_id` para `dash`, `title` para `DASH` e `hint` para `Aperte {dash} para avançar rápido (também no ar).`
(Veio da fase de Mercúrio na Etapa 3.)
