class_name VenusBossLevel
extends PlatformerLevel
## Arena do chefe de Vênus (MAGNAR). Jogada depois da fase de Vênus; ao pegar a Energia Matriz dropada, o planeta é concluído.
## Sequência: tremor + urro -> título -> diálogo -> luta -> última fala -> gema.

const TITLE_TEX: Texture2D = preload("res://assets/ui/hud/boss_title.png")


func _get_layout() -> Array:
	return VenusBossLayout.MAP


func _boss_intro(boss: Node2D) -> void:
	_hero.set_physics_process(false)
	boss.set("intro_hold", true)
	await get_tree().create_timer(0.8).timeout
	# 1) a tela treme e o chefe ruge
	_hero.camera.shake(16.0, 2.4)
	boss.call("roar")
	await get_tree().create_timer(1.0).timeout
	var narration := CinematicDialog.play(self, ["A criatura emitiu um urro gutural, carregado de fúria."])
	await narration.finished
	# 2) cartão com o título
	await _show_title_card()
	# 3) apresentação
	var talk := CinematicDialog.play(self, [
		"Eu sou Magnar, o guardião da força de Vênus.",
		"Nasci do fogo e da rocha deste mundo. Cada vulcão que ruge aqui é parte de mim.",
		"Vocês cruzaram o céu atrás de energia... mas essa energia é a minha vida.",
		"Não levarão nada. Queimem!",
	], "MAGNAR", 0.55)
	await talk.finished
	boss.set("intro_hold", false)
	_hero.set_physics_process(true)
	Music.play_track(&"boss")                      # a música de luta começa junto com o combate


func _boss_outro(_boss: Node2D) -> void:
	Music.stop_music(0.5)
	_hero.set_physics_process(false)
	_hero.velocity = Vector2.ZERO
	await get_tree().create_timer(0.5).timeout
	var last := CinematicDialog.play(self, [
		"Você acha mesmo que matar o meu planeta vai trazer o seu de volta à vida?",
		"Humanos... tão pequenos, mas tão... egoístas.",
	], "MAGNAR", 0.55)
	await last.finished
	_hero.set_physics_process(true)


func _show_title_card() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 45
	add_child(layer)
	var view := get_viewport().get_visible_rect().size
	var card := TextureRect.new()
	card.texture = TITLE_TEX
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.stretch_mode = TextureRect.STRETCH_SCALE
	var w := 1300.0
	var h := w * TITLE_TEX.get_height() / TITLE_TEX.get_width()
	card.size = Vector2(w, h)
	card.pivot_offset = card.size * 0.5
	card.position = Vector2((view.x - w) * 0.5, view.y * 0.5 - h * 0.5)
	card.modulate.a = 0.0
	card.scale = Vector2(1.15, 1.15)
	layer.add_child(card)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(card, "modulate:a", 1.0, 0.5)
	tween.tween_property(card, "scale", Vector2.ONE, 0.5)
	await get_tree().create_timer(2.6).timeout
	var out := create_tween()
	out.tween_property(card, "modulate:a", 0.0, 0.6)
	await out.finished
	layer.queue_free()
