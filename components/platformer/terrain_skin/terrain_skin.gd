@tool
class_name TerrainSkin
extends Node2D
## Pele cartunesca do terreno. Substitui o ShapeVisual dos blocos de "Terrain" (o nó segue se chamando "Visual").
##
## NÃO altera a colisão: lê o retângulo do CollisionShape2D IRMÃO e só DESENHA:
##   miolo de rocha (repetido) + contorno + [franja inferior em estalactites] + [crosta de areia no topo].
## A FRANJA é a ideia central da continuidade entre pisos: ela desce ALÉM da base do bloco (visual apenas),
## então ao cair para o piso de baixo o jogador vê a "barriga" das bordas do piso de cima, com vãos nos buracos.
##
## Para a artista: troque as 3 texturas (Inspector) ou apague este nó e ponha um Sprite2D chamado "Visual".

## Pasta com rock_body.png, sand_cap.png e rock_fringe.png (padrão = Marte). Outro planeta: troque no Inspector.
@export_dir var skin_dir: String = "res://assets/environments/mars/platforms"

@export var body_texture: Texture2D
@export var cap_texture: Texture2D
@export var fringe_texture: Texture2D
@export var cap_top: bool = true:
	set(value):
		cap_top = value
		queue_redraw()
@export var fringe_bottom: bool = false:
	set(value):
		fringe_bottom = value
		queue_redraw()
@export var tint: Color = Color.WHITE:
	set(value):
		tint = value
		queue_redraw()
@export var outline_color: Color = Color(0.18, 0.08, 0.055)
@export var outline_width: float = 6.0
@export var cap_edge_y: float = 34.0     ## y da linha da crosta DENTRO do PNG sand_cap (alinha com o topo da colisão)
@export var fringe_fade: float = 90.0    ## px de esmaecimento nas pontas da franja (evita corte seco)


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if body_texture == null:
		body_texture = load(skin_dir.path_join("rock_body.png")) as Texture2D
	if cap_texture == null:
		cap_texture = load(skin_dir.path_join("sand_cap.png")) as Texture2D
	if fringe_texture == null:
		fringe_texture = load(skin_dir.path_join("rock_fringe.png")) as Texture2D
	queue_redraw()


## Retângulo da colisão irmã, no espaço local deste nó.
func _rect() -> Rect2:
	var parent := get_parent()
	if parent == null:
		return Rect2()
	var cs := parent.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs == null or not (cs.shape is RectangleShape2D):
		return Rect2()
	var size: Vector2 = (cs.shape as RectangleShape2D).size
	return Rect2(cs.position - position - size / 2.0, size)


func _draw() -> void:
	var r := _rect()
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	if body_texture != null:
		draw_texture_rect(body_texture, r, true, tint)
	var bl := Vector2(r.position.x, r.end.y)
	draw_line(r.position, bl, outline_color, outline_width)
	draw_line(Vector2(r.end.x, r.position.y), r.end, outline_color, outline_width)
	draw_line(bl, r.end, outline_color, outline_width)
	if fringe_bottom and fringe_texture != null:
		_draw_fringe(r)
	if cap_top and cap_texture != null:
		_draw_cap(r)


func _draw_cap(r: Rect2) -> void:
	var tw := float(cap_texture.get_width())
	var th := float(cap_texture.get_height())
	var x := 0.0
	while x < r.size.x:
		var w := minf(tw, r.size.x - x)
		draw_texture_rect_region(cap_texture, Rect2(r.position.x + x, r.position.y - cap_edge_y, w, th),
				Rect2(0.0, 0.0, w, th), tint)
		x += tw


func _draw_fringe(r: Rect2) -> void:
	var tw := float(fringe_texture.get_width())
	var th := float(fringe_texture.get_height())
	var y := r.end.y - 3.0                         # 3 px por baixo do bloco: esconde a emenda
	var x := 0.0
	while x < r.size.x:
		var w := minf(tw, r.size.x - x)
		var xa := r.position.x + x
		var pts := PackedVector2Array([Vector2(xa, y), Vector2(xa + w, y), Vector2(xa + w, y + th), Vector2(xa, y + th)])
		var uvs := PackedVector2Array([Vector2(0, 0), Vector2(w / tw, 0), Vector2(w / tw, 1), Vector2(0, 1)])
		var c0 := _ramp(x, r.size.x)
		var c1 := _ramp(x + w, r.size.x)
		draw_polygon(pts, PackedColorArray([c0, c1, c1, c0]), uvs, fringe_texture)
		x += tw


## Alfa 0 nas pontas do bloco, 1 no meio (a franja "nasce" suave nas bordas dos buracos).
func _ramp(x: float, total: float) -> Color:
	var a := clampf(minf(x, total - x) / maxf(fringe_fade, 1.0), 0.0, 1.0)
	return Color(tint.r, tint.g, tint.b, a)
