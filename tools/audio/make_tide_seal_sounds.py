"""Synthesises the Tide Seal pillar and camp sounds into assets/audio/world (needs numpy).

    python tools/audio/make_tide_seal_sounds.py

The rise and sink last as long as the pillar takes to move (RISE_SECONDS and
VANISH_SECONDS in tide_seal_reveal.gd).
"""

import numpy as np
import sfx_synth
from sfx_synth import drive, envelope, mix, noise, seed, sweep, times, write_all

RISE_SECONDS = 2.6
SINK_SECONDS = 1.9
WAYSTONE_SECONDS = 1.4
FIRE_SECONDS = 1.1

sfx_synth.OUTPUT_DIR = sfx_synth.OUTPUT_DIR.parent / "world"
seed(2408)


def swell(seconds, attack, release):
    """Fades in over `attack` and out over the last `release` seconds."""
    t = times(seconds)
    return np.minimum(t / attack, 1.0) * np.clip((seconds - t) / release, 0.0, 1.0)


def chime(seconds, hz, decay):
    """A soft glassy note: a sine with one quiet octave."""
    t = times(seconds)
    tone = np.sin(2 * np.pi * hz * t) + 0.25 * np.sin(2 * np.pi * hz * 2.01 * t)
    return tone * envelope(seconds, decay, 0.008)


def grind(seconds):
    """Heavy stone dragging on stone: low noise broken into uneven pulses."""
    t = times(seconds)
    judder = 0.65 + 0.35 * np.sin(2 * np.pi * 11 * t + 2.5 * np.sin(2 * np.pi * 3.1 * t))
    return drive(noise(seconds, 40, 320) * judder, 1.8)


def rise():
    body = swell(RISE_SECONDS, 0.25, 0.5)
    water = noise(RISE_SECONDS, 500, 3500) * swell(RISE_SECONDS, 0.6, 1.2)
    return mix(
        RISE_SECONDS,
        (0.0, 0.9, grind(RISE_SECONDS) * body),
        (0.0, 0.5, sweep(RISE_SECONDS, 38, 62, 1.0) * body),
        (0.0, 0.22, water),
        # The seal answers once the stone is nearly up.
        (1.75, 0.3, chime(0.8, 523.25, 0.35)),
        (1.9, 0.24, chime(0.7, 783.99, 0.3)),
    )


def sink():
    body = swell(SINK_SECONDS, 0.1, 0.6)
    water = noise(SINK_SECONDS, 300, 2200) * swell(SINK_SECONDS, 0.9, 0.5)
    return mix(
        SINK_SECONDS,
        (0.0, 0.8, grind(SINK_SECONDS) * body),
        (0.0, 0.5, sweep(SINK_SECONDS, 70, 34, 0.8) * body),
        (0.2, 0.3, water),
        (0.0, 0.2, chime(0.7, 392.0, 0.3)),
    )


def waystone_vanish():
    """A rising shimmer: the stone is drawn up into its column of light."""
    air = noise(WAYSTONE_SECONDS, 1500, 7000) * swell(WAYSTONE_SECONDS, 0.8, 0.45)
    notes = [(0.0, 440.0), (0.18, 587.33), (0.36, 739.99), (0.54, 987.77)]
    return mix(
        WAYSTONE_SECONDS,
        (0.0, 0.18, air),
        (0.0, 0.28, sweep(WAYSTONE_SECONDS, 220, 880, 0.7) * swell(WAYSTONE_SECONDS, 0.5, 0.6)),
        *[(start, 0.3, chime(0.8, hz, 0.28)) for start, hz in notes],
    )


def fire_out():
    """A short hiss with a few last crackles."""
    hiss = noise(FIRE_SECONDS, 1800, 6000) * envelope(FIRE_SECONDS, 0.3, 0.03)
    puff = noise(FIRE_SECONDS, 60, 500) * envelope(FIRE_SECONDS, 0.16, 0.02)
    crackle = noise(0.03, 900, 5000) * envelope(0.03, 0.006)
    return mix(
        FIRE_SECONDS,
        (0.0, 0.5, hiss),
        (0.0, 0.7, puff),
        (0.16, 0.45, crackle),
        (0.37, 0.3, crackle),
        (0.64, 0.2, crackle),
    )


write_all(
    [
        ("tide_seal_rise", rise, 0.8, 0.2),
        ("tide_seal_sink", sink, 0.75, 0.2),
        ("camp_waystone_vanish", waystone_vanish, 0.6, 0.15),
        ("camp_fire_out", fire_out, 0.6, 0.12),
    ]
)
