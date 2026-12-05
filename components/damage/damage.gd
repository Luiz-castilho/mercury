class_name Damage
extends RefCounted
## Como os ataques do HERÓI acham quem recebe o dano, nos três planetas:
##   - Vênus e Marte: inimigos têm um Hurtbox (Area2D) ligado ao HealthComponent -> receive_hit(dano)
##   - Mercúrio: inimigos, chefe, baterias e paredes têm take_damage(dano, posição) no próprio nó
## Usado pelos golpes, pelo laser, pela lança arremessada, pelo pulso e pelo canhão.
##
## Blocos de Marte que só quebram com a LANÇA ARREMESSADA (Hurtbox na camada 7, breakable) são ignorados
## quando allow_blocks = false (golpes e laser).

const BREAKABLE_LAYER := 64


## Devolve quem recebe o dano (um Hurtbox ou um nó com take_damage) ou null.
static func resolve(target: Object, allow_blocks: bool = true) -> Object:
	if target == null or not is_instance_valid(target):
		return null
	if target is Hurtbox:
		var hb := target as Hurtbox
		if not allow_blocks and (hb.collision_layer & BREAKABLE_LAYER) != 0:
			return null
		return hb
	var node := target as Node
	if node == null or node.is_in_group(&"player"):
		return null
	var hb2 = node.get(&"hurtbox")                 # corpo de inimigo de Vênus/Marte: usa o Hurtbox dele
	if hb2 is Hurtbox:
		return resolve(hb2, allow_blocks)
	# Mercúrio: o colisor pode ser filho de quem tem take_damage
	for i in 3:
		if node == null or (node.is_inside_tree() and node == node.get_tree().current_scene):
			break                                    # não sobe até a fase
		if node.has_method(&"take_damage") and not node.is_in_group(&"player"):
			return node
		node = node.get_parent()
	return null


## Aplica o dano. Devolve true se foi aceito.
static func deal(receiver: Object, amount: int, from: Vector2) -> bool:
	if receiver == null or not is_instance_valid(receiver):
		return false
	if receiver is Hurtbox:
		return (receiver as Hurtbox).receive_hit(amount)
	receiver.call(&"take_damage", amount, from)
	return true
