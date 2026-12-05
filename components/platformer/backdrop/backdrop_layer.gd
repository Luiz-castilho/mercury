class_name BackdropLayer
extends Sprite2D
## Uma camada de fundo com parallax. Fica dentro de um Backdrop (CanvasLayer).
## scroll_factor: 0 = parada na tela (céu), 1 = anda junto com o mundo. Valores baixos = mais longe.
## base_y: posição vertical na tela quando a câmera está na posição MAIS BAIXA da fase.

@export var scroll_factor: Vector2 = Vector2(0.1, 0.1)
@export var base_y: float = 0.0
@export var repeat_x: bool = true


func _ready() -> void:
	centered = false
	if repeat_x and texture != null:
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		region_enabled = true
		region_rect = Rect2(0, 0, texture.get_width() * 3, texture.get_height())


func update_layer(cam_top_left: Vector2, ref_top_y: float) -> void:
	if texture == null:
		return
	var w := float(texture.get_width())
	var x := -fposmod(cam_top_left.x * scroll_factor.x, w) - (w if repeat_x else 0.0)
	position = Vector2(x, base_y - (cam_top_left.y - ref_top_y) * scroll_factor.y)
