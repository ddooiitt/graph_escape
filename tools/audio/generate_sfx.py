"""Graph Escape 8-bit SFX generator.

Every new sound effect in assets/audio/sfx/gen/ is made by this script (no samples).
Run from the project root:  python tools/audio/generate_sfx.py
Output: 44.1 kHz mono 16-bit WAV. Re-running overwrites the files with identical data
(fixed random seed), so the script is the source of truth for these assets.
"""

from __future__ import annotations

import os
import sys
import wave
import zlib

import numpy as np

RATE = 44100
OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio", "sfx", "gen")
RNG = np.random.default_rng(20261019)


# --- building blocks -------------------------------------------------------

def _t(seconds: float) -> np.ndarray:
    return np.arange(int(RATE * seconds)) / RATE


def _phase(freq: np.ndarray | float, seconds: float) -> np.ndarray:
    """Phase (in cycles) for a constant or per-sample frequency."""
    n = int(RATE * seconds)
    f = np.full(n, float(freq)) if np.isscalar(freq) else np.asarray(freq, dtype=float)[:n]
    return np.cumsum(f) / RATE


def square(freq, seconds: float, duty: float = 0.5) -> np.ndarray:
    return np.where((_phase(freq, seconds) % 1.0) < duty, 1.0, -1.0)


def triangle(freq, seconds: float) -> np.ndarray:
    p = _phase(freq, seconds) % 1.0
    return 4.0 * np.abs(p - 0.5) - 1.0


def noise(seconds: float, step: int = 1) -> np.ndarray:
    """8-bit style noise; a larger step holds each value longer (lower, rougher)."""
    n = int(RATE * seconds)
    raw = RNG.uniform(-1.0, 1.0, n // step + 1)
    return np.repeat(raw, step)[:n]


def sweep(f0: float, f1: float, seconds: float, curve: float = 1.0) -> np.ndarray:
    x = np.linspace(0.0, 1.0, int(RATE * seconds)) ** curve
    return f0 + (f1 - f0) * x


def env(seconds: float, attack: float = 0.004, decay_power: float = 1.5) -> np.ndarray:
    n = int(RATE * seconds)
    x = np.linspace(0.0, 1.0, n)
    e = (1.0 - x) ** decay_power
    a = max(1, int(RATE * attack))
    e[:a] *= np.linspace(0.0, 1.0, a)
    return e


def lowpass(signal: np.ndarray, amount: float) -> np.ndarray:
    """One-pole low-pass, amount 0..1 (higher = darker). Softens harsh square edges."""
    out = np.empty_like(signal)
    acc = 0.0
    k = 1.0 - amount
    for i, s in enumerate(signal):
        acc += k * (s - acc)
        out[i] = acc
    return out


def tone(freq, seconds: float, wave_fn=square, decay: float = 1.5, soft: float = 0.55, **kw) -> np.ndarray:
    return lowpass(wave_fn(freq, seconds, **kw) * env(seconds, decay_power=decay), soft)


def seq(*parts: np.ndarray, gap: float = 0.0) -> np.ndarray:
    silence = np.zeros(int(RATE * gap))
    out: list[np.ndarray] = []
    for i, p in enumerate(parts):
        if i:
            out.append(silence)
        out.append(p)
    return np.concatenate(out)


def mix(*parts: np.ndarray) -> np.ndarray:
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[: len(p)] += p
    return out


def note(name: str) -> float:
    names = {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}
    base = names[name[0]]
    rest = name[1:]
    if rest.startswith("#"):
        base += 1
        rest = rest[1:]
    elif rest.startswith("b"):
        base -= 1
        rest = rest[1:]
    octave = int(rest)
    return 440.0 * 2.0 ** ((base + (octave - 4) * 12) / 12.0)


def arp(names: list[str], each: float, wave_fn=square, decay: float = 1.2, duty: float = 0.5) -> np.ndarray:
    kw = {"duty": duty} if wave_fn is square else {}
    return np.concatenate([tone(note(n), each, wave_fn, decay=decay, **kw) for n in names])


# --- sounds ------------------------------------------------------------------
# Names match GameAudio SOUNDS keys. Keep each one short and distinct.

def ui_move() -> np.ndarray:
    return tone(note("E6"), 0.035, square, decay=2.0, soft=0.7, duty=0.25) * 0.6


def ui_back() -> np.ndarray:
    return seq(tone(note("A5"), 0.045, square, soft=0.65, duty=0.25),
               tone(note("E5"), 0.07, square, soft=0.65, duty=0.25))


def lever() -> np.ndarray:
    click = noise(0.012, step=2) * env(0.012, decay_power=3)
    clack = tone(note("C5"), 0.06, square, decay=3.0, soft=0.6, duty=0.125)
    return seq(click, clack)


def plate_press() -> np.ndarray:
    thump = tone(sweep(260, 120, 0.09), 0.09, triangle, decay=2.2, soft=0.3)
    return mix(thump, noise(0.03, step=6) * env(0.03, decay_power=3) * 0.35)


def plate_release() -> np.ndarray:
    return tone(sweep(160, 300, 0.07), 0.07, triangle, decay=2.0, soft=0.3) * 0.8


def door_open() -> np.ndarray:
    body = square(sweep(110, 330, 0.28), 0.28, duty=0.25) * env(0.28, attack=0.02, decay_power=0.8)
    return lowpass(body, 0.8) * 0.9


def door_close() -> np.ndarray:
    body = square(sweep(300, 90, 0.22), 0.22, duty=0.25) * env(0.22, attack=0.01, decay_power=1.0)
    slam = noise(0.05, step=5) * env(0.05, decay_power=2.5) * 0.5
    return seq(lowpass(body, 0.8) * 0.9, slam)


def launcher() -> np.ndarray:
    whoosh = lowpass(noise(0.14, step=1), 0.5) * env(0.14, attack=0.01, decay_power=2.0)
    twang = tone(sweep(900, 400, 0.08), 0.08, square, decay=2.0, soft=0.6, duty=0.125) * 0.4
    return mix(whoosh, twang)


def warning() -> np.ndarray:
    beep = tone(note("A5"), 0.06, square, decay=0.4, soft=0.5, duty=0.5) * 0.7
    return seq(beep, beep, gap=0.04)


def bomb() -> np.ndarray:
    boom = lowpass(noise(0.6, step=8), 0.75) * env(0.6, attack=0.002, decay_power=2.2)
    low = triangle(sweep(120, 40, 0.4), 0.4) * env(0.4, decay_power=1.6) * 0.8
    return mix(boom * 1.4, low)


def shield_block() -> np.ndarray:
    ping = mix(tone(note("E6"), 0.18, triangle, decay=2.5, soft=0.2),
               tone(note("B6"), 0.12, square, decay=3.0, soft=0.6, duty=0.125) * 0.3)
    hit = noise(0.02, step=1) * env(0.02, decay_power=3) * 0.4
    return mix(hit, ping)


def teleport() -> np.ndarray:
    up = square(sweep(300, 1500, 0.22, curve=0.7), 0.22, duty=0.25)
    wobble = 0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 30 * _t(0.22)))
    return lowpass(up * wobble * env(0.22, attack=0.01, decay_power=0.9), 0.6) * 0.8


