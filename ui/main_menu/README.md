# ui/main_menu
Menu inicial do RE:SOURCE. Cena principal do projeto (Project Settings > Application > Run > Main Scene).
Pensado para 1920x1080 (as posições dos botões são em pixels dessa resolução).

```
MainMenu (Control)            Full Rect | main_menu.gd
├─ Background (TextureRect)   Full Rect | assets/ui/backgrounds/menu_bg.png (logo + planeta + nave; sem botões)
├─ Jogar (TextureButton)      assets/ui/buttons/btn_jogar.png     -> SceneManager.go_to_level_select()
├─ Creditos (TextureButton)   assets/ui/buttons/btn_creditos.png  -> TODO (tela de créditos)
├─ Sair (TextureButton)       assets/ui/buttons/btn_sair.png      -> fecha o jogo
└─ Config (TextureButton)     assets/ui/buttons/btn_config.png    -> TODO (tela de configurações)
```
- Hover clareia o botão; apertar escurece (feito por código, `modulate`).
- Atalhos: ENTER/ESPAÇO joga, ESC sai.
- Para mover/redimensionar um botão, edite `offset_*` dele na cena.
- Para ligar Créditos/Config a uma nova tela, preencha `_on_credits_pressed` / `_on_config_pressed`.
