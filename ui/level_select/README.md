# ui/level_select
Tela de seleção de planetas (Mercúrio, Vênus, Marte). Vem depois do menu (JOGAR) e leva à fase de nave
(Space Invaders = a viagem até o planeta). Pensada para 1920x1080 (posições em pixels dessa resolução).

```
LevelSelect (Control)           Full Rect | level_select.gd
├─ Background (TextureRect)     assets/ui/backgrounds/planetas_bg.png
├─ Mercurio (PlanetButton)      planet_button.gd | filho Lock (cadeado)
├─ Venus    (PlanetButton)      idem
├─ Marte    (PlanetButton)      idem
├─ NomeMercurio / NomeVenus / NomeMarte   (TextureRect, só imagem)
├─ Moldura (TextureRect)        moldura metálica por cima dos planetas
├─ Titulo (TextureRect)         "SELECIONAR FASE"
├─ Voltar (TextureButton)       -> menu inicial
└─ Config (TextureButton)       -> TODO (tela de configurações)
```
- **A ordem dos planetas é a ordem de `data/campaign.gd`** (índice 0 = Mercúrio, 1 = Vênus, 2 = Marte).
- **Desbloqueio:** `GameState.unlocked_planets` (salvo em `user://progress.cfg`). Concluir a fase de um planeta
  libera o próximo (`SceneManager._on_level_completed`) e o cadeado some com uma animação ao voltar para esta tela.
- Planeta bloqueado: o cadeado balança ao clicar. Planeta liberado: cresce um pouco no hover; clique entra.
- `PlanetButton` só reage dentro do círculo do planeta.
- Teclado: setas escolhem, ENTER entra (sem escolha, entra no próximo destino), ESC volta.
- **Testes** (só rodando pelo editor): **F9** libera todos os planetas, **F10** volta só a Mercúrio.
- Mover/redimensionar algo: edite os `offset_*` do nó na cena.
