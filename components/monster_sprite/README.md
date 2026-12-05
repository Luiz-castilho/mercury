# components/monster_sprite
`MonsterSprite` (AnimatedSprite2D, @tool): visual definitivo dos monstros. Substitui o `ShapeVisual`; o nó continua se chamando **Visual**.
Monta o SpriteFrames em código a partir da spritesheet (`sheet`) e do `preset` (MUD / CLOUD / SPIDER). Tabela de animações (quadros, fps, repete) está em `DEFS`, no topo do script: é o lugar de ajustar o ritmo.
- `play_anim(&"nome", speed)` toca sem reiniciar se já está tocando. `is_busy()` = animação que não repete ainda rodando.
- `MonsterSprite.spawn_death(_visual, get_parent())`: copia solta toca "death" e some (chame antes do `queue_free()`).
- Os PNGs já têm o tamanho de jogo: mantenha **scale = 1** (os monstros reescrevem scale.x/scale.y).
- Sem ele os scripts continuam funcionando (usam `has_method("play_anim")`).
Regerar sheets: `tools/build_assets.py`.
