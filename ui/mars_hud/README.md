# ui/mars_hud (HUD da fase de Marte; o de Vênus é `ui/platformer_hud`)
`MarsHud` (CanvasLayer): VIDA (barra inteira 0-10) + contadores de sobrevivência + avisos.

```
MarsHud (CanvasLayer)  platformer_hud.gd | layer 5
└─ Root (Control, Full Rect, mouse Ignore)
   ├─ Margin (MarginContainer 40/24/40/24)
   │   └─ VBox
   │       ├─ Top: %HealthLabel + %HealthBar
   │       ├─ Survival (VBox)
   │       │   ├─ %SuitRow   [Icon ColorRect] %SuitLabel %SuitBar        (sempre)
   │       │   ├─ %ColdRow   [Icon] %ColdLabel %ColdBar                  (só na tempestade)
   │       │   ├─ %CrouchRow [Icon] %CrouchLabel %CrouchBar              (só no aviso de agachar)
   │       │   └─ %GasRow    [Icon] %GasLabel %GasBar                    (só dentro da nuvem)
   │       └─ %ToastLabel
   └─ %Banner (CenterContainer) > %BannerLabel    (motivo da morte)
```
(`%` = Unique Name: clique direito no nó > Access as Unique Name.)
**Artista:** troque os `Icon` (ColorRect) por TextureRect com os ícones de traje, frio, temperatura e gás. As barras mudam de verde para vermelho conforme enchem.