def clone_spawn() -> np.ndarray:
    return arp(["C5", "G5", "C6", "E6"], 0.045, square, duty=0.25) * 0.8


def clone_pop() -> np.ndarray:
    return arp(["E6", "C6", "G5"], 0.04, square, duty=0.25) * 0.7


def flag() -> np.ndarray:
    return seq(arp(["G5", "C6", "E6"], 0.07, square, duty=0.5),
               tone(note("G6"), 0.22, square, decay=1.6, duty=0.5)) * 0.75


def zone() -> np.ndarray:
    air = lowpass(noise(0.45, step=1), 0.9) * env(0.45, attack=0.15, decay_power=1.2)
    shimmer = tone(sweep(400, 800, 0.45), 0.45, triangle, decay=1.2, soft=0.3) * 0.25
    return mix(air * 1.6, shimmer)


def boss_hit() -> np.ndarray:
    crunch = noise(0.12, step=3) * env(0.12, decay_power=2.0)
    drop = tone(sweep(400, 120, 0.15), 0.15, square, decay=1.8, soft=0.6, duty=0.5)
    return mix(crunch * 0.8, drop * 0.7)


def boss_defeat() -> np.ndarray:
    blasts = seq(bomb()[: int(RATE * 0.3)], bomb()[: int(RATE * 0.3)] * 0.8, bomb() * 0.9, gap=0.02)
    fanfare = arp(["C5", "E5", "G5", "C6"], 0.09, square, duty=0.5) * 0.6
    tail = tone(note("C6"), 0.5, square, decay=1.4, duty=0.5) * 0.6
    return seq(blasts, fanfare, tail, gap=0.05)


def gravity() -> np.ndarray:
    wob = 1.0 + 0.08 * np.sin(2 * np.pi * 18 * _t(0.3))
    body = triangle(sweep(600, 150, 0.3) * wob, 0.3) * env(0.3, attack=0.01, decay_power=1.0)
    return lowpass(body, 0.2) * 0.9


def derivative() -> np.ndarray:
    return arp(["A6", "E6", "A5"], 0.05, square, duty=0.125) * 0.7


