# world/checkpoint
Bandeira de checkpoint (`index` 0, 1, 2…; `level_id` = chave no `GameState`). Ao tocar, salva o índice; o "tentar de novo" faz o herói nascer aqui.

Visual (feito por código, nó `Flag`): poste vazio até ser pego; ao tocar, a bandeira azul aparece (4 quadros em
`assets/objects/checkpoint_mercury/`, 490x780, centro do poste em x=150) e fica hasteada. A base é apoiada no chão
abaixo do checkpoint (`snap_to_floor`). Tamanho: `flag_scale` (0.26 ≈ 2x a altura do herói). Outro planeta: troque `frame_pattern`.
(Veio da fase de Mercúrio na Etapa 3.)
