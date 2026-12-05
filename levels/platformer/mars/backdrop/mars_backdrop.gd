class_name MarsBackdrop
extends Node2D
## Fundo contínuo de Marte: troca o cenário POR PROFUNDIDADE (altura da câmera), sem cortes.
##   piso 1 (superfície): céu + vulcão (TextureRect no CanvasLayer "Sky", preso à tela)
##   piso 2: parede distante CLARA da fenda (+ paredes médias)   piso 3: o mesmo, mais escuro.
## As camadas de parallax são criadas aqui em código; o que NÃO muda de lugar (franjas dos blocos, feixes de luz)
## é preso ao mundo, então a descida tem continuidade espacial real.
## Parallax: 0 = preso à tela, 1 = preso ao mundo. Tudo é ajustável no Inspector.

@export var sky_plate_path: NodePath = NodePath("../Sky/SkyPlate")
@export var far_texture: Texture2D
@export var mid_texture: Texture2D
@export_group("Profundidade (y da câmera)")
@export var surface_end_y: float = 600.0     ## acima disto: superfície pura (d = 0)
@export var floor2_cam_y: float = 1728.0     ## câmera no piso 2 (d = 1)
@export var floor3_cam_y: float = 2930.0     ## câmera no piso 3 (d = 2)
@export_group("Parallax")
@export var far_parallax_x: float = 0.2
@export var mid_parallax_x: float = 0.45
@export var mid_parallax_y: float = 0.5
@export var mid_anchor_cam_y: float = 1730.0
@export_group("Clima")
@export var floor3_tint: Color = Color(0.52, 0.44, 0.42)

var _sky: CanvasItem
var _far: Sprite2D
var _mid: Sprite2D
var _far_w: float = 1920.0
var _mid_w: float = 1920.0


func _ready() -> void:
	process_priority = 100                       # depois da câmera (ScreenLock): sem tremida de 1 quadro
	_sky = get_node_or_null(sky_plate_path) as CanvasItem
	_far = _make_layer(far_texture, -1)
	_mid = _make_layer(mid_texture, 2)
	if far_texture != null:
		_far_w = float(far_texture.get_width())
	if mid_texture != null:
		_mid_w = float(mid_texture.get_width())


func _make_layer(tex: Texture2D, z: int) -> Sprite2D:
	if tex == null:
		return null
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = true
	s.region_enabled = true
	s.region_rect = Rect2(0, 0, tex.get_width() * 3.0, tex.get_height())   # 3 telas de largura, repetindo
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.z_index = z
	add_child(s)
	return s


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var c := cam.get_screen_center_position()
	var d := _depth(c.y)
	var d1 := clampf(d, 0.0, 1.0)
	var deep := clampf(d - 1.0, 0.0, 1.0)
	var tint := Color.WHITE.lerp(floor3_tint, deep)
	if _sky != null:
		_sky.modulate.a = 1.0 - smoothstep(0.1, 0.85, d1)
	if _far != null:
		_far.position = Vector2(c.x - fposmod(c.x * far_parallax_x, _far_w), c.y)
		_far.modulate = Color(tint.r, tint.g, tint.b, smoothstep(0.05, 0.7, d1))
	if _mid != null:
		_mid.position = Vector2(c.x - fposmod(c.x * mid_parallax_x, _mid_w), lerpf(c.y, mid_anchor_cam_y, mid_parallax_y))
		_mid.modulate = Color(tint.r, tint.g, tint.b, smoothstep(0.3, 1.0, d1))


## 0 = superfície, 1 = piso 2, 2 = piso 3 (contínuo entre eles: a queda faz a transição sozinha).
func _depth(cam_y: float) -> float:
	var a := clampf((cam_y - surface_end_y) / maxf(floor2_cam_y - surface_end_y, 1.0), 0.0, 1.0)
	var b := clampf((cam_y - floor2_cam_y) / maxf(floor3_cam_y - floor2_cam_y, 1.0), 0.0, 1.0)
	return a + b
