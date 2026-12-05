# world/spikes
Espinhos / vãos (Area2D, mask 2): ferem o herói e o devolvem ao último chão seguro. Entram no grupo "hazard" (os inimigos evitam).

Arte (Mercúrio): o script monta uma fileira de espinhos de chão do tamanho do `CollisionShape2D` (retângulo), apoiada na base
dele — ponta esquerda + N espinhos do meio + ponta direita (`assets/objects/spikes_mercury/spikes_{left,mid,right}.png`).
- `art = AUTO` (padrão): só desenha se o nó tiver um filho `Visual` ou `Sprite2D` (o marcador antigo, que fica escondido).
  Vãos sem visual, como o `Vao_E1`, continuam invisíveis. `ON` força, `OFF` desliga.
- `art_scale` (0.4): tamanho. Para mudar a largura, mude o tamanho do retângulo de colisão.
- Peças soltas para usar como enfeite/Sprite2D: `assets/objects/spikes_mercury/pieces/espinho_01..12.png`.
(Veio da fase de Mercúrio na Etapa 3.)
