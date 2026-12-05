# debug
`mars_debug.gd`: atalhos de teste da fase de Marte (nó `MarsDebug`). **Só funcionam rodando pelo editor** (`OS.has_feature("editor")`); no jogo exportado não fazem nada. F12 (em `boss_encounter.gd`) chama o Golem, também só pelo editor.
F1 início | F2 buraco 2 | F3 buraco 3 | F4 chão que desaba | F5 piso 2 (queda) | F6 piso 2 (aranhas) | F7 piso 3 (espada) | F8 piso 3 (tempestade) | F9 saída
F10 ganha gancho + espada | F11 invencível liga/desliga | HOME enche a vida.
Os pontos são `Marker2D` filhos de `MarsDebug` (P_...); mova-os para testar outros lugares.