def integral() -> np.ndarray:
    smooth = tone(sweep(330, 990, 0.25, curve=0.6), 0.25, triangle, decay=1.0, soft=0.2)
    return smooth * 0.9


def mate_death() -> np.ndarray:
    return tone(sweep(500, 180, 0.3), 0.3, square, decay=1.2, soft=0.75, duty=0.5) * 0.6


def ready() -> np.ndarray:
    return seq(tone(note("C6"), 0.05, square, soft=0.6, duty=0.25),
               tone(note("G6"), 0.09, square, soft=0.6, duty=0.25), gap=0.01)


def edit_open() -> np.ndarray:
    return arp(["C5", "E5", "G5"], 0.04, triangle) * 0.9


def edit_confirm() -> np.ndarray:
    return seq(tone(note("G5"), 0.05, square, soft=0.6, duty=0.25),
               tone(note("C6"), 0.12, square, decay=1.6, soft=0.6, duty=0.25))


def cannon() -> np.ndarray:
    boom = lowpass(noise(0.3, step=10), 0.7) * env(0.3, decay_power=2.4)
    thud = triangle(sweep(160, 50, 0.25), 0.25) * env(0.25, decay_power=1.5)
    return mix(boom * 1.2, thud)


def laser() -> np.ndarray:
    zap = square(sweep(1400, 300, 0.18, curve=0.5), 0.18, duty=0.25)
    return lowpass(zap * env(0.18, decay_power=1.4), 0.5) * 0.7


def power_on() -> np.ndarray:
    hum = square(sweep(60, 240, 0.35), 0.35, duty=0.5) * env(0.35, attack=0.05, decay_power=0.7)
    buzz = noise(0.35, step=40) * 0.2 * env(0.35, decay_power=1.0)
    return lowpass(hum + buzz, 0.85) * 1.2


def power_off() -> np.ndarray:
    hum = square(sweep(220, 50, 0.3), 0.3, duty=0.5) * env(0.3, decay_power=1.2)
    return lowpass(hum, 0.85) * 1.1


def repair() -> np.ndarray:
    tick = mix(noise(0.02, step=2) * env(0.02, decay_power=3) * 0.5,
               tone(note("D6"), 0.03, square, decay=3.0, soft=0.6, duty=0.125) * 0.6)
    return seq(tick, tick, tick, gap=0.05)


def hurt() -> np.ndarray:
    hit = noise(0.05, step=2) * env(0.05, decay_power=2.5) * 0.6
    drop = tone(sweep(700, 250, 0.12), 0.12, square, decay=1.6, soft=0.6, duty=0.25)
    return mix(hit, drop)


def join() -> np.ndarray:
    return arp(["E5", "A5"], 0.07, triangle, decay=1.0)


def leave() -> np.ndarray:
    return arp(["A5", "E5"], 0.08, triangle, decay=1.0) * 0.9


SOUNDS = {
    "ui_move": ui_move, "ui_back": ui_back,
    "lever": lever, "plate_press": plate_press, "plate_release": plate_release,
    "door_open": door_open, "door_close": door_close,
    "launcher": launcher, "warning": warning, "bomb": bomb, "shield_block": shield_block,
    "teleport": teleport, "clone_spawn": clone_spawn, "clone_pop": clone_pop,
    "flag": flag, "zone": zone, "boss_hit": boss_hit, "boss_defeat": boss_defeat,
    "gravity": gravity, "derivative": derivative, "integral": integral,
    "mate_death": mate_death, "ready": ready, "edit_open": edit_open, "edit_confirm": edit_confirm,
    "cannon": cannon, "laser": laser, "power_on": power_on, "power_off": power_off, "repair": repair,
    "hurt": hurt, "join": join, "leave": leave,
}


def write_wav(path: str, data: np.ndarray, peak: float = 0.7) -> None:
    data = data - np.mean(data)
    fade = min(len(data), int(RATE * 0.004))
    data[-fade:] *= np.linspace(1.0, 0.0, fade)  # no click at the end
    m = np.max(np.abs(data))
    if m > 0:
        data = data / m * peak
    pcm = (data * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())


def main(names: list[str]) -> None:
    global RNG
    os.makedirs(OUT_DIR, exist_ok=True)
    for name in names or list(SOUNDS):
        RNG = np.random.default_rng(zlib.crc32(name.encode()))  # same noise per sound every run
        data = SOUNDS[name]()
        path = os.path.join(OUT_DIR, name + ".wav")
        write_wav(path, data)
        print(f"{name}.wav  {len(data) / RATE:.3f}s")


if __name__ == "__main__":
    main(sys.argv[1:])
