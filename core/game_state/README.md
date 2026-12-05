# core/game_state (autoload `GameState`)
Guarda só o que sobrevive entre fases: pontuação total, índice da fase e **progresso (planetas liberados)**.
O progresso é salvo em `user://progress.cfg` (`ConfigFile`) e carregado ao abrir o jogo.
Munição, mísseis e vidas NÃO ficam aqui (cada fase recomeça do zero).

Também guarda (vindo do antigo `MercuryManager`, salvo no mesmo arquivo):
- **Melhorias** achadas nas fases (`has_upgrade`, `unlock_upgrade`; ex.: `"double_jump"`): valem para o resto do jogo.
- **Checkpoints** por fase (`get_checkpoint`, `set_checkpoint`, `clear_checkpoint`; chave = `level_id`, ex.: `"mercury"`).
  O "tentar de novo" mantém o checkpoint; `SceneManager.start_planet` chama `clear_checkpoints()` (nova visita começa do início).
- **Coletáveis** por fase (`collect`, `has_collected`): espaço reservado, ainda sem HUD.

**Sem cena.** Para apagar o progresso salvo: `GameState.reset_progress()` (na tela de seleção, F10 pelo editor).
Autoload: nome `GameState`, caminho `res://core/game_state/game_state.gd`.
