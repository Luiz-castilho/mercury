# components/platformer/safe_fall_zone
Area2D que desliga o dano de queda do herói enquanto ele está dentro (layer 0, mask 2).
O herói conta as zonas em que está (`enter_safe_fall_zone` / `exit_safe_fall_zone`).
Em Marte: `Zones/SafeFall_Collapse` cobre a queda do chão que desaba (piso 1 -> piso 2).
Para outro trecho: duplique o nó e ajuste posição e tamanho do CollisionShape2D.
