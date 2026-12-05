# components/damage
`Damage` (estático): como os ataques do herói (golpe, laser, lança arremessada, pulso, canhão) acham quem recebe o dano nos três planetas.
- `Damage.resolve(alvo, allow_blocks)`: devolve o Hurtbox (Vênus/Marte) ou o nó com `take_damage(dano, posição)` (Mercúrio), ou null.
  Com `allow_blocks = false`, ignora os blocos de Marte que só quebram com a lança arremessada (Hurtbox na camada 7).
- `Damage.deal(receptor, dano, posição)`: aplica o dano.
