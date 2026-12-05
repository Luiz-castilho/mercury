"""Gera a trilha sonora (síntese em Python, sem samples): clima espacial / misterioso com sintetizador e um toque alienígena.
  bgm_space.wav : tema principal (calmo, brilhante e misterioso)     -> menu, seleção de planetas, naves, fases
  bgm_boss.wav  : variação mais tensa e rítmica                       -> luta contra o MAGNAR
Os dois fazem LOOP perfeito (a cauda do reverb é dobrada no início; o WAV leva a marca de loop 'smpl').
Uso: python tools/audio/gen_music.py   (precisa de numpy e scipy)"""
import os, struct
import numpy as np
from scipy.signal import fftconvolve, lfilter

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio", "music")


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def lowpass(x, cutoff):
    a = np.exp(-2 * np.pi * cutoff / SR)
    return lfilter([1 - a], [1, -a], x)


def env_adsr(n, a, d, s, r):
    e = np.ones(n) * s
    na, nd, nr = int(a * SR), int(d * SR), int(r * SR)
    nr = min(nr, n)
    na = min(na, n)
    e[:na] = np.linspace(0, 1, max(na, 1))
    e[na:na + nd] = np.linspace(1, s, max(nd, 1))[: max(0, min(nd, n - na))]
    if nr > 0:
        e[-nr:] *= np.linspace(1, 0, nr)
    return e


def pad_note(freq, dur, rng):
    n = int(dur * SR) + int(1.0 * SR)
    t = np.arange(n) / SR
    out = np.zeros((2, n))
    for ch, det in enumerate((-0.006, 0.006)):
        sig = np.zeros(n)
        for d in (-1, 0, 1):
            f = freq * (1 + det + d * 0.004)
            ph = rng.uniform(0, 6.28)
            for h in range(1, 7):
                sig += np.sin(2 * np.pi * f * h * t + ph) / (h ** 1.4)
        m = 0.5 + 0.5 * np.sin(2 * np.pi * 0.07 * t + ch)          # "respiração" do filtro: mistura de dois cortes
        out[ch] = (lowpass(sig, 700) * (1 - m) + lowpass(sig, 1900) * m) * env_adsr(n, 1.4, 0.5, 0.8, 1.0)
    return out * 0.11


