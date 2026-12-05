extends Node
## Trilha sonora (autoload "Music"). Uma música por situação, em loop, que continua entre as cenas.
##   Music.play_track(&"venus")   troca de música (fade curto); play_track(id, true) recomeça do início
##   Music.current_track()        id da faixa atual (&"" se nenhuma)
##   Music.set_silenced(true)     silêncio durante diálogos e cutscenes (volta com play_track / set_silenced(false))
##   Music.stop_music()           para com fade
## Os arquivos .wav vêm de tools/audio/gen_music.py e gen_music2.py (troque pelos seus mantendo os nomes).
## Aceita .wav, .mp3 e .ogg: todas tocam em loop (o loop é ligado aqui, não precisa marcar na importação).
## "gain" = ajuste de volume por faixa (dB): as de batalha são mais densas e ficam mais baixas.

const TRACKS := {
	&"space": {"path": "res://assets/audio/music/bgm_space.wav", "gain": 0.0},                # menu, seleção de planetas
	&"activists": {"path": "res://assets/audio/music/bgm_activists.wav", "gain": -5.5},       # Space Invaders de Mercúrio (ativistas)
	&"travel_venus": {"path": "res://assets/audio/music/bgm_travel_venus.wav", "gain": -5.5}, # Space Invaders de Vênus
	&"travel_mars": {"path": "res://assets/audio/music/bgm_travel_mars.wav", "gain": -5.5},   # Space Invaders de Marte
	&"venus": {"path": "res://assets/audio/music/bgm_venus.wav", "gain": -6.0},               # fase de plataforma de Vênus
	&"mars": {"path": "res://assets/audio/music/bgm_mars.wav", "gain": -6.0},                 # fase de plataforma de Marte (provisória, tools/audio/gen_music2.py)
	&"boss": {"path": "res://assets/audio/music/bgm_boss.wav", "gain": -4.5},                 # MAGNAR
	&"under_the_white_sun": {"path": "res://assets/audio/music/under_the_white_sun.mp3", "gain": 3.0},   # fase de plataforma de Mercúrio
	&"mercury_overclocked": {"path": "res://assets/audio/music/mercury_overclocked.mp3", "gain": 3.0},   # chefe de Mercúrio (Pr0gr4m-revive)
}
const BASE_DB := -9.0
const BUS := &"Music"

var _player: AudioStreamPlayer
var _current: StringName = &""
var _silenced: bool = false
var _tween: Tween
var _streams: Dictionary = {}          # faixas já carregadas (não relê o arquivo a cada troca)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS          # continua tocando com o jogo pausado
	_ensure_buses()
	_player = AudioStreamPlayer.new()
	_player.bus = BUS
	_player.volume_db = BASE_DB
	add_child(_player)
	play_track(&"space")


## Cria os barramentos "Music" e "SFX" (volumes separados nas configurações) se ainda não existirem.
func _ensure_buses() -> void:
	for bus_name in [&"Music", &"SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.get_bus_count() - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, &"Master")


func _target_db() -> float:
	if TRACKS.has(_current):
		return BASE_DB + float(TRACKS[_current]["gain"])
	return BASE_DB


## Troca de música com fade curto. Se já está tocando a mesma, só tira do silêncio
## (com restart = true, recomeça a faixa do início).
func play_track(id: StringName, restart: bool = false) -> void:
	if not TRACKS.has(id):
		return
	if id == _current and _player.playing and not restart:
		set_silenced(false)
		return
	_current = id
	_silenced = false
	var stream := _get_stream(id)
	if stream == null:
		return
	_ensure_loop(stream)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	if _player.playing and not _player.stream_paused:
		_tween.tween_property(_player, "volume_db", -40.0, 0.5)
	_tween.tween_callback(func() -> void:
		_player.stream_paused = false
		_player.stream = stream
		_player.volume_db = -40.0
		_player.play())
	_tween.tween_property(_player, "volume_db", _target_db(), 0.8)


## Carrega a faixa antes de precisar (ex.: música do chefe ao entrar na fase), para a troca não engasgar.
func preload_track(id: StringName) -> void:
	if TRACKS.has(id):
		_get_stream(id)


func _get_stream(id: StringName) -> AudioStream:
	if not _streams.has(id):
		var stream := load(TRACKS[id]["path"]) as AudioStream
		if stream == null:
			return null
		_ensure_loop(stream)
		_streams[id] = stream
	return _streams[id]


func current_track() -> StringName:
	return _current


## Garante o loop mesmo sem a marca na importação (WAV, MP3 e OGG).
func _ensure_loop(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		if wav.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = wav.data.size() / (4 if wav.stereo else 2)
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true


## Silêncio (sensação de atenção) durante diálogos e cutscenes.
func set_silenced(on: bool) -> void:
	if on == _silenced:
		return
	_silenced = on
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	if on:
		_tween.tween_property(_player, "volume_db", -60.0, 0.35)
		_tween.tween_callback(func() -> void: _player.stream_paused = true)
	else:
		_player.stream_paused = false
		_tween.tween_property(_player, "volume_db", _target_db(), 0.6)


func stop_music(fade: float = 0.6) -> void:
	_current = &""
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_player, "volume_db", -60.0, fade)
	_tween.tween_callback(_player.stop)
