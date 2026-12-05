class_name BossHazards
extends RefCounted
## Pequenas classes de apoio do MAGNAR ficam em arquivos separados (lava_wave.gd, magma_ball.gd, burst_fx.gd, ground_marker.gd).
## Este arquivo só guarda as constantes compartilhadas.

const GROUP := &"boss_hazard"                # tudo que machuca e deve sumir quando o boss morre
const BURST_FRAMES := "res://entities/bosses/magnar/burst_frames.tres"
