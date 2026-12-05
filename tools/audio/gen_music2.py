"""Trilhas por nível (síntese em Python). Reaproveita os instrumentos de gen_music.py e adiciona bateria, baixo serrilhado,
stabs, lead e risers para as faixas de BATALHA.
  bgm_activists.wav : Space Invaders de Mercúrio (ativistas)   - urgente e determinado
  bgm_travel_venus.wav : Space Invaders de Vênus                - sombrio/agressivo (frígio)
  bgm_travel_mars.wav : Space Invaders de Marte                 - heroico/ameaçador
  bgm_venus.wav : fase de plataforma de Vênus                   - exótico, quente, tensão moderada
  bgm_boss.wav : MAGNAR (substitui a versão antiga)             - pesada, com impacto
  bgm_mars.wav : fase de plataforma de Marte (PROVISÓRIA)       - árida, tensa, agitada (mundo 3: agitação/raiva)
Todas em loop perfeito. Uso: python tools/audio/gen_music2.py            (gera todas)
                             python tools/audio/gen_music2.py bgm_mars.wav (gera só as listadas)"""
import numpy as np
from gen_music import (SR, OUT, midi, lowpass, env_adsr, pad_note, pluck, bell, bass_note, lead_glide, hat, kick,
                       place, echo, reverb, write_wav)
import os

HIGH = lambda x, c: x - lowpass(x, c)


def snare(rng):
    n = int(0.26 * SR); t = np.arange(n) / SR
    nz = HIGH(rng.normal(0, 1, n), 1500) * np.exp(-t * 20)
    tone = np.sin(2 * np.pi * 190 * t) * np.exp(-t * 28)
    return (nz * 0.55 + tone * 0.5) * 0.7


def tom(freq=95):
    n = int(0.3 * SR); t = np.arange(n) / SR
    f = freq * np.exp(-t * 8) + 40
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9) * 0.6


def crash(rng):
    n = int(1.6 * SR); t = np.arange(n) / SR
    return HIGH(rng.normal(0, 1, n), 4000) * np.exp(-t * 3.2) * 0.28


def riser(dur, rng):
    n = int(dur * SR); t = np.arange(n) / SR
    nz = rng.normal(0, 1, n)
    sw = lowpass(nz, 600) * (1 - t / dur) + HIGH(nz, 2500) * (t / dur)
    return sw * (t / dur) ** 2 * 0.35


def saw_bass(freq, dur, drive=2.0):
    n = int(dur * SR); t = np.arange(n) / SR
    s = sum(np.sin(2 * np.pi * freq * h * t) / h for h in range(1, 9))
    s = lowpass(s, 700)
    return np.tanh(drive * s) * env_adsr(n, 0.01, 0.1, 0.8, 0.08) * 0.36


def stab(notes, dur=0.2):
    n = int(dur * SR); t = np.arange(n) / SR
    out = np.zeros(n)
    for m in notes:
        f = midi(m)
        for d in (-0.005, 0.005):
            out += sum(np.sin(2 * np.pi * f * (1 + d) * h * t) / h for h in range(1, 7))
    out = lowpass(out, 2600) * np.exp(-t * 11)
    return out * 0.06


def saw_lead(freq, dur):
    n = int(dur * SR); t = np.arange(n) / SR
    out = np.zeros(n)
    for d in (-0.004, 0.004):
        out += sum(np.sin(2 * np.pi * freq * (1 + d) * h * t + 0.3 * h) / h for h in range(1, 8))
    return lowpass(out, 3200) * env_adsr(n, 0.01, 0.08, 0.7, 0.06) * 0.12


DRUMS = {
    "battle": dict(kick=[0, 4, 8, 12, 14], snare=[4, 12], hat=list(range(0, 16, 2)), crash_bar=4),
    "half":   dict(kick=[0, 7, 10], snare=[8], hat=list(range(16)), crash_bar=8),
    "tribal": dict(kick=[0, 6, 10], snare=[], hat=list(range(16)), tom=[3, 8, 12], crash_bar=0),
    "boss":   dict(kick=[0, 3, 6, 8, 10, 12], snare=[4, 12], hat=list(range(16)), crash_bar=4),
}