def pluck(freq, dur=0.5, bright=1.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    s = np.sin(2 * np.pi * freq * t) + 0.5 * np.sin(2 * np.pi * freq * 2 * t) * np.exp(-t * 9) + 0.25 * np.sin(2 * np.pi * freq * 3 * t) * np.exp(-t * 14) * bright
    return s * np.exp(-t * 7.5) * 0.30


def bell(freq, dur=2.2):
    n = int(dur * SR)
    t = np.arange(n) / SR
    mod = np.sin(2 * np.pi * freq * 3.5 * t) * 2.2 * np.exp(-t * 2.2)
    return np.sin(2 * np.pi * freq * t + mod) * np.exp(-t * 1.9) * 0.22


def bass_note(freq, dur):
    n = int(dur * SR)
    t = np.arange(n) / SR
    s = np.sin(2 * np.pi * freq * t) + 0.35 * np.sin(2 * np.pi * freq * 2 * t)
    return s * env_adsr(n, 0.03, 0.2, 0.8, 0.25) * 0.34


def lead_glide(f0, f1, dur, rng):
    """Voz 'alienígena': seno com vibrato e glissando suave (estilo theremin)."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = np.linspace(f0, f1, n) * (1 + 0.012 * np.sin(2 * np.pi * 5.2 * t + rng.uniform(0, 6)))
    ph = 2 * np.pi * np.cumsum(f) / SR
    s = np.sin(ph) + 0.18 * np.sin(2 * ph)
    return s * env_adsr(n, 0.5, 0.3, 0.8, 0.8) * 0.16


def hat(dur=0.07, rng=None):
    n = int(dur * SR)
    nz = rng.normal(0, 1, n)
    nz = nz - lowpass(nz, 4500)
    return nz * np.exp(-np.arange(n) / SR * 60) * 0.10


def kick():
    n = int(0.28 * SR)
    t = np.arange(n) / SR
    f = 120 * np.exp(-t * 18) + 42
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 11) * 0.5


def place(buf, sig, start):
    sig = np.atleast_2d(sig)
    if sig.shape[0] == 1:
        sig = np.vstack([sig, sig])
    end = min(buf.shape[1], start + sig.shape[1])
    if start < buf.shape[1] and end > start:
        buf[:, start:end] += sig[:, : end - start]


def echo(x, delay, fb, mix, n=3):
    out = x.copy()
    d = int(delay * SR)
    for i in range(1, n + 1):
        sh = np.zeros_like(x)
        sh[:, d * i:] = x[:, : x.shape[1] - d * i] * (fb ** i)
        out += sh * mix
    return out


def reverb(x, seconds=2.2, mix=0.28, seed=1):
    rng = np.random.default_rng(seed)
    n = int(seconds * SR)
    ir = rng.normal(0, 1, (2, n)) * np.exp(-np.arange(n) / SR * 2.6)
    ir[:, :int(0.012 * SR)] = 0
    wet = np.vstack([fftconvolve(x[c], ir[c]) for c in range(2)]) * (mix / 25.0)
    return wet


def write_wav(name, stereo):
    stereo = np.clip(stereo, -1, 1)
    pcm = (stereo.T * 30000).astype("<i2").tobytes()
    frames = stereo.shape[1]
    fmt = struct.pack("<HHIIHH", 1, 2, SR, SR * 4, 4, 16)
    smpl = struct.pack("<IIIIIIIII", 0, 0, int(1e9 / SR), 60, 0, 0, 0, 1, 0) + struct.pack("<IIIIII", 0, 0, 0, frames - 1, 0, 0)
    body = b"WAVE" + b"fmt " + struct.pack("<I", len(fmt)) + fmt + b"smpl" + struct.pack("<I", len(smpl)) + smpl + b"data" + struct.pack("<I", len(pcm)) + pcm
    with open(os.path.join(OUT, name), "wb") as f:
        f.write(b"RIFF" + struct.pack("<I", len(body)) + body)


def render(name, bpm, bars, chords, arp_div, seed, boss=False):
    rng = np.random.default_rng(seed)
    beat = 60.0 / bpm
    bar = beat * 4
    L = int(bars * bar * SR)
    tail = int(3.0 * SR)
    dry = np.zeros((2, L + tail))
    wetbus = np.zeros((2, L + tail))
    scale = [2, 4, 5, 7, 9, 10, 0]                      # Ré dórico (pitch classes: D E F G A Bb C)
    for b in range(bars):
        chord = chords[b % len(chords)]
        root, tones = chord
        t0 = int(b * bar * SR)
        # pad (notas do acorde, longas)
        for i, n in enumerate(tones):
            place(wetbus, pad_note(midi(n), bar * 1.02, rng), t0)
        # baixo
        if boss:
            for k in range(8):
                place(dry, bass_note(midi(root - 12), beat * 0.45), t0 + int(k * beat * 0.5 * SR))
        else:
            place(dry, bass_note(midi(root - 12), bar * 0.95), t0)
        # arpejo
        steps = int(4 * arp_div)
        pattern = [0, 1, 2, 3, 2, 1, 2, 4] if not boss else [0, 2, 1, 3, 0, 2, 4, 3]
        arp_notes = [tones[0], tones[1], tones[2], tones[3] if len(tones) > 3 else tones[0] + 12, tones[-1] + 12]
        for s_ in range(steps):
            n = arp_notes[pattern[s_ % len(pattern)]] + 12
            amp = 0.7 + 0.3 * (s_ % 2 == 0)
            place(wetbus, pluck(midi(n), beat / arp_div * 3.0) * amp, t0 + int(s_ * beat / arp_div * SR))
        # sinos esparsos
        for k in range(4):
            if rng.random() < (0.45 if not boss else 0.3):
                note = 74 + int(rng.choice(scale)) - 2
                place(wetbus, bell(midi(note + 12 * (rng.random() < 0.3))) * rng.uniform(0.6, 1.0), t0 + int((k * beat + rng.choice([0, 0.5]) * beat) * SR))
        # percussão leve
        if boss:
            for k in range(4):
                place(dry, kick() * (1.0 if k % 2 == 0 else 0.0), t0 + int(k * beat * SR))
            for k in range(8):
                place(dry, hat(0.06, rng) * (1.3 if k % 2 else 0.7), t0 + int(k * beat * 0.5 * SR))
        else:
            for k in range(4):
                place(dry, hat(0.05, rng) * 0.6, t0 + int((k * beat + beat * 0.5) * SR))
        # voz "alienígena" a cada 4 compassos
        if b % 4 == 1:
            f0 = midi(tones[2] + 12); f1 = midi(tones[3] + 12 if len(tones) > 3 else tones[1] + 12)
            place(wetbus, lead_glide(f0, f1, bar * 1.6, rng), t0 + int(beat * SR))
    wetbus = echo(wetbus, beat * 0.75, 0.42, 0.55)
    verb = reverb(wetbus, mix=0.9 if not boss else 0.6, seed=seed)
    mix = dry * 0.9 + wetbus * 0.85
    mix = np.pad(mix, ((0, 0), (0, max(0, verb.shape[1] - mix.shape[1]))))
    mix[:, : verb.shape[1]] += verb[:, : mix.shape[1]]
    # dobra a cauda no começo => loop sem emenda
    body = mix[:, :L].copy()
    over = mix[:, L:]
    body[:, : over.shape[1]] += over[:, : L] if over.shape[1] <= L else over[:, :L]
    peak = np.max(np.abs(body))
    body = body / peak * 0.85
    write_wav(name, body)
    print(name, "%.1f s" % (L / SR))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    # acordes: (raiz, notas) em MIDI
    calm = [
        (50, [50, 57, 60, 64, 69]),     # Dm9
        (46, [46, 53, 57, 62, 64]),     # Bbmaj7#11 (cor "lídia")
        (43, [43, 50, 55, 59, 66]),     # Gmaj9
        (45, [45, 52, 57, 62, 64]),     # Asus4 (em aberto)
        (53, [53, 57, 60, 64, 69]),     # Fmaj9
        (43, [43, 50, 54, 59, 62]),     # Gmaj7
        (52, [52, 55, 59, 62, 66]),     # Em7
        (45, [45, 52, 57, 62, 64]),     # Asus4
    ]
    render("bgm_space.wav", 72, 16, calm, 2, 7)
    tense = [
        (50, [50, 57, 60, 65, 69]),     # Dm7(11)
        (46, [46, 53, 58, 62, 65]),     # Bb
        (48, [48, 55, 60, 64, 67]),     # C
        (45, [45, 52, 57, 61, 64]),     # A (dominante)
    ]
    render("bgm_boss.wav", 112, 16, tense, 4, 11, boss=True)
