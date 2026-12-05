# entities/enemies/mud
`MudMonster` (CharacterBody2D): monstro de lama. **ESCONDIDO** > herói a 800 px: SURGE (0,7 s) > RASTEJA > a 420 px AVISA (0,4 s, fica avermelhado) > DASH (0,5 s) > se encostar, AGARRA.
Preso: o herói perde **1 de vida por segundo**. **Escape: apertar PULAR 8 vezes em 1 segundo** (`escape_presses` / `escape_window` no herói).
Ao escapar o monstro fica atordoado 1 s. Também morre a tiros/golpes (3 de vida). `required_kill = true` => o piso 3 exige matar.
A origem do nó fica nos PÉS. Árvore: CollisionShape2D, Visual, HealthComponent (3), Hurtbox (layer 4), GrabArea (Area2D mask 2).
