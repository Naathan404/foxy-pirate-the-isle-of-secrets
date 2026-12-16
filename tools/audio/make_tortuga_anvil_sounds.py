"""Synthesises Tortuga's soft anvil taps into assets/audio/world (needs numpy).

    python tools/audio/make_tortuga_anvil_sounds.py

The taps repeat every forge loop, so they are short, dull and free of the high
ringing partials that make a repeated metal hit tiring.
"""

import numpy as np
import sfx_synth
from sfx_synth import envelope, mix, noise, seed, sweep, times, write_all

SECONDS = 0.22

sfx_synth.OUTPUT_DIR = sfx_synth.OUTPUT_DIR.parent / "world"
seed(1216)


def tap(body_hz, ring_hz):
    """A padded hammer on warm iron: a low thud with a faint, brief ring."""
    ring = np.sin(2 * np.pi * ring_hz * times(SECONDS)) * envelope(SECONDS, 0.035, 0.003)
    return mix(
        SECONDS,
        (0.0, 0.9, sweep(SECONDS, body_hz * 1.6, body_hz, 0.012) * envelope(SECONDS, 0.04, 0.003)),
        (0.0, 0.22, ring),
        (0.0, 0.3, noise(SECONDS, 200, 1800) * envelope(SECONDS, 0.012, 0.002)),
    )


write_all(
    [
        ("tortuga_anvil_1", lambda: tap(190, 830), 0.5, 0.04),
        ("tortuga_anvil_2", lambda: tap(175, 760), 0.5, 0.04),
        ("tortuga_anvil_3", lambda: tap(205, 900), 0.5, 0.04),
    ]
)
