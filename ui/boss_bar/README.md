# ui/boss_bar
`BossBar` (CanvasLayer): barra de vida de chefe + letreiro de apresentação. Serve para qualquer chefe com os sinais
`started`, `health_changed(atual, máximo)` e `defeated` (opcional: `phase_changed`, que pisca a barra).

- **Luta começa:** o letreiro aparece no meio da tela (cresce, fica `title_hold` s e some); a barra desce no alto da tela
  (centro, 60% do tamanho da arte: nó `Bar`, `scale`; `slide_offset` negativo = entra por cima).
- **Dano:** a vida desce da direita para a esquerda; uma faixa clara mostra por um instante quanto saiu.
- **Luzes (pips):** uma por nó do grupo `pip_group`; cada um destruído (sinal `destroyed`) apaga uma luz, da direita para a esquerda.
- **Chefe derrotado:** a barra sai por onde entrou.

| Cena | Chefe | Arte |
|---|---|---|
| `program_boss_bar.tscn` | Pr0gr4m-revive (Mercúrio); luzes = as 2 baterias (grupo `energy_core`) | `assets/ui/boss/program/` |

Usada em `levels/platformer/mercury/boss_arena.tscn` (nó `ProgramBossBar`, campo **boss** = `../BossProgram`).

**Trocar a arte:** coloque os PNGs novos (2172x724, fundo transparente) em `assets/ui/boss/program/source/` e rode
`python tools/art/slice_boss_bar.py assets/ui/boss/program/source/program_barra_vida.png assets/ui/boss/program/source/program_letreiro.png`.
Se as posições impressas mudarem, ajuste os nós de `program_boss_bar.tscn`.

**Outro chefe:** duplique a cena, troque as texturas e as posições, e ligue o campo **boss**.
