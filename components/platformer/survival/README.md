# components/platformer/survival
`SurvivalManager` (Node, filho do herói): as 4 mecânicas de sobrevivência de Marte. Números em `data/physics/mars_survival.tres`.

| Mecânica | Regra padrão | HUD |
|---|---|---|
| II Traje | 15 s SEGUIDOS tocando o chão (andando, parado ou agachado) = traje rompe, fumaça vermelha, morte. Ficar no ar 0,25 s zera. | barra TRAJE (sempre) |
| I Frio | SÓ durante tempestade: 30 s parado (no chão ou PENDURADO no gancho; sem andar nem agachar) = congela. No chão o traje (15 s) rompe antes; por isso o frio é perigoso sobretudo pendurado, ao se esconder do golem. Mover-se alivia; agachar alivia mais rápido. | barra FRIO (só na tempestade) |
| III Agachar | A cada 75 s a tela AZULA. Segure S por 5 s (soma) para resolver. Sem agachar em 20 s: -1 de vida por segundo. | barra TEMPERATURA |
| IV Sufocar | Nuvem de CO2 chama `suffocate()`; 8 s acumulados = morte; recupera fora da nuvem. | barra SUFOCANDO |

Sinais para o HUD: `ground_time_changed`, `cold_changed`, `crouch_alert_changed`, `suffocation_changed`.
Montagem: Add Child Node (Node) no herói > script `survival_manager.gd` > Rules = `mars_survival.tres`, Breach Smoke = `effects/red_smoke/red_smoke.tscn`.
