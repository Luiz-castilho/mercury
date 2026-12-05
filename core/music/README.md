# core/music (autoload `Music`)
Trilha sonora: uma faixa por situação, em loop, que continua entre as cenas (inclusive no "tentar de novo").

- `Music.play_track(&"venus")` troca com fade curto; se a faixa já toca, só tira do silêncio.
  `play_track(id, true)` recomeça do início (usado pela sala do chefe de Mercúrio).
- `Music.current_track()` devolve o id atual; `set_silenced(true/false)`; `stop_music()`.
- Faixas lidas uma vez ficam guardadas; `Music.preload_track(id)` lê antes de precisar (a sala do chefe de Mercúrio usa).
- Faixas em `TRACKS` (id → caminho + ajuste de volume em dB). Aceita **.wav, .mp3 e .ogg**; o loop é ligado
  por código, não precisa marcar na importação.
- Mercúrio: `under_the_white_sun` (fase) e `mercury_overclocked` (chefe), MP3 em `assets/audio/music/`.

Autoload: nome `Music`, caminho `res://core/music/music.gd`.
