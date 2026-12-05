class_name CreditsPopup
extends Control
## Pop-up de créditos (painel metálico). Abra com CreditsPopup.open(qualquer_nó). Fecha no X, no ESC ou clicando fora.

const PANEL: Texture2D = preload("res://assets/ui/panels/panel_creditos.png")
const ICON_CLOSE: Texture2D = preload("res://assets/ui/buttons/icon_fechar.png")
const PANEL_WIDTH := 1020.0

var _layer: CanvasLayer


static func open(host: Node) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 60
	var popup := CreditsPopup.new()
	popup._layer = layer
	layer.add_child(popup)
	host.get_tree().root.add_child(layer)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.92)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)
	var view := get_viewport_rect().size
	var h := PANEL_WIDTH * PANEL.get_height() / PANEL.get_width()
	var panel := TextureRect.new()
	panel.texture = PANEL
	panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	panel.stretch_mode = TextureRect.STRETCH_SCALE
	panel.size = Vector2(PANEL_WIDTH, h)
	panel.position = (view - panel.size) * 0.5
	add_child(panel)
	var close := TextureButton.new()
	close.texture_normal = ICON_CLOSE
	close.ignore_texture_size = true
	close.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	close.size = Vector2(72, 72)
	close.position = panel.position + Vector2(PANEL_WIDTH - 110.0, 6.0)
	close.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close.pressed.connect(_close)
	add_child(close)


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_close()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.is_echo() \
			and (event.physical_keycode == KEY_ESCAPE or event.physical_keycode == KEY_ENTER):
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	_layer.queue_free()
