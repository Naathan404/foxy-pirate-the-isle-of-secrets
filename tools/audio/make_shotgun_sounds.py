"""Synthesises the shotgun sounds into assets/audio/combat (needs numpy).

    python tools/audio/make_shotgun_sounds.py
"""

import numpy as np
from sfx_synth import drive, envelope, mix, noise, rng, seed, sweep, times, write_all

seed(1718)


def ring(seconds, partials, decay_seconds):
    """Struck metal: a few unrelated partials dying together."""
    t = times(seconds)
    tone = sum(np.sin(2 * np.pi * hz * t) / (n + 1) for n, hz in enumerate(partials))
    return tone * envelope(seconds, decay_seconds, 0.0005)


def clank(seconds, partials, decay_seconds):
    """A metal part hitting its stop: noise tick plus a short ring."""
    return mix(
        seconds,
        (0.0, 0.9, noise(seconds, 1200, 9000) * envelope(seconds, decay_seconds * 0.35)),
        (0.0, 0.5, ring(seconds, partials, decay_seconds)),
        (0.0, 0.7, noise(seconds, 250, 900) * envelope(seconds, decay_seconds * 0.6)),
    )


def blast(seconds, weight):
    """Powder blast. `weight` above 1 makes it longer and deeper."""
    return mix(
        seconds,
        # Crack: the sharp front that makes the shot read on small speakers.
        (0.0, 1.0, noise(seconds, 900, 9000) * envelope(seconds, 0.014 * weight)),
        # Body: the bark, where laptop and phone speakers are strongest.
        (0.0, 1.1, noise(seconds, 160, 2200) * envelope(seconds, 0.07 * weight)),
        # Thump: felt on headphones.
        (
            0.0,
            0.62,
            sweep(seconds, 190, 52 / weight, 0.045 * weight)
            * envelope(seconds, 0.11 * weight, 0.002),
        ),
        # Tail: smoke and distance.
        (0.012, 0.35, noise(seconds, 90, 1100) * envelope(seconds, 0.19 * weight, 0.015)),
        # Slap echo off the rocks.
        (0.085 * weight, 0.16, noise(seconds, 300, 2600) * envelope(seconds, 0.05, 0.004)),
    )


def fire():
    return drive(blast(0.62, 1.0), 2.6)


def broadside():
    seconds = 1.5
    return drive(
        mix(
            seconds,
            (0.0, 1.0, blast(seconds, 1.7)),
            # Second barrel, a hair late, thickens the first hit.
            (0.028, 0.75, blast(1.2, 1.3)),
            # Rubble rolling after the explosion rows.
            (0.12, 0.3, noise(1.2, 60, 600) * envelope(1.2, 0.34, 0.08)),
        ),
        3.0,
    )


def fuse():
    seconds = 0.5
    t = times(seconds)
    build = 0.25 + 0.75 * (t / seconds) ** 1.5
    crackle = np.zeros(len(t))
    for start in rng.uniform(0.0, seconds - 0.02, 38):
        spark = noise(0.012, 2500, 12000) * envelope(0.012, 0.0025, 0.0002)
        crackle += mix(seconds, (start, rng.uniform(0.3, 1.0), spark))
    hiss = noise(seconds, 3000, 11000)
    swell = sweep(seconds, 90, 420, 0.45) * (t / seconds) ** 2
    return (0.45 * hiss + 0.8 * crackle + 0.18 * swell) * build


def pump():
    seconds = 0.34
    slide = noise(0.07, 700, 4500) * np.sin(np.pi * times(0.07) / 0.07)
    return mix(
        seconds,
        (0.0, 0.9, clank(0.09, (1380, 2150, 3320), 0.018)),
        (0.035, 0.28, slide),
        (0.13, 0.22, slide[::-1]),
        # The forward stroke closes the breech and lands harder.
        (0.175, 1.0, clank(0.16, (940, 1720, 2680), 0.032)),
    )


def shell_insert():
    return mix(
        0.11,
        (0.0, 0.35, noise(0.03, 900, 5000) * envelope(0.03, 0.012, 0.006)),
        (0.022, 1.0, clank(0.085, (1150, 2480, 3900), 0.014)),
    )


def dry():
    return mix(
        0.07,
        (0.0, 1.0, clank(0.045, (2100, 3750), 0.007)),
        (0.018, 0.45, clank(0.045, (1500, 2900), 0.006)),
    )


# File name, builder, peak level, fade-out seconds.
SOUNDS = (
    ("shotgun_fire", fire, 0.92, 0.12),
    ("shotgun_broadside", broadside, 0.94, 0.35),
    ("shotgun_fuse", fuse, 0.7, 0.01),
    ("shotgun_pump", pump, 0.82, 0.03),
    ("shotgun_shell_insert", shell_insert, 0.72, 0.015),
    ("shotgun_dry", dry, 0.55, 0.01),
)


write_all(SOUNDS)
