class_name Campaign
extends RefCounted
## A ORDEM das fases = a ORDEM dos planetas na seleção (Mercúrio, Vênus, Marte).
## Cada entrada é a fase de nave (Space Invaders) da VIAGEM até aquele planeta.
## Para adicionar uma fase: crie a cena, crie um LevelData (.tres) apontando
## para ela e acrescente o caminho aqui.

const LEVELS: Array[String] = [
	"res://data/levels/level_01.tres",   # Mercúrio
	"res://data/levels/level_02.tres",   # Vênus
	"res://data/levels/level_03.tres",   # Marte (nave: level_03 | plataforma: mars_level, chefe Golem dentro da fase)
]


static func count() -> int:
	return LEVELS.size()


static func get_level(index: int) -> LevelData:
	return load(LEVELS[index]) as LevelData
