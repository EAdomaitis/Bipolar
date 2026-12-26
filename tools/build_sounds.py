"""Makes every sound effect from scratch. Needs numpy.

Run from the project folder: python3 tools/build_sounds.py
"""
import os
import wave

import numpy as np

RATE = 44100
OUT = "audio/sfx"
rng = np.random.default_rng(12)


def clock(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def tone(start, end, seconds, shape="sine", curve=1.0):
    """A note that slides from one pitch to another."""
    part = np.linspace(0, 1, int(RATE * seconds)) ** curve
    phase = 2 * np.pi * np.cumsum(start * (end / start) ** part) / RATE
    if shape == "sine":
        return np.sin(phase)
    if shape == "soft":  # A rounded square, a little like an old game console.
        return np.tanh(2.5 * np.sin(phase)) * 0.8
    return sum(np.sin(phase * n) / n for n in range(1, 7)) * 0.6


def noise(seconds, low, high, low_end=None, high_end=None):
    """Hiss between two pitches. The band can move while it plays."""
    n = int(RATE * seconds)
    raw = rng.standard_normal(n)

    def band(a, b):
        power = np.fft.rfft(raw)
        at = np.fft.rfftfreq(n, 1 / RATE)
        shape = 1 / (1 + (a / np.maximum(at, 1)) ** 4) / (1 + (at / b) ** 4)
        made = np.fft.irfft(power * shape, n)
        return made / (np.abs(made).max() + 1e-9)

    first = band(low, high)
    if low_end is None:
        return first
    part = np.linspace(0, 1, n)
    return first * (1 - part) + band(low_end, high_end) * part


def fade(sound, attack=0.004, fall=None, power=2.0):
    """Quick start, then a curve down to silence."""
    n = len(sound)
    shape = np.linspace(1, 0, n) ** power if fall is None else np.exp(-np.arange(n) / RATE / fall)
    rise = min(int(RATE * attack), n)
    shape[:rise] *= np.linspace(0, 1, rise)
    end = min(int(RATE * 0.008), n)
    shape[-end:] *= np.linspace(1, 0, end)
    return sound * shape


def mix(*parts):
    """Each part is (sound, volume, start in seconds)."""
    n = max(int(at * RATE) + len(s) for s, _, at in parts)
    out = np.zeros(n)
    for sound, volume, at in parts:
        first = int(at * RATE)
        out[first:first + len(sound)] += sound * volume
    return out


def echo(sound, delay=0.09, amount=0.3, times=3):
    return mix(*[(sound, amount ** i, delay * i) for i in range(times + 1)])


def bells(notes, each=0.05, fall=0.16, shape="sine"):
    return mix(*[(fade(tone(f, f, fall * 4, shape) + 0.35 * tone(f * 2.76, f * 2.76, fall * 4), fall=fall), 0.6, i * each) for i, f in enumerate(notes)])


def crackle(seconds, rate, low, high):
    out = np.zeros(int(RATE * seconds))
    for _ in range(int(seconds * rate)):
        pop = fade(noise(0.012, low, high), 0.0005) * rng.uniform(0.3, 1.0)
        at = rng.integers(0, len(out) - len(pop))
        out[at:at + len(pop)] += pop
    return out


def drive(sound, much=3.0):
    """Pushes a sound until it growls. It gets louder and rougher without a higher peak."""
    return np.tanh(sound / (np.abs(sound).max() + 1e-9) * much)


def thump(start, end, seconds, much=2.5):
    """The hit you feel: a low drop with a hard front edge."""
    return mix((drive(fade(tone(start, end, seconds, curve=0.45), 0.001, power=1.6), much), 1.0, 0), (fade(noise(0.012, 1500, 9000), 0.0003), 0.7, 0))


def gun(high, low, seconds, body=95):
    """One blaster shot: a crack, a falling growl, a punch underneath and a short tail in the air."""
    growl = drive(mix((fade(tone(high, low, seconds, "saw", 0.4), 0.0008), 0.8, 0), (fade(tone(high * 0.503, low * 0.5, seconds, "soft", 0.4), 0.0008), 0.7, 0)), 3.5)
    return mix((thump(body * 4.5, body * 0.8, seconds * 1.3), 0.7, 0), (growl, 1.0, 0), (drive(fade(noise(seconds * 1.6, 500, 6500, 200, 1800), 0.0005, power=3.0), 2.0), 0.9, 0))


def drone_charge():
    """Four rising steps over 0.6 s, matching the four steps of its core."""
    steps = [(fade(tone(f, f * 1.04, 0.15, "soft"), 0.004, power=0.6), 0.35 + i * 0.12, i * 0.15) for i, f in enumerate((220, 294, 392, 587))]
    whine = tone(160, 900, 0.6, "saw", 1.4) * np.linspace(0.05, 0.3, int(RATE * 0.6))
    return mix(*steps, (fade(whine, 0.02, power=0.15), 0.5, 0))


def flame(seconds):
    t = clock(seconds)
    roar = noise(seconds, 90, 900, 70, 500) * (0.75 + 0.25 * noise(seconds, 2, 14))
    air = noise(seconds, 900, 4500) * 0.3
    body = (roar + air)[:len(t)]
    return mix((fade(body, 0.03, power=0.5), 0.9, 0), (crackle(seconds, 45, 900, 6000), 0.35, 0))


# Name: (sound, how loud its peak is).
def sounds():
    return {
        "jump": (mix((fade(tone(250, 560, 0.15, "soft", 0.7)), 0.7, 0), (fade(noise(0.08, 500, 2500)), 0.2, 0)), 0.34),
        "wall_jump": (mix((fade(tone(330, 760, 0.15, "soft", 0.7)), 0.7, 0), (fade(noise(0.07, 700, 3500)), 0.5, 0)), 0.36),
        "land": (mix((fade(tone(130, 55, 0.11)), 0.9, 0), (fade(noise(0.06, 200, 1400)), 0.35, 0)), 0.36),
        "dash": (mix((fade(noise(0.26, 500, 2200, 1800, 7000), 0.012), 0.8, 0), (fade(tone(190, 420, 0.18, "saw")), 0.3, 0)), 0.40),
        "dash_ice": (mix((fade(noise(0.28, 2500, 7000, 5000, 12000), 0.012), 0.7, 0), (bells((1568, 2093, 2637), 0.03, 0.07), 0.35, 0.01)), 0.40),
        "dash_fire": (mix((drive(fade(noise(0.42, 110, 1300, 200, 3200), 0.008), 2.2), 1.0, 0), (thump(170, 42, 0.3), 0.8, 0), (crackle(0.4, 70, 900, 6000), 0.4, 0)), 0.56),
        "shot": (gun(1150, 95, 0.13), 0.58),
        "hit": (mix((thump(420, 90, 0.14), 0.7, 0), (drive(fade(noise(0.13, 400, 5200), 0.0005), 3.0), 1.0, 0), (drive(fade(tone(900, 220, 0.08, "saw")), 2.0), 0.5, 0)), 0.52),
        "aim": (mix((fade(tone(520, 1040, 0.16, "sine", 0.6), 0.01), 0.6, 0), (fade(noise(0.18, 2000, 6000), 0.06), 0.2, 0)), 0.32),
        "rebound": (mix((fade(tone(300, 1300, 0.24, "soft", 0.6)), 0.6, 0), (fade(tone(110, 48, 0.2)), 0.9, 0), (bells((784, 1175, 1568), 0.035, 0.12), 0.4, 0.02)), 0.48),
        "to_ice": (echo(mix((bells((1047, 1319, 1568, 2093, 2637), 0.045, 0.14), 0.6, 0), (fade(noise(0.4, 4000, 11000), 0.05), 0.2, 0)), 0.1, 0.25, 2), 0.42),
        "to_fire": (mix((fade(noise(0.6, 120, 1500, 80, 500), 0.02), 1.0, 0), (fade(tone(80, 190, 0.35, "saw")), 0.3, 0), (crackle(0.6, 55, 900, 6000), 0.4, 0)), 0.50),
        "to_flow": (echo(mix((bells((440, 659, 880), 0.06, 0.2), 0.6, 0), (fade(tone(220, 440, 0.4), 0.05), 0.4, 0)), 0.12, 0.3, 2), 0.42),
        "hurt": (mix((fade(tone(340, 110, 0.24, "saw")), 0.7, 0), (fade(noise(0.12, 400, 3000)), 0.5, 0)), 0.46),
        "overheat": (mix((fade(noise(0.9, 60, 1600, 40, 300), 0.004), 1.0, 0), (fade(tone(140, 32, 0.6)), 0.9, 0), (crackle(0.9, 50, 800, 6000), 0.4, 0)), 0.60),
        "freeze": (mix((crackle(0.3, 130, 2500, 9000), 0.8, 0), (bells((2093, 1568, 1175, 784), 0.07, 0.2), 0.5, 0.05), (fade(tone(200, 70, 0.4)), 0.5, 0)), 0.54),
        "splash": (mix((fade(noise(0.5, 400, 3500, 150, 900), 0.008), 0.9, 0), *[(fade(tone(f, f * 1.8, 0.07)), 0.3, 0.12 + i * 0.06) for i, f in enumerate((420, 610, 500, 760))]), 0.46),
        "ice_break": (mix((crackle(0.4, 160, 1800, 9000), 0.9, 0), (fade(noise(0.3, 200, 2500)), 0.6, 0), (bells((2637, 1976, 2349), 0.04, 0.1), 0.3, 0.02)), 0.50),
        "thorn": (mix((fade(noise(0.28, 300, 2600), 0.02), 0.7, 0), (crackle(0.28, 60, 1000, 6000), 0.6, 0)), 0.26),
        "drone_charge": (drone_charge(), 0.30),
        "drone_flame": (flame(0.95), 0.50),
        "drone_break": (mix((drive(fade(noise(0.85, 180, 4200, 90, 700), 0.0008, power=2.6), 3.0), 1.0, 0), (thump(260, 38, 0.6, 4.0), 0.8, 0), (crackle(0.8, 70, 1200, 7000), 0.6, 0.05), (drive(fade(tone(900, 90, 0.35, "saw")), 2.5), 0.6, 0)), 0.70),
        "finish": (echo(mix(*[(fade(tone(f, f, 0.7, "soft"), fall=0.22), 0.45, i * 0.09) for i, f in enumerate((523, 659, 784, 1047, 1319))], (bells((2093, 2637), 0.09, 0.25), 0.3, 0.4)), 0.16, 0.3, 2), 0.50),
        "menu_move": (fade(tone(660, 700, 0.045, "soft")), 0.16),
        "menu_pick": (bells((784, 1175), 0.05, 0.08, "soft"), 0.28),
        # New ones go at the end, so the noise in those above never changes.
        "charge_ready": (mix((fade(tone(700, 1400, 0.14, "sine", 0.6), 0.01), 0.6, 0), (bells((1568, 2349), 0.04, 0.07), 0.4, 0.05)), 0.26),
        "bolt": (mix((gun(820, 45, 0.42, 80), 1.0, 0), (drive(fade(noise(0.6, 90, 2600, 50, 400), 0.001, power=2.4), 2.5), 0.6, 0.01), (fade(tone(2400, 300, 0.2, "saw", 0.5)), 0.25, 0)), 0.68),
        "flamethrower": (mix((drive(flame(0.8), 2.6), 1.0, 0), (thump(150, 45, 0.35), 0.7, 0), (fade(tone(62, 48, 0.8, "saw"), 0.02, power=0.6), 0.35, 0)), 0.62),
        "shard": (mix((thump(420, 90, 0.18), 0.4, 0), (drive(fade(noise(0.3, 1500, 9000, 1000, 5000), 0.001), 2.5), 1.0, 0), (bells((1760, 2217, 2637), 0.03, 0.10), 0.5, 0)), 0.56),
        "shard_burst": (mix((thump(210, 45, 0.3), 0.9, 0), (drive(crackle(0.45, 190, 1800, 9500), 2.0), 0.9, 0), (bells((2637, 2093, 3136), 0.03, 0.12), 0.4, 0)), 0.64),
        "enemy_freeze": (mix((bells((2093, 1760, 1397), 0.05, 0.16), 0.6, 0), (fade(noise(0.35, 3500, 11000), 0.03), 0.4, 0)), 0.42),
        "blocked": (mix((fade(tone(1900, 1750, 0.18), fall=0.05), 0.6, 0), (fade(tone(3050, 2950, 0.14), fall=0.035), 0.4, 0), (fade(noise(0.03, 2000, 9000)), 0.4, 0)), 0.34),
        "vent": (mix((fade(noise(0.9, 900, 6000, 1500, 9000), 0.03, power=0.6), 0.9, 0), (fade(tone(420, 300, 0.6), 0.02), 0.15, 0)), 0.34),
        "boss_warn": (mix((fade(tone(294, 294, 0.16, "soft"), 0.004), 0.6, 0), (fade(tone(440, 440, 0.22, "soft"), 0.004), 0.7, 0.12)), 0.30),
        "boss_wake": (echo(mix((fade(tone(55, 41, 1.2, "saw"), 0.05), 0.9, 0), (fade(tone(82, 62, 1.1, "saw"), 0.1), 0.5, 0.1), (fade(noise(0.9, 60, 700), 0.05), 0.5, 0)), 0.2, 0.3, 2), 0.56),
        "boss_fall": (mix((fade(noise(1.6, 60, 2600, 30, 300)), 1.0, 0), (fade(tone(170, 28, 1.3, "saw")), 0.7, 0), (bells((523, 659, 784, 1047, 1319, 1568), 0.09, 0.3), 0.4, 0.6)), 0.62),
        "slam": (mix((thump(150, 26, 0.6, 3.5), 1.1, 0), (drive(fade(noise(0.5, 60, 1900, 40, 400), 0.001), 2.5), 0.6, 0), (crackle(0.45, 50, 400, 3000), 0.4, 0.05)), 0.74),
        "switch": (bells((988, 1319, 1976), 0.05, 0.12), 0.34),
        "gate": (mix((fade(tone(180, 90, 0.4, "saw")), 0.4, 0), (fade(noise(0.4, 200, 1800), 0.03), 0.5, 0), (bells((659, 988), 0.08, 0.14), 0.4, 0.1)), 0.36),
        "portal": (mix((fade(tone(320, 1500, 0.24, "sine", 0.6), 0.01), 0.6, 0), (fade(tone(640, 220, 0.22), 0.02), 0.4, 0.06), (fade(noise(0.2, 1500, 6000), 0.04), 0.2, 0)), 0.36),
        "award": (echo(mix((bells((784, 1047, 1319, 1568), 0.07, 0.2), 0.6, 0)), 0.12, 0.3, 2), 0.38),
        # A pane of glass: struck and split, closed again, and gone.
        "crack": (mix((drive(fade(noise(0.03, 2500, 12000), 0.0003), 3.0), 1.0, 0), (crackle(0.34, 120, 2600, 11000), 0.9, 0.012), (fade(tone(3400, 2500, 0.16), fall=0.05), 0.35, 0), (fade(tone(5200, 4700, 0.12), fall=0.03), 0.25, 0.02), (thump(240, 80, 0.12), 0.5, 0)), 0.54),
        "seal": (echo(mix((fade(tone(420, 1680, 0.34, "sine", 0.7), 0.03), 0.35, 0), (bells((1319, 1760, 2217, 2637, 3520), 0.04, 0.18), 0.6, 0.06), (fade(noise(0.34, 3000, 7000, 6000, 13000), 0.12), 0.16, 0)), 0.1, 0.28, 2), 0.40),
        "shatter": (mix((crackle(0.2, 90, 2600, 11000), 0.5, 0), (thump(200, 40, 0.34, 3.0), 0.9, 0.27), (drive(crackle(0.55, 210, 2200, 11500), 2.0), 1.0, 0.27), (drive(fade(noise(0.4, 1800, 11000, 900, 6000), 0.0005), 2.2), 0.7, 0.27), (bells((3136, 4186, 2637, 3729, 4978, 2349), 0.055, 0.16), 0.45, 0.31), (crackle(0.5, 26, 3000, 9000), 0.5, 0.62)), 0.66),
    }


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, (sound, peak) in sounds().items():
        sound = sound - sound.mean()
        sound = sound / np.abs(sound).max() * peak
        with wave.open(f"{OUT}/{name}.wav", "wb") as file:
            file.setnchannels(1)
            file.setsampwidth(2)
            file.setframerate(RATE)
            file.writeframes((sound * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    main()
