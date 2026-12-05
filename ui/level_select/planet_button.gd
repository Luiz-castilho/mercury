class_name PlanetButton
extends TextureButton
## Botão de planeta. Só reage ao mouse DENTRO do círculo do planeta
## (a imagem é quadrada, mas os cantos são transparentes).

const RADIUS_RATIO := 0.45     # raio do planeta em relação à largura da imagem


func _has_point(point: Vector2) -> bool:
	return point.distance_to(size * 0.5) <= size.x * RADIUS_RATIO
