@tool
class_name MonsterSprite
extends AnimatedSprite2D
## Visual DEFINITIVO dos monstros de Marte (substitui o ShapeVisual; o nó continua se chamando "Visual").
##
## Monta o SpriteFrames EM CÓDIGO a partir da spritesheet (grade uniforme), então não há .tres para quebrar.
## Os scripts dos monstros continuam mexendo em scale.x (lado), scale.y, modulate e visible como antes.
## Para tocar uma animação: play_anim(&"nome").  Os números abaixo (fps, quadros) são o lugar de ajustar o ritmo.
## IMPORTANTE: os PNGs já estão no tamanho do jogo; mantenha scale = 1 (os scripts reescrevem scale).

enum Preset { MUD, CLOUD, SPIDER }

@export var sheet: Texture2D:
	set(value):
		sheet = value
		if is_inside_tree():
			_build()
@export var preset: Preset = Preset.MUD:
	set(value):
		preset = value
		if is_inside_tree():
			_build()

# cell = tamanho de cada quadro no PNG | feet = linha (y) dos pés dentro do quadro (-1 = centro)
# anims: nome -> [lista de quadros (índice = linha * cols + coluna), fps, repete?]
const DEFS := {
	0: {  # MUD (monstro de lama / poeira) - 6 colunas x 5 linhas
		"cell": Vector2i(150, 120), "cols": 6, "feet": 112,
		"anims": {
			&"crawl":   [[0, 1, 2, 3, 4, 5], 9.0, true],
			&"windup":  [[6, 7, 8, 9, 10, 11], 14.0, true],
			&"dash":    [[12, 13, 14, 15, 16, 17], 16.0, true],
			&"hold":    [[18, 19, 20], 8.0, true],
			&"emerge":  [[23, 22, 21, 20, 19, 18], 8.5, false],
			&"stunned": [[0, 1], 3.0, true],
			&"death":   [[21, 22, 23, 24, 25, 26, 27, 28, 29], 12.0, false],
		},
	},
	1: {  # CLOUD (nuvem de CO2) - 6 colunas x 4 linhas (linhas 2 e 3 só têm 5 quadros)
		"cell": Vector2i(234, 176), "cols": 6, "feet": -1,
		"anims": {
			&"float":  [[0, 1, 2, 3, 4, 5], 8.0, true],
			&"fly":    [[6, 7, 8, 9, 10], 10.0, true],
			&"engulf": [[12, 13, 14, 15, 16], 9.0, false],
			&"death":  [[18, 19, 20, 21, 22, 23], 12.0, false],
		},
	},
	2: {  # SPIDER (aranha de gelo) - 6 colunas x 4 linhas
		"cell": Vector2i(120, 100), "cols": 6, "feet": 99,
		"anims": {
			&"idle":   [[6, 7, 8, 9, 10, 11], 6.0, true],
			&"walk":   [[6, 7, 8, 9, 10, 11], 13.0, true],
			&"attack": [[12, 13, 14, 15], 14.0, false],
			&"death":  [[18, 19, 20, 21, 22, 23], 10.0, false],
			&"spawn":  [[2, 3, 4, 5], 10.0, false],
		},
	},
}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_build()


func _build() -> void:
	if sheet == null:
		return
	var def: Dictionary = DEFS[int(preset)]
	var cell: Vector2i = def["cell"]
	var cols: int = def["cols"]
	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	var anims: Dictionary = def["anims"]
	for anim_name: StringName in anims:
		var info: Array = anims[anim_name]
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, info[1])
		frames.set_animation_loop(anim_name, info[2])
		for idx: int in info[0]:
			var tex := AtlasTexture.new()
			tex.atlas = sheet
			tex.region = Rect2((idx % cols) * cell.x, (idx / cols) * cell.y, cell.x, cell.y)
			tex.filter_clip = true
			frames.add_frame(anim_name, tex)
	sprite_frames = frames
	centered = true
	var feet: int = def["feet"]
	offset = Vector2(0.0, cell.y / 2.0 - feet) if feet >= 0 else Vector2.ZERO
	if not Engine.is_editor_hint():
		var first: StringName = anims.keys()[0]
		play(first)
	else:
		animation = anims.keys()[0]
		frame = 0


## Toca uma animação (não reinicia se já está tocando a mesma). speed = multiplicador do fps.
func play_anim(anim: StringName, speed: float = 1.0) -> void:
	if sprite_frames == null or not sprite_frames.has_animation(anim):
		return
	speed_scale = speed
	if animation == anim and is_playing():
		return
	play(anim)


## true enquanto uma animação que NÃO repete (ataque, emergir) ainda está rodando.
func is_busy() -> bool:
	return sprite_frames != null and is_playing() and not sprite_frames.get_animation_loop(animation)


## Cria uma CÓPIA solta deste visual, toca "death" e some. Chame ANTES do queue_free() do monstro:
##   MonsterSprite.spawn_death(_visual, get_parent())
static func spawn_death(src: Node, host: Node) -> void:
	if src == null or host == null or not (src is MonsterSprite):
		return
	var original := src as MonsterSprite
	var fx := original.duplicate() as MonsterSprite
	fx.top_level = true
	host.add_child(fx)
	fx.global_transform = original.global_transform
	fx.modulate = Color.WHITE
	fx.visible = true
	fx.z_index = original.z_index
	fx.play_anim(&"death")
	fx.animation_finished.connect(fx._fade_and_free)


func _fade_and_free() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.35)
	tween.tween_callback(queue_free)
