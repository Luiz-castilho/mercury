# levels/platformer/mars/backdrop
`MarsBackdrop` (Node2D): fundo contínuo por profundidade. Lê a altura da câmera (`get_camera_2d()`), sem acoplar ao ScreenLock.
- Piso 1: céu/vulcão = `Sky/SkyPlate` (preso à tela). Ao descer ele some e entra a parede distante clara da fenda; no piso 3 escurece (`floor3_tint`).
- Camadas criadas em código: `far` (parallax x 0.2) e `mid` (x 0.45, y 0.5, âncora `mid_anchor_cam_y`).
- Ajuste fino: `surface_end_y`, `floor2_cam_y`, `floor3_cam_y` (y do centro da câmera de cada piso; ver zonas no mars_level).
- Fixos ao mundo (continuidade): franjas dos blocos (TerrainSkin) e `HoleFX` (sombra `Shade_H*` e feixes `Shaft_*`, aditivos) em `mars_level.tscn`.
