extends Node
## Autoload "MusicManager" (Godot 4.x): toca a música do jogo e faz a troca suave
## entre faixas. Fica vivo entre trocas de cena, então a música da fase continua
## tocando quando o jogador morre e volta no checkpoint (não recomeça do zero).
##
## Uso:
##   MusicManager.set_level_music(stream)  # a fase chama no _ready
##   MusicManager.play(stream)             # troca para outra faixa (ex.: chefe)
##   MusicManager.play_level_music()       # volta para a música da fase
##   MusicManager.stop()

## Volume da música (dB). 0 = volume original do arquivo.
@export var volume_db := -6.0
## Tempo da troca suave entre faixas (segundos).
@export var crossfade_time := 1.2
## Bus de áudio. Se não existir um bus "Music", usa o Master.
@export var bus := "Music"

const SILENT_DB := -60.0

var level_music: AudioStream

var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _tweens: Array = [null, null]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # continua tocando com o jogo pausado
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = bus if AudioServer.get_bus_index(bus) != -1 else "Master"
		p.volume_db = SILENT_DB
		add_child(p)
		_players.append(p)


func set_level_music(stream: AudioStream) -> void:
	level_music = stream
	play(stream)


func play_level_music() -> void:
	play(level_music)


## Troca para "stream" com fade. Se já estiver tocando essa faixa, não recomeça.
func play(stream: AudioStream, from_start := false) -> void:
	var current := _players[_active]
	if stream == null:
		stop()
		return
	if current.stream == stream and current.playing and not from_start:
		_fade(_active, volume_db)
		return
	if "loop" in stream:
		stream.loop = true  # MP3/OGG: repete sem parar
	var next := 1 - _active
	var p := _players[next]
	p.stream = stream
	p.volume_db = SILENT_DB
	p.play()
	_fade(next, volume_db)
	_fade(_active, SILENT_DB, true)
	_active = next


func stop() -> void:
	for i in 2:
		_fade(i, SILENT_DB, true)


func _fade(index: int, to_db: float, stop_after := false) -> void:
	var p := _players[index]
	if _tweens[index] and _tweens[index].is_valid():
		_tweens[index].kill()
	if not p.playing:
		return
	var tween := create_tween()
	tween.tween_property(p, "volume_db", to_db, crossfade_time)
	if stop_after:
		tween.tween_callback(p.stop)
	_tweens[index] = tween
