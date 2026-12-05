# entities/enemies/golem — Golem de areia (tempestade)

Só existe durante a tempestade (instanciado pelo `StormController` nos marcadores `Golem1/2`); **não morre**, some com `retreat()`.
A cada `punch_interval` s avisa (pisca vermelho `windup_time`) e dispara uma **rajada contínua** (`SandBeam`, estilo Kamehameha).

| Arquivo | Papel |
|---|---|
| `golem.gd/.tscn` | Comportamento + silhueta provisória (`Visual` ShapeVisual). `beam_scene` aponta para `sand_beam.tscn`. |
| `sand_beam.gd/.tscn` | A rajada: nasce na boca, cresce em comprimento (`grow_time`) e engrossa (cunha), 3 camadas de cor + grãos, borda irregular. Dano 1 + empurrão + explosão de areia no ponto de impacto (`SandBurst`). Quem está **pendurado no gancho não é atingido**. Colisão = o mesmo polígono do desenho (`ConvexPolygonShape2D`). |
| `sand_blast.gd/.tscn` | **Obsoletos** (jato antigo em faixa). Não são mais usados; podem ser apagados. |

Ajustes: `SandBeam` (`max_length`, `thickness`, `grow_time`, `hold_time`, `mouth_*`), `Golem` (`mouth_offset`, intervalos).

**Blindagem anti-sumiço:** no `_ready` o golem força `visible`, `modulate` opaco, `z_index = 5` e imprime no Output
`[Golem] nasceu em ...`. Se ele "some", esse log diz se foi **instanciado** (problema visual) ou **nunca nasceu** (problema no
`StormController`/regras: peça-o para análise).
