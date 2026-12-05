extends Node
## Controls (autoload) - o ÚNICO mapa de teclas do jogo (RE:SOURCE: Mercúrio, Vênus e Marte).
##
## O jogo nunca pergunta "a tecla X foi apertada?", e sim "a ação Y está ativa?".
## Teclas padrão moram aqui; o jogador pode remapear em Configurações > Controles
## (core/settings/settings.gd guarda a escolha e reaplica ao abrir o jogo).
## Tabela completa: core/controls/README.md.

const BINDINGS: Dictionary = {
	# Movimento
	&"move_left": [KEY_A, KEY_LEFT],
	&"move_right": [KEY_D, KEY_RIGHT],
	&"move_up": [KEY_W, KEY_UP],
	&"move_down": [KEY_S, KEY_DOWN],           # agachar / descer de plataforma fina (↓ + pular)
	&"jump": [KEY_SPACE, KEY_W, KEY_UP],
	# Fases de nave
	&"shoot": [KEY_SPACE],
	&"missile": [KEY_M],
	&"reload": [KEY_R],                        # também recarrega o laser na plataforma
	# Fases de plataforma
	&"attack_laser": [KEY_J],
	&"attack_spear": [KEY_K],                  # golpe corpo a corpo (lança; com a espada de Marte vira o corte)
	&"dash": [KEY_SHIFT],
	&"grapple": [KEY_E],                       # gancho
	&"attack_thrust": [KEY_L],                 # estocada (só com a espada de Marte)
	&"throw_spear": [KEY_I],                   # arremessar a lança para a frente (Marte: quebra parede trincada)
	&"throw_spear_up": [KEY_U],                # arremessar a lança para cima (Marte: quebra estalactite)
	# Poderes (liberados ao vencer o Space Invaders de cada planeta)
	&"special_cannon": [KEY_C],                # Mercúrio
	&"special_shield": [KEY_F],                # Vênus
	&"special_pulse": [KEY_Q],                 # Marte
	# Geral
	&"pause": [KEY_ESCAPE],
}

## Apelidos: ação sem tecla própria que copia as teclas de outra (inclusive depois de remapear).
## Vazio desde o herói único: todo o código usa os nomes principais. Mantido para código futuro/antigo.
const ALIASES: Dictionary = {}


func _ready() -> void:
	for action in BINDINGS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for keycode in BINDINGS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode as Key
			InputMap.action_add_event(action, event)
	sync_aliases()


## Copia as teclas de cada ação principal para os seus apelidos (chamado também pelo Settings ao remapear).
func sync_aliases() -> void:
	for alias in ALIASES:
		if not InputMap.has_action(alias):
			InputMap.add_action(alias)
		InputMap.action_erase_events(alias)
		for ev in InputMap.action_get_events(ALIASES[alias]):
			InputMap.action_add_event(alias, ev.duplicate() as InputEvent)
