extends Node
## ATALHOS DE TESTE da fase de Marte. Só funcionam rodando PELO EDITOR (OS.has_feature("editor")).
##
##  F1 início | F2 buraco 2 (plataformas) | F3 buraco 3 (gancho) | F4 chão que desaba
##  F5 piso 2 (queda) | F6 piso 2 (aranhas) | F7 piso 3 (espada) | F8 piso 3 (tempestade) | F9 saída
##  F10 ganha GANCHO + ESPADA | F11 liga/desliga INVENCÍVEL | HOME enche a vida
## Os pontos são os Marker2D filhos deste nó (nomes P_...).

const KEYS: Dictionary = {
	KEY_F1: "P_F1_Start", KEY_F2: "P_F1_Hole2", KEY_F3: "P_F1_Hole3", KEY_F4: "P_F1_Collapse",
	KEY_F5: "P_F2_Landing", KEY_F6: "P_F2_Spiders", KEY_F7: "P_F3_Start", KEY_F8: "P_F3_Storm",
	KEY_F9: "P_F3_Exit",
}


func _unhandled_input(event: InputEvent) -> void:
	if not OS.has_feature("editor"):      # só rodando pelo editor; no jogo exportado os atalhos não existem
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var hero := get_tree().get_first_node_in_group(&"hero") as PlayerPlatformer
	if hero == null:
		return
	var key := (event as InputEventKey).keycode
	if KEYS.has(key):
		var point := get_node_or_null(NodePath(KEYS[key])) as Marker2D
		if point != null:
			hero.global_position = point.global_position
			hero.velocity = Vector2.ZERO
			var lock := get_tree().get_first_node_in_group(&"screen_lock") as ScreenLock
			if lock != null:
				lock.snap_to_target()
	elif key == KEY_F10:
		hero.has_hook = true
		hero.has_sword = true
		EventBus.toast_requested.emit("DEBUG: gancho + espada")
	elif key == KEY_F11:
		hero.god_mode = not hero.god_mode
		EventBus.toast_requested.emit("DEBUG: invencível = %s" % hero.god_mode)
	elif key == KEY_HOME:
		hero.health.reset(hero.health.max_health)
