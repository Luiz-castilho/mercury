class_name MarsLevel
extends MarsBaseLevel
## Fase de Marte. Só acrescenta ao MarsBaseLevel o ENCERRAMENTO COM CHEFE:
## sair da caverna (CaveExit) agora dispara o BossEncounter; o fim de fase de sempre (clarear até o
## branco e complete_level) roda quando o chefe é derrotado (finish_after_boss).
## Sem nó "BossEncounter" na cena, o comportamento é o antigo.

@onready var _encounter: BossEncounter = get_node_or_null(^"BossEncounter") as BossEncounter

var _boss_started: bool = false


func _on_exit_activated() -> void:
	if _encounter == null:
		super()
		return
	if _boss_started or _finished:
		return
	_boss_started = true
	_encounter.start()


## Chamado pelo BossEncounter quando o chefe morre.
func finish_after_boss() -> void:
	super._on_exit_activated()
