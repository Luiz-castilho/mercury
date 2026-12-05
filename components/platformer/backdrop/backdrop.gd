class_name Backdrop
extends CanvasLayer
## Gerencia as camadas de parallax (filhas BackdropLayer) seguindo a Camera2D atual.
## Use layer negativo para fundo (atrás de tudo) ou positivo para primeiro plano (na frente do herói).

## Posição Y do topo da câmera quando ela está no ponto mais baixo da fase (a fase preenche isso).
@export var ref_top_y: float = 0.0


func _ready() -> void:
	add_to_group(&"backdrop")


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var view := get_viewport().get_visible_rect().size
	var top_left := cam.get_screen_center_position() - view * 0.5
	for child in get_children():
		if child is BackdropLayer:
			(child as BackdropLayer).update_layer(top_left, ref_top_y)
