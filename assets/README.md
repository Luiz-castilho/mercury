# assets/
Arte final e áudio. Sem lógica. Organizada por **tipo e tema** (padrão do RE:SOURCE, ver `docs/ARCHITECTURE.md`):
```
assets/
├─ characters/            personagens vivos
│  ├─ player/             astronauta de Vênus (astro_*.png)
│  ├─ player_mercury/     antigo astronauta de Mercúrio (sem uso desde o herói único; guardado para uma skin futura)
│  ├─ enemies/<nome>/     flyer/ (fly_*), lava/ (lava_*), lampesouro/, robo_minerador/ (sheet + *_frames.tres)
│  ├─ bosses/<nome>/      magnar/ (boss_*, acid_*, meteor_*), program/ (Pr0gr4m-revive: boss_anim + boss_frames.tres)
│  └─ monsters/<nome>/    Marte: cloud/, mud/, spider/ (sheets + monster_meta.json) — pendência M3
├─ objects/               itens genéricos do mapa: gem/ (Energia Matriz), heart/ (cura)
├─ objects/checkpoint_mercury/  poste de checkpoint de Mercúrio (4 quadros; folha em source/)
├─ objects/spikes_mercury/  espinhos de chão de Mercúrio: spikes_left/mid/right (fileira montada pelo spikes.gd) + pieces/ (12 peças soltas)
├─ objects/gem_mercury/  cristal azul de Mercúrio (33 quadros; folha original em source/, ignorada pelo Godot)
├─ ui/boss/program/      barra de vida e letreiro do Pr0gr4m-revive (peças recortadas; originais em source/, ignorados pelo Godot)
├─ environments/<planeta>/
│  ├─ mercury/            backgrounds/ (fundo_mercurio, arena_boss), tiles/ (atlas, TileSets .tres, shader do terreno),
│  │                      props/ (porta_chefe, vanish_platform)
│  ├─ venus/              backgrounds/ (bg_scene, bg_boss), tiles/ (tileset.png),
│  │                      geyser/ (quadros do LavaVent), props/ (props soltos da fase)
│  └─ mars/               backgrounds/, layers/, platforms/ (terrain_skin), effects/
├─ ui/                    backgrounds/ (menu_bg, planetas_bg), buttons/ (btn_*, icon_*),
│                         panels/ (panel_creditos), hud/, planetas/ (tela de seleção)
├─ audio/                 music/ (bgm_*.wav; bgm_mars = provisória; Mercúrio: under_the_white_sun.mp3,
│                         mercury_overclocked.mp3) e sfx/ (efeitos)
└─ cutscenes/             imagens das cutscenes (roteiro em data/cutscenes.gd)
```
Reservadas para quando houver: `fonts/`, `themes/` (Theme único de UI).

## Ao trocar polígonos por desenhos
- Projeto está em 1920x1080 com `stretch mode = canvas_items`: desenhe pensando nessa resolução.
- Estilo desenhado (não pixel art): importe com **Filter = Linear** e mipmaps ligados se for reduzir.
- Substitua o nó `Visual` (ver `components/shape_visual/README.md`).
- Ajuste os retângulos de `CollisionShape2D` ao tamanho do novo desenho.
- Luz e clima: `CanvasModulate` + `PointLight2D` dão o ar sombrio de Hollow Knight.
- Fundo em camadas: `components/platformer/backdrop/` (parallax próprio).

## Já incluído (arte provisória vetorial)
- `characters/player/astro_*.png`: frames do astronauta recortados dos sheets (256x256, pés alinhados). Montados em `entities/players/platformer/player_frames.tres`.
- `environments/venus/`: `backgrounds/bg_scene.png` (parallax), `tiles/tileset.png` (atlas 64px), `props/*.png`.
- Tudo gerado/reproduzível por `tools/art/` (Python + Pillow): `slice_player.py`, `gen_backgrounds.py`, `gen_tiles.py`, `gen_props.py`, `gen_level_layout.py`.
  Os scripts já gravam nas pastas novas.
