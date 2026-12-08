"""Building blocks for the synthesised combat sounds (needs numpy).

Every layer is baked into one mono file, so the game plays a single voice per
event with no runtime effects. Godot imports the files as QOA.
"""

import wave
from pathlib import Path

import numpy as np

OUTPUT_DIR = Path(__file__).resolve().parents[2] / "assets" / "audio" / "combat"
# 32 kHz keeps everything up to 16 kHz and is 27 % smaller than 44.1 kHz.
SAMPLE_RATE = 32000

rng = np.random.default_rng()


def seed(value):
    """Makes each script reproduce the same files on every run."""
    rng.bit_generator.state = np.random.default_rng(value).bit_generator.state


def times(seconds):
    return np.arange(round(seconds * SAMPLE_RATE)) / SAMPLE_RATE


def noise(seconds, low_hz=20.0, high_hz=SAMPLE_RATE / 2):
    """White noise limited to a band, with soft band edges."""
    size = len(times(seconds))
    spectrum = np.fft.rfft(rng.standard_normal(size))
    hz = np.maximum(np.fft.rfftfreq(size, 1 / SAMPLE_RATE), 1.0)
    spectrum *= 1 / np.sqrt(1 + (low_hz / hz) ** 6)
    spectrum *= 1 / np.sqrt(1 + (hz / high_hz) ** 6)
    signal = np.fft.irfft(spectrum, size)
    return signal / np.max(np.abs(signal))


def envelope(seconds, decay_seconds, attack_seconds=0.001):
    t = times(seconds)
    return np.minimum(t / attack_seconds, 1.0) * np.exp(-t / decay_seconds)


def sweep(seconds, start_hz, end_hz, glide_seconds):
    """Sine whose pitch moves from start_hz towards end_hz."""
    hz = end_hz + (start_hz - end_hz) * np.exp(-times(seconds) / glide_seconds)
    return np.sin(2 * np.pi * np.cumsum(hz) / SAMPLE_RATE)


def mix(seconds, *layers):
    """Sums (start_seconds, gain, signal) layers into one buffer."""
    out = np.zeros(len(times(seconds)))
    for start, gain, signal in layers:
        first = round(start * SAMPLE_RATE)
        count = min(len(signal), len(out) - first)
        out[first : first + count] += gain * signal[:count]
    return out


def drive(signal, amount):
    """Soft saturation: louder and denser without hard clipping."""
    return np.tanh(amount * signal / np.max(np.abs(signal))) / np.tanh(amount)


def write(name, signal, peak, fade_seconds):
    signal = signal - np.mean(signal)
    fade = round(fade_seconds * SAMPLE_RATE)
    signal[-fade:] *= np.linspace(1.0, 0.0, fade)
    signal *= peak / np.max(np.abs(signal))
    with wave.open(str(OUTPUT_DIR / f"{name}.wav"), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(SAMPLE_RATE)
        out.writeframes(np.round(signal * 32767).astype("<i2").tobytes())


def write_all(sounds):
    """`sounds` rows are (file name, builder, peak level, fade-out seconds)."""
    for name, build, peak, fade_seconds in sounds:
        write(name, build(), peak, fade_seconds)