def render(name, spec):
    rng = np.random.default_rng(spec["seed"])
    bpm, bars = spec["bpm"], spec["bars"]
    beat = 60.0 / bpm; bar = beat * 4; s16 = beat / 4
    L = int(bars * bar * SR); tail = int(3.0 * SR)
    dry = np.zeros((2, L + tail)); wet = np.zeros((2, L + tail))
    chords = spec["chords"]; drums = DRUMS[spec["drums"]]
    for b in range(bars):
        root, tones = chords[b % len(chords)]
        t0 = int(b * bar * SR)
        at = lambda step: t0 + int(step * s16 * SR)
        for n in tones:
            place(wet, pad_note(midi(n), bar * 1.02, rng) * spec.get("pad", 1.0), t0)
        style = spec["bass"]
        if style == "eighth":
            for k in range(8):
                f = midi(root - 12) * (2 if k % 4 == 3 else 1)
                place(dry, saw_bass(f, beat * 0.46), at(k * 2))
        elif style == "sync":
            for k in (0, 3, 6, 8, 11, 14):
                place(dry, saw_bass(midi(root - 12), s16 * 2.4), at(k))
        else:
            place(dry, bass_note(midi(root - 12), bar * 0.95), t0)
        div = spec["arp"]
        arp = [tones[0], tones[1], tones[2], tones[3], tones[-1] + 12]
        pat = spec.get("pattern", [0, 2, 1, 3, 0, 2, 4, 3])
        for k in range(int(4 * div)):
            nn = arp[pat[k % len(pat)]] + 12
            place(wet, pluck(midi(nn), beat / div * 2.6, 1.2) * (0.6 + 0.35 * (k % 2 == 0)) * spec.get("arp_gain", 1.0), t0 + int(k * beat / div * SR))
        for st in spec.get("stabs", []):
            place(dry, stab([x + 12 for x in tones[:4]]), at(st))
        if spec.get("lead") and b % 2 == 0:
            motif = spec["lead"]
            for k, deg in enumerate(motif):
                if deg is None:
                    continue
                note = tones[deg % len(tones)] + 24
                place(dry, saw_lead(midi(note), s16 * 3.2), at(k * 2))
        for k in range(4):
            if rng.random() < spec.get("bells", 0.3):
                note = int(rng.choice(spec["scale"])) + 72 + 12 * int(rng.random() < 0.3)
                place(wet, bell(midi(note)) * rng.uniform(0.5, 0.9), t0 + int(k * beat * SR))
        for st in drums["kick"]:
            place(dry, kick() * (1.1 if st % 4 == 0 else 0.8), at(st))
        for st in drums["snare"]:
            place(dry, snare(rng), at(st))
        for st in drums.get("tom", []):
            place(dry, tom(110 if st % 2 else 90), at(st))
        for st in drums["hat"]:
            place(dry, hat(0.05, rng) * (1.3 if st % 4 == 2 else 0.6), at(st))
        if drums["crash_bar"] and b % drums["crash_bar"] == 0:
            place(dry, crash(rng), t0)
        if drums["crash_bar"] and b % drums["crash_bar"] == drums["crash_bar"] - 1:
            place(dry, riser(bar, rng), t0)
        if b % 4 == 1 and spec.get("alien"):
            place(wet, lead_glide(midi(tones[2] + 12), midi(tones[3] + 12), bar * 1.5, rng), t0 + int(beat * SR))
    wet = echo(wet, beat * 0.75, 0.38, 0.5)
    verb = reverb(wet, mix=spec.get("verb", 0.6), seed=spec["seed"])
    mix = dry * 0.95 + wet * 0.8
    mix = np.pad(mix, ((0, 0), (0, max(0, verb.shape[1] - mix.shape[1]))))
    mix[:, : verb.shape[1]] += verb[:, : mix.shape[1]]
    body = mix[:, :L].copy(); over = mix[:, L:]
    body[:, : min(over.shape[1], L)] += over[:, :L]
    if spec.get("squash"):
        body = np.tanh(spec["squash"] * body) / np.tanh(spec["squash"])
    body = body / np.max(np.abs(body)) * 0.88
    write_wav(name, body)
    print(name, "%.1f s" % (L / SR))


