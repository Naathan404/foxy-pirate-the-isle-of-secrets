"""Bake enemy deaths, a flintlock shot and a bone-collapse recovery cue.

Run from the repository root: python tools/audio/make_enemy_sounds.py
Uses only synthesized layers; mono 32 kHz PCM sources, imported as QOA.
"""

from pathlib import Path

import numpy as np

import sfx_synth as s


def knock(seconds, frequency, decay):
    t = s.times(seconds)
    return sum(
        np.sin(2 * np.pi * frequency * ratio * t) / (index + 1)
        for index, ratio in enumerate((1.0, 1.47, 2.19, 3.12))
    ) * s.envelope(seconds, decay)


def debris(seconds, frequency, count, decay):
    return s.mix(seconds, *[
        (0.025 + index * 0.047, 1 / (1 + index * 0.24),
         knock(0.16, frequency * s.rng.uniform(0.75, 1.3), decay))
        for index in range(count)
    ])


def shell_death():
    return s.mix(0.55,
                 (0, 0.8, s.noise(0.22, 500, 6500) * s.envelope(0.22, 0.035)),
                 (0, 0.6, s.sweep(0.3, 210, 65, 0.04) * s.envelope(0.3, 0.07)),
                 (0.09, 0.6, debris(0.42, 970, 6, 0.025)))


def hermit_death():
    return s.mix(0.65,
                 (0, 0.8, shell_death()),
                 (0.04, 0.7, knock(0.5, 165, 0.11)),
                 (0.16, 0.5, debris(0.45, 420, 7, 0.035)))


def barrel_death():
    return s.mix(0.6,
                 (0, 0.8, s.noise(0.28, 180, 4500) * s.envelope(0.28, 0.055)),
                 (0, 0.8, knock(0.25, 135, 0.045)),
                 (0.07, 0.6, debris(0.5, 380, 8, 0.023)))


def coral_death():
    return s.mix(0.7,
                 (0, 0.6, knock(0.24, 240, 0.045)),
                 (0, 0.8, debris(0.65, 1250, 10, 0.035)),
                 (0.08, 0.25, s.noise(0.5, 800, 4800) * s.envelope(0.5, 0.12)))


def mushroom_death():
    return s.mix(0.52,
                 (0, 0.8, s.sweep(0.22, 320, 55, 0.045) * s.envelope(0.22, 0.05)),
                 (0, 0.6, s.noise(0.45, 150, 2400) * s.envelope(0.45, 0.09)),
                 (0.1, 0.3, debris(0.36, 550, 5, 0.018)))


def vine_death():
    return s.mix(0.6,
                 (0, 0.85, s.noise(0.32, 500, 5300) * s.envelope(0.32, 0.07)),
                 (0.03, 0.4, debris(0.5, 700, 7, 0.018)),
                 (0.12, 0.5, s.sweep(0.4, 180, 45, 0.08) * s.envelope(0.4, 0.08)))


def firefly_death():
    t = s.times(0.42)
    fizz = s.noise(0.42, 1400, 7500) * s.envelope(0.42, 0.075)
    chirp = s.sweep(0.42, 1800, 220, 0.09) * s.envelope(0.42, 0.07)
    return fizz + chirp * (0.5 + 0.5 * np.sin(2 * np.pi * 65 * t))


def coral_gunshot():
    return s.drive(s.mix(0.4,
                         (0, 0.65, knock(0.045, 2200, 0.006)),
                         (0.006, 1, s.noise(0.19, 180, 8500) * s.envelope(0.19, 0.026)),
                         (0.006, 0.85, s.sweep(0.25, 190, 48, 0.025)
                          * s.envelope(0.25, 0.055)),
                         (0.06, 0.22, s.noise(0.3, 300, 3400) * s.envelope(0.3, 0.07))),
                   1.5)


def coral_sleep():
    # Settling clacks follow the 0.75-second curl, without the final-death impact.
    return s.mix(0.82,
                 (0, 0.6, debris(0.72, 1050, 12, 0.028)),
                 (0.12, 0.2, s.noise(0.65, 500, 3000) * s.envelope(0.65, 0.18)))


if __name__ == "__main__":
    s.OUTPUT_DIR = Path(__file__).resolve().parents[2] / "assets/audio/enemies"
    s.seed(20261215)
    s.write_all([
        ("crab_death", shell_death, 0.8, 0.025),
        ("hermit_death", hermit_death, 0.8, 0.025),
        ("barrel_death", barrel_death, 0.8, 0.025),
        ("coral_death", coral_death, 0.8, 0.025),
        ("mushroom_death", mushroom_death, 0.8, 0.025),
        ("vine_death", vine_death, 0.8, 0.025),
        ("firefly_death", firefly_death, 0.75, 0.025),
        ("coral_gunshot", coral_gunshot, 0.85, 0.02),
        ("coral_sleep", coral_sleep, 0.7, 0.04),
    ])
