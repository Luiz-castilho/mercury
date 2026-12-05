extends Area2D
## Espinhos de rocha (Mercúrio). Area2D com CollisionShape2D (retângulo) cobrindo os espinhos.
## Máscara na camada do herói (2). Fere e devolve o herói ao último chão seguro.
##
## Arte: monta sozinho uma fileira de espinhos de chão (ponta esquerda + N espinhos do meio + ponta direita,
## em assets/objects/spikes_mercury/) com a largura do retângulo de colisão, apoiada na base dele.
## Em "auto", a arte só aparece se o nó tiver um filho "Visual" ou "Sprite2D" (o marcador antigo, que é
## escondido). Vãos sem visual (ex.: Vao_E1) continuam invisíveis.

enum Art { AUTO, ON, OFF }

@export var damage := 1
## Depois de ferir, devolve o herói ao último chão seguro (evita dano repetido).
@export var return_to_safe := true
@export var art: Art = Art.AUTO
## Tamanho da arte (1.0 = 136 px de altura; 0.4 ≈ meio herói).
@export var art_scale := 0.4

const ART_DIR := "res://assets/objects/spikes_mercury/"


func _ready() -> void:
	add_to_group("hazard")  # os inimigos evitam andar para cá (enemy_safety.gd)
	body_entered.connect(_on_body_entered)
	_build_art()


func _on_body_entered(body: Node2D) -> void:
	var hero := body as PlayerPlatformer
	if hero == null:
		return
	# com dano: o herói volta ao chão seguro depois do atordoamento (como os espinhos de Vênus)
	if not hero.take_hit(damage, global_position.x, return_to_safe) and return_to_safe and hero.is_alive():
		hero.return_to_safe_position()      # invulnerável ou escudo: sem dano, mas sai dos espinhos


# --- Arte ----------------------------------------------------------------------

func _build_art() -> void:
	var placeholder: CanvasItem = null
	for child in get_children():
		if child is CanvasItem and (child.name == "Visual" or child.name == "Sprite2D"):
			placeholder = child
	if art == Art.OFF or (art == Art.AUTO and placeholder == null):
		return
	var shape_node: CollisionShape2D = null
	for child in get_children():
		if child is CollisionShape2D and (child as CollisionShape2D).shape is RectangleShape2D:
			shape_node = child
			break
	if shape_node == null:
		return
	var left := load(ART_DIR + "spikes_left.png") as Texture2D
	var mid := load(ART_DIR + "spikes_mid.png") as Texture2D
	var right := load(ART_DIR + "spikes_right.png") as Texture2D
	if left == null or mid == null or right == null:
		push_error("Espinhos: arte não encontrada em %s (abra o projeto no editor para importar)." % ART_DIR)
		return
	if placeholder != null:
		placeholder.visible = false

	var size := (shape_node.shape as RectangleShape2D).size * shape_node.scale.abs()
	var base := shape_node.position + Vector2(-size.x / 2.0, size.y / 2.0)   # canto inferior esquerdo
	var caps := left.get_width() + right.get_width()
	var unit := mid.get_width()
	var n := maxi(0, roundi((size.x / art_scale - caps) / float(unit)))
	var total := float(caps + n * unit - (n + 1))   # descontando as sobreposições de 1 px
	var stretch := size.x / (total * art_scale)       # ajuste fino para casar com a largura exata

	var holder := Node2D.new()
	holder.name = "Art"
	holder.position = base
	holder.scale = Vector2(art_scale * stretch, art_scale)
	add_child(holder)
	var x := 0.0
	for tex in [left] + _repeat(mid, n) + [right]:
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		s.position = Vector2(x, -tex.get_height())
		holder.add_child(s)
		x += tex.get_width() - 1     # 1 px de sobreposição: sem frestas entre as peças


func _repeat(tex: Texture2D, n: int) -> Array:
	var out := []
	for i in n:
		out.append(tex)
	return out
