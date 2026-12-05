class_name VenusLevel
extends PlatformerLevel
## Fase de plataforma de Vênus. Todo o desenho do mapa e dos props está em venus_layout.gd.


func _get_layout() -> Array:
	return VenusLayout.MAP


func _get_props() -> Array:
	return VenusLayout.PROPS


## Rajadas de vento: [x0, y0, x1, y1, força]. Negativo = contra o jogador (indo para a direita).
func _get_wind_zones() -> Array:
	return VenusLayout.WIND_ZONES
