# core/controls (autoload `Controls`)
O **único** mapa de teclas do jogo (Mercúrio, Vênus e Marte). Cria as ações por código em `_ready()`.
O jogo só pergunta por ações (`Input.is_action_pressed(&"jump")`), nunca por teclas.

| Ação | Tecla padrão | Nome da ação |
|---|---|---|
| andar | A/D ou ←/→ | `move_left`, `move_right` |
| pular | ESPAÇO, W ou ↑ | `jump` |
| agachar / descer plataforma | S ou ↓ | `move_down` |
| laser | J | `attack_laser` |
| golpe corpo a corpo | K | `attack_spear` |
| dash | SHIFT | `dash` |
| gancho | E | `grapple` |
| estocada (espada de Marte) | L | `attack_thrust` |
| arremessar lança / para cima | I / U | `throw_spear` / `throw_spear_up` |
| poder canhão / escudo / pulso | C / F / Q | `special_cannon` / `special_shield` / `special_pulse` |
| recarregar | R | `reload` |
| pausa | ESC | `pause` |
| nave: atirar / míssil / mover | ESPAÇO / M / A-D ou ←→ | `shoot` / `missile` |

Todas são remapeáveis em Configurações > Controles, menos `pause` (ESC também fecha menus) e as da nave
(`shoot`, `missile`), que seguem as teclas padrão.

## Remapear
- **Jogador:** Configurações > Controles. A lista de ações remapeáveis está em `Settings.REBINDABLE`
  (`core/settings/settings.gd`); a escolha é salva em `user://settings.cfg`.
- **Teclas padrão:** edite o dicionário `BINDINGS`. "Restaurar padrão" nas configurações volta para ele.
- **Ação nova:** acrescente em `BINDINGS` e, se o jogador puder trocá-la, em `Settings.REBINDABLE`.

## Apelidos (`ALIASES`)
Vazio desde o herói único (Etapa 5): todo o código usa os nomes principais. O mecanismo ficou para uso futuro:
um apelido não tem tecla própria; `sync_aliases()` copia as teclas da ação principal ao abrir o jogo e sempre que o jogador remapeia.

Autoload: nome `Controls`, caminho `res://core/controls/controls.gd` (precisa vir antes de `Settings` na lista de autoloads).
