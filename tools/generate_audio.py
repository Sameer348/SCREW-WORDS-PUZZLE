#!/usr/bin/env python3
"""
Synthesises every original sound effect and the background music loop for
Screw Word Quest. No samples are downloaded; everything is generated from math.

Run from the project root:  python3 tools/generate_audio.py
Requires macOS `afconvert` to compress the music loop to AAC (.m4a).
"""
import math
import os
import random
import struct
import subprocess
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SND = os.path.join(ROOT, "ScrewWordQuest", "Resources", "Sounds")
MUS = os.path.join(ROOT, "ScrewWordQuest", "Resources", "Music")
RATE = 44100
rng = random.Random(42)


def write(path, samples, rate=RATE):
    peak = max(1e-9, max(abs(s) for s in samples))
    scale = 0.85 / peak if peak > 0.85 else 1.0
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s * scale)) * 32767)) for s in samples))


def env(t, attack, decay):
    if t < attack:
        return t / attack
    return math.exp(-(t - attack) / decay)


def tone(freq, dur, attack=0.004, decay=0.1, harmonics=((1, 1.0),), vol=0.6, glide=0.0):
    out = []
    n = int(dur * RATE)
    phase = [0.0] * len(harmonics)
    for i in range(n):
        t = i / RATE
        f = freq * (1 + glide * t / dur)
        s = 0.0
        for k, (mult, amp) in enumerate(harmonics):
            phase[k] += 2 * math.pi * f * mult / RATE
            s += amp * math.sin(phase[k])
        out.append(vol * s * env(t, attack, decay))
    return out


def noise(dur, decay, vol=0.5, lowpass=0.3):
    out, prev = [], 0.0
    for i in range(int(dur * RATE)):
        t = i / RATE
        prev += lowpass * ((rng.random() * 2 - 1) - prev)
        out.append(vol * prev * env(t, 0.001, decay))
    return out


def mix(*parts, offsets=None):
    offsets = offsets or [0.0] * len(parts)
    length = max(int(o * RATE) + len(p) for p, o in zip(parts, offsets))
    out = [0.0] * length
    for p, o in zip(parts, offsets):
        start = int(o * RATE)
        for i, s in enumerate(p):
            out[start + i] += s
    return out


METAL = ((1, 1.0), (2.76, 0.5), (5.4, 0.25), (8.93, 0.12))
BELL = ((1, 1.0), (2, 0.4), (3, 0.2), (4.2, 0.1))


def main():
    os.makedirs(SND, exist_ok=True)
    os.makedirs(MUS, exist_ok=True)
    sounds = {
        "tap": tone(880, 0.08, decay=0.025, harmonics=((1, 1), (2, 0.3)), vol=0.5),
        "screw_select": mix(noise(0.05, 0.01, 0.6, 0.8), tone(1900, 0.18, decay=0.05, harmonics=METAL, vol=0.4)),
        "screw_turn": mix(*[noise(0.03, 0.006, 0.7, 0.9) for _ in range(4)],
                          offsets=[0, 0.045, 0.09, 0.135]),
        "screw_remove": mix(tone(500, 0.22, decay=0.08, glide=1.6, vol=0.5),
                            tone(2400, 0.25, decay=0.07, harmonics=METAL, vol=0.25), offsets=[0, 0.05]),
        "word_correct": mix(*[tone(f, 0.35, decay=0.12, harmonics=BELL, vol=0.45) for f in (523.25, 659.25, 783.99, 1046.5)],
                            offsets=[0, 0.07, 0.14, 0.21]),
        "word_wrong": mix(tone(180, 0.3, decay=0.12, harmonics=((1, 1), (2, 0.5), (3, 0.3)), vol=0.5, glide=-0.3),
                          tone(170, 0.3, decay=0.12, vol=0.3)),
        "coin": mix(tone(1318.5, 0.12, decay=0.04, harmonics=BELL, vol=0.4),
                    tone(1975.5, 0.3, decay=0.1, harmonics=BELL, vol=0.4), offsets=[0, 0.07]),
        "bonus": mix(*[tone(f, 0.25, decay=0.08, harmonics=BELL, vol=0.4) for f in (880, 1108.7, 1318.5)],
                     offsets=[0, 0.06, 0.12]),
        "plank_drop": mix(tone(90, 0.5, decay=0.15, harmonics=((1, 1), (1.5, 0.4), (2.3, 0.2)), vol=0.7, glide=-0.4),
                          noise(0.4, 0.12, 0.4, 0.15)),
        "unlock": mix(noise(0.04, 0.01, 0.6, 0.9), tone(1200, 0.3, decay=0.1, harmonics=METAL, vol=0.35),
                      tone(1600, 0.3, decay=0.1, harmonics=METAL, vol=0.3), offsets=[0, 0.03, 0.12]),
        "level_complete": mix(*[tone(f, 0.6, decay=0.25, harmonics=BELL, vol=0.4)
                                for f in (523.25, 659.25, 783.99, 1046.5, 1318.5)],
                              offsets=[0, 0.12, 0.24, 0.36, 0.48]),
        "victory": mix(*[tone(f, 1.6, attack=0.02, decay=0.6, harmonics=BELL, vol=0.3)
                         for f in (261.63, 329.63, 392.0, 523.25, 659.25, 783.99)],
                       *[tone(f, 0.2, decay=0.07, harmonics=BELL, vol=0.3) for f in (1046.5, 1318.5, 1568, 2093)],
                       offsets=[0, 0, 0, 0.02, 0.02, 0.02, 0.4, 0.5, 0.6, 0.7]),
        "level_failed": mix(*[tone(f, 0.45, decay=0.2, harmonics=((1, 1), (2, 0.3)), vol=0.4)
                              for f in (392.0, 349.23, 293.66)], offsets=[0, 0.18, 0.36]),
    }
    for name, s in sounds.items():
        write(os.path.join(SND, name + ".wav"), s)

    # Background music: gentle pentatonic loop over soft chord pads (24 s, seamless).
    rate = 22050
    bpm, beats = 96, 32
    beat = 60 / bpm
    total = int(beats * beat * rate)
    out = [0.0] * total
    chords = [(261.63, 329.63, 392.0), (220.0, 261.63, 329.63), (174.61, 220.0, 261.63), (196.0, 246.94, 293.66)]
    for ci, chord in enumerate(chords * 2):
        start = int(ci * 4 * beat * rate)
        length = int(4 * beat * rate)
        for f in chord:
            for i in range(length):
                t = i / rate
                a = min(1, t / 0.4) * min(1, (length - i) / (0.4 * rate))
                out[(start + i) % total] += 0.07 * a * (math.sin(2 * math.pi * f * t) + 0.3 * math.sin(4 * math.pi * f * t))
    scale = [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5]
    mrng = random.Random(7)
    for b in range(beats * 2):
        if mrng.random() < 0.55:
            f = mrng.choice(scale)
            start = int(b * beat / 2 * rate)
            for i in range(int(0.6 * rate)):
                t = i / rate
                out[(start + i) % total] += 0.12 * math.exp(-t / 0.18) * (math.sin(2 * math.pi * f * t) + 0.25 * math.sin(6 * math.pi * f * t))
    wav = os.path.join(MUS, "music_loop.wav")
    write(wav, out, rate)
    m4a = os.path.join(MUS, "music_loop.m4a")
    subprocess.run(["afconvert", "-f", "m4af", "-d", "aac", "-b", "48000", wav, m4a], check=True)
    os.remove(wav)
    print("generated", len(sounds), "sounds + music loop")


if __name__ == "__main__":
    main()
