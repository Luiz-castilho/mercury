# components/platformer/screen_lock
`ScreenLock` (Camera2D): câmera presa ao piso + vento nos limites que NÃO têm parede.

## Como funciona (em linguagem simples)
- A câmera segue o herói livremente, mas nunca sai da região do piso (`FloorZone`).
- Nas bordas da zona marcadas com vento, um vento empurra o herói de volta; bem na borda ele não passa mais.
- Onde já existe um limite de verdade (parede, penhasco), deixe o vento DESLIGADO.
  Ex.: piso 1 = vento à esquerda da nave | piso 2 = vento à direita (onde o herói cai) e parede à esquerda.

## Montagem
```
ScreenLock (Camera2D)   screen_lock.gd | Position Smoothing ON, Speed 6 | Target = ../PlayerPlatformer
```
(Add Child Node > Camera2D > anexe o script > no Inspector, arraste o herói para `Target`.)

## Ajustes no Inspector
- `Wind Margin`: a que distância da borda o vento começa (180 px).
- `Wind Accel`: força do vento (9000). Precisa ser maior que a aceleração do herói.

## Depende de
`FloorZone` (região + quais bordas têm vento). A câmera fica no grupo `screen_lock`;
o herói recebe o vento pela variável `wind_push`.
