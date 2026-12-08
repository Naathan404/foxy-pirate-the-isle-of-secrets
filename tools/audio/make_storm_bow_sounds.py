"""Synthesises the Storm Bow sounds into assets/audio/combat (needs numpy).

Built from filtered noise and very short wood resonances only. Held or gliding
tones read as a cartoon "boing", so there are none.

    python tools/audio/make_storm_bow_sounds.py
"""

import numpy as np
from sfx_synth import SAMPLE_RATE, drive, envelope, mix, noise, seed, times, write_all


def knock(seconds, modes):
    """A struck body: a tiny burst of noise ringing `(hz, decay_seconds, gain)` modes."""
    burst = noise(0.004, 80, 9000) * envelope(0.004, 0.0012, 0.0003)
    t = times(seconds)
    body = sum(gain * np.sin(2 * np.pi * hz * t) * np.exp(-t / decay) for hz, decay, gain in modes)
    ringing = np.convolve(burst, body)[: len(t)]
    return ringing / np.max(np.abs(ringing))


def air(seconds, low_hz, high_hz, peak_seconds):
    """Air parting around an arrow: noise that swells and passes."""
    t = times(seconds)
    swell = (t / peak_seconds) * np.exp(1 - t / peak_seconds)
    return noise(seconds, low_hz, high_hz) * swell


def release(body_gain=0.45, air_gain=0.8, weight=1.0):
    seconds = round(0.2 * weight, 3)
    limbs = (
        (150 / weight, 0.026 * weight, 1.0),
        (330 / weight, 0.017 * weight, 0.7),
        (610 / weight, 0.010, 0.45),
        (1040, 0.006, 0.25),
    )
    return mix(
        seconds,
        # The string stopping against the limbs.
        (0.0, body_gain, knock(seconds, limbs)),
        (0.0, 0.5, noise(0.03, 1200, 4800) * envelope(0.03, 0.005)),
        # The arrow leaving.
        (0.006, air_gain, air(seconds - 0.006, 800, 3600, 0.032)),
    )


def hit():
    seconds = 0.2
    return drive(
        mix(
            seconds,
            (0.0, 1.0, knock(seconds, ((180, 0.022, 0.6), (360, 0.018, 1.0), (640, 0.01, 0.7)))),
            (0.0, 0.9, noise(seconds, 240, 1400) * envelope(seconds, 0.022)),
            (0.0, 0.3, noise(0.02, 2000, 6000) * envelope(0.02, 0.003)),
        ),
        1.6,
    )


def charge_tick():
    """The limbs creaking as they bend. Played at 1.3x to 1.9x, so authored low."""
    seconds = 0.09
    creak = ((390, 0.006, 1.0), (760, 0.004, 0.5))
    return mix(
        seconds,
        (0.0, 0.55, knock(0.04, creak)),
        (0.016, 0.75, knock(0.04, creak)),
        (0.036, 1.0, knock(0.05, creak)),
        (0.0, 0.18, noise(seconds, 500, 2200) * envelope(seconds, 0.03, 0.008)),
    )


def volley():
    """Stormstring: several strings loosed together, wind, then distant thunder."""
    seconds = 1.1
    strings = [
        (start, gain, release(0.9, 0.2, weight))
        for start, gain, weight in ((0.0, 1.0, 1.25), (0.018, 0.7, 1.0), (0.037, 0.55, 1.1))
    ]
    arrows = [(0.02 + 0.03 * n, 0.4 - 0.045 * n, air(0.34, 700, 4200, 0.05)) for n in range(5)]
    return drive(
        mix(
            seconds,
            *strings,
            *arrows,
            (0.012, 0.35, noise(0.3, 350, 2800) * envelope(0.3, 0.045, 0.006)),
            (0.03, 0.8, noise(1.05, 45, 300) * envelope(1.05, 0.27, 0.045)),
            (0.14, 0.3, noise(0.9, 60, 520) * envelope(0.9, 0.2, 0.09)),
        ),
        1.7,
    )


# File name, builder, peak level, fade-out seconds.
SOUNDS = (
    ("storm_bow_release", release, 0.8, 0.05),
    ("storm_bow_hit", hit, 0.85, 0.04),
    ("storm_bow_charge_tick", charge_tick, 0.7, 0.015),
    ("bow_skill", volley, 0.9, 0.3),
)

if __name__ == "__main__":
    seed(2606)
    assert SAMPLE_RATE == 32000
    write_all(SOUNDS)
