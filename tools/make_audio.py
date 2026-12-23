#!/usr/bin/env python3
"""Synthesises all sounds of the game (no samples, hence no licences to track).

The melody is "O Tannenbaum" (traditional, public domain), arranged as a music box.
Needs: numpy, ffmpeg.  Run from the repository root.
"""
import subprocess
import numpy as np

SR = 44100
OUT = "assets/audio/"
rng = np.random.default_rng(24)


def freq(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def bell(midi, length, decay=1.0, partials=((1, 1, 1), (2.0, .28, .7), (3.01, .14, .45), (5.4, .07, .2))):
    t = np.arange(int(length * SR)) / SR
    out = np.zeros_like(t)
    for ratio, amp, dec in partials:
        out += amp * np.sin(2 * np.pi * freq(midi) * ratio * t) * np.exp(-t / (decay * dec))
    out *= np.minimum(1, t / .003)
    return out * np.minimum(1, (length - t) / .03)


def mix(buf, start, snd, gain):
    """Adds snd to buf; whatever runs over the end wraps around (seamless loop)."""
    idx = (int(start * SR) + np.arange(len(snd))) % len(buf)
    np.add.at(buf, idx, snd * gain)


def reverb(x, wet=.25, wrap=False):
    out = x.copy()
    for delay, g in ((.031, .5), (.047, .42), (.071, .34), (.113, .25), (.171, .18)):
        d = int(delay * SR)
        y = np.roll(x, d)
        if not wrap:
            y[:d] = 0
        out += wet * g * y
    return out


def save(name, x, peak):
    x = x / np.abs(x).max() * peak
    pcm = (x * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "1",
                    "-i", "-", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "4", OUT + name], input=pcm, check=True)


def music():
    C, E, F, G, A, B = 60, 64, 65, 67, 69, 70  # B = B flat
    HC, HD = 72, 74
    a = [(C, 1), (F, .75), (F, .25), (F, 1.5), (G, .5), (A, .75), (A, .25), (A, 1.5), (A, .5),
         (G, .5), (A, .5), (B, 1), (E, 1), (G, 1), (F, 1)]
    b = [(None, .5), (HC, .5), (HC, .5), (A, .5), (HD, 1.5), (HC, .5), (HC, .75), (B, .25), (B, 1.5), (B, .5),
         (B, .5), (G, .5), (HC, 1.5), (B, .5), (B, .75), (A, .25), (A, 1)]
    song = a + a + b + a                   # 48 beats, each part starts on the upbeat
    chords_a = ["F", "F", "C7", "F"]
    chords = chords_a * 2 + ["F", "C7", "C7", "F"] + chords_a
    notes = {"F": (53, 57, 60), "C7": (48, 58, 64)}
    beat = 60 / 88
    beats = sum(d for _, d in song)
    assert beats == 48, beats
    total = 51 * beat                      # one round, padded to full bars
    buf = np.zeros(int(2 * total * SR))
    for rnd in range(2):
        pos = rnd * 51.0
        for midi, dur in song:
            if midi:
                swing = rng.uniform(-.006, .006) + .01
                mix(buf, pos * beat + swing, bell(midi + 12, 2.6, .9), .5)
                if rnd:                    # second round: sparkling octave
                    mix(buf, pos * beat + swing + .02, bell(midi + 24, 1.6, .5), .16)
            pos += dur
        for i, ch in enumerate(chords):
            for j, m in enumerate(notes[ch]):
                mix(buf, (rnd * 51 + 1 + i * 3 + j) * beat + .01, bell(m + 12, 2.2, .8), .2 if j else .27)
    save("music.ogg", reverb(buf, .3, True), .6)


def effects():
    pick = np.zeros(int(1.9 * SR))
    for i, m in enumerate((84, 88, 91, 96, 100)):
        mix(pick, .03 + i * .075, bell(m, 1.3, .55), .5 - i * .05)
    t = np.arange(int(.05 * SR)) / SR
    mix(pick, 0, np.sin(2 * np.pi * 3100 * t) * np.exp(-t / .008), .4)
    save("pick.ogg", reverb(pick), .7)

    appear = np.zeros(int(1.0 * SR))
    for i, m in enumerate((91, 86)):
        mix(appear, i * .07, bell(m, .8, .3), .5)
    save("appear.ogg", reverb(appear), .4)

    t = np.arange(int(.09 * SR)) / SR
    click = np.sin(2 * np.pi * 900 * t) * np.exp(-t / .012) + .3 * np.sin(2 * np.pi * 2300 * t) * np.exp(-t / .006)
    save("click.ogg", click * np.minimum(1, (t[-1] - t) / .01), .3)

    t = np.arange(int(.5 * SR)) / SR
    noise = np.convolve(rng.normal(size=len(t)), np.ones(9) / 9, "same")
    env = np.exp(-((t - .14) / .08) ** 2) + .5 * np.exp(-((t - .3) / .05) ** 2)
    save("paper.ogg", noise * env, .3)


music()
effects()
