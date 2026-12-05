# components/platformer/terrain_skin
`TerrainSkin` (Node2D, @tool): pele cartunesca dos blocos de `Terrain`. Nó chamado **Visual** (como o antigo ShapeVisual). NÃO mexe na colisão: lê o `CollisionShape2D` irmão.
Desenha: miolo de rocha + contorno + franja inferior (opcional) + crosta de areia no topo (opcional).
Exports: `cap_top`, `fringe_bottom` (a "barriga" que desce além do bloco: é o que mostra o piso de cima visto de lado no piso de baixo), `fringe_fade`, `tint` (escurece pisos fundos), `outline_*`, 3 texturas.
Usar num bloco novo: StaticBody2D com CollisionShape2D (retângulo) + filho Node2D "Visual" com este script.
Texturas: pasta do `@export skin_dir` (padrão `assets/environments/mars/platforms/`: rock_body, sand_cap, rock_fringe). Outro planeta: aponte para outra pasta com os mesmos nomes.