if __name__ == "__main__":
    SPEC = {
        "bgm_activists.wav": dict(seed=21, bpm=132, bars=16, drums="battle", bass="eighth", arp=4, stabs=[0, 6, 10], squash=1.7,
            lead=[2, None, 3, 2, 1, None, 2, None], scale=[4, 6, 7, 9, 11], bells=0.2, pad=0.9, verb=0.45,
            chords=[(40, [52, 59, 64, 67, 71]), (36, [48, 55, 60, 64, 67]), (38, [50, 57, 62, 66, 69]), (35, [47, 54, 59, 62, 66])]),
        "bgm_travel_venus.wav": dict(seed=33, bpm=140, bars=16, drums="half", bass="sync", arp=4, stabs=[0, 3, 10], squash=1.9, alien=True,
            lead=[3, None, 2, None, 3, 4, None, 3], scale=[2, 3, 6, 7, 9, 10, 0], bells=0.25, pad=0.9, verb=0.5, pattern=[0, 3, 1, 4, 0, 2, 3, 1],
            chords=[(38, [50, 57, 62, 65, 69]), (39, [51, 58, 63, 67, 70]), (43, [43, 50, 55, 58, 62]), (45, [45, 52, 57, 61, 64])]),
        "bgm_travel_mars.wav": dict(seed=44, bpm=124, bars=16, drums="battle", bass="eighth", arp=4, stabs=[0, 8], squash=1.6,
            lead=[4, None, 3, 2, 4, None, 3, None], scale=[9, 11, 0, 2, 4, 5, 7], bells=0.25, pad=1.1, verb=0.55,
            chords=[(45, [45, 52, 57, 60, 64]), (41, [53, 57, 60, 64, 67]), (36, [48, 55, 60, 64, 67]), (43, [43, 50, 55, 59, 62])]),
        "bgm_venus.wav": dict(seed=55, bpm=98, bars=16, drums="tribal", bass="sync", arp=2, stabs=[], squash=1.3, alien=True,
            lead=None, scale=[2, 3, 6, 7, 9, 10, 0], bells=0.55, pad=1.0, verb=0.6, arp_gain=0.9, pattern=[0, 1, 2, 4, 3, 2, 1, 0],
            chords=[(38, [50, 57, 62, 64, 65]), (39, [51, 58, 63, 67, 70]), (36, [48, 55, 60, 64, 67]), (38, [50, 57, 62, 64, 65])]),
        "bgm_boss.wav": dict(seed=66, bpm=144, bars=16, drums="boss", bass="eighth", arp=4, stabs=[0, 3, 6, 10, 12], squash=2.1, alien=False,
            lead=[2, 2, None, 3, 2, None, 4, 3], scale=[2, 5, 7, 9, 10, 0], bells=0.1, pad=1.0, verb=0.4, pattern=[0, 2, 1, 3, 0, 2, 4, 3],
            chords=[(38, [50, 57, 60, 65, 69]), (34, [46, 53, 58, 62, 65]), (43, [43, 50, 55, 58, 62]), (45, [45, 52, 57, 61, 64])]),
        "bgm_mars.wav": dict(seed=77, bpm=112, bars=16, drums="tribal", bass="eighth", arp=2, stabs=[0, 7], squash=1.5, alien=False,
            lead=[None, 2, None, 3, None, 2, 1, None], scale=[9, 10, 0, 2, 4, 5, 7], bells=0.15, pad=1.1, verb=0.65, arp_gain=0.8,
            pattern=[0, 2, 1, 3, 0, 4, 2, 1],
            chords=[(33, [45, 52, 57, 60, 64]), (34, [46, 53, 58, 62, 65]), (31, [43, 50, 55, 58, 62]), (33, [45, 52, 57, 60, 64])]),
    }
    import sys
    wanted = sys.argv[1:] or list(SPEC)
    for fn in wanted:
        render(fn, SPEC[fn])
