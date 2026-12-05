# world/zone_trigger
`ZoneTrigger` (Area2D, só script): gatilho invisível. O herói entra > emite `triggered` (uma vez).
Ligue pelo editor: selecione o gatilho > aba **Nó > Sinais** > `triggered` > Conectar ao nó/método desejado
(ex.: `Storm1.start_storm`). Na fase de Marte as conexões já estão no `.tscn`.
