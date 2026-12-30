"""Deterministic Samba interface percussion. No audio samples are inputs."""
from argparse import ArgumentParser
from array import array
from io import BytesIO
from math import exp, pi, sin, sqrt, tanh
from pathlib import Path
from random import Random
import wave

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / '$Samba' / 'sounds'
# Frame count, target RMS, (onset seconds, main and secondary resonance),
# and loudness contour sampled at ten millisecond intervals.
CUES = {
    "arrange_hand": (3969, .538, [(0, 350, 742), (.078, 260, 561)],
                     [.74,.72,.67,.55,.49,.40,.25,.16,.83,.76,.69,.64,.54,.46,.38,.30,.23,.10]),
    "group_select": (1764, .589, [(0, 320, 505)],
                     [.71,.74,.67,.64,.58,.51,.47,.21]),
    "group_miss": (3308, .643, [(0, 190, 303), (.062, 171, 267)],
                   [.76,.76,.72,.67,.64,.57,.62,.74,.76,.68,.67,.58,.56,.48,.22]),
    "group_locked": (4410, .518, [(0, 350, 551), (.073, 440, 692)],
                     [.68,.69,.64,.59,.54,.50,.42,.58,.72,.66,.59,.57,.51,.46,.40,.36,.30,.27,.23,.10]),
    "group_unlocked": (3969, .531, [(0, 400, 629), (.069, 261, 413)],
                       [.68,.68,.63,.58,.53,.46,.42,.74,.68,.64,.56,.52,.49,.41,.36,.32,.28,.11]),
}


def interpolate(contour, seconds):
    position = max(0, seconds * 100 - .5)
    index = min(int(position), len(contour) - 1)
    next_value = contour[min(index + 1, len(contour) - 1)]
    return contour[index] + (position - index) * (next_value - contour[index])


def synthesize(length, target, contacts, contour, seed):
    rng = Random(seed)
    filtered = 0.0
    values = []
    part = 0
    for index in range(length):
        seconds = index / RATE
        if part + 1 < len(contacts) and seconds >= contacts[part + 1][0]:
            part += 1
            filtered = 0
        onset, fundamental, secondary = contacts[part]
        elapsed = seconds - onset
        filtered = .79 * filtered + .21 * rng.uniform(-1.0, 1.0)
        first = sin(2 * pi * fundamental * elapsed)
        second = sin(2 * pi * secondary * elapsed + .17)
        transient = .27 * filtered * exp(-elapsed / .011)
        resonant = first + .25 * second * exp(-elapsed / .11)
        attack = min(1, elapsed / .0017)
        release = min(1, (length - index - 1) / (RATE * .004))
        envelope = interpolate(contour, seconds)
        values.append((resonant + transient) * envelope * attack * release)

    # Calibrate the whole cue to the legacy RMS without hard clipping.
    low, high = 0.0, 12.0
    for _ in range(26):
        gain = (low + high) * .5
        adjusted = [.965 * tanh(sample * gain) for sample in values]
        rms = sqrt(sum(sample * sample for sample in adjusted) / length)
        if rms < target:
            low = gain
        else:
            high = gain
    pcm = array("h")
    for sample in adjusted:
        value = round(sample * 32767)
        pcm.extend((value, value))
    return pcm


def wav_bytes(samples):
    buffer = BytesIO()
    with wave.open(buffer, "wb") as output:
        output.setparams((2, 2, RATE, 0, "NONE", "not compressed"))
        output.writeframes(samples.tobytes())
    return buffer.getvalue()


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--generate", action="store_true", help="replace the seven generated interface WAVs")
    options = parser.parse_args()
    cues = {
        name: wav_bytes(synthesize(*settings, seed))
        for seed, (name, settings) in enumerate(CUES.items(), 173)
    }
    for alias, cue in {"pc_meld_on": "group_locked", "pc_meld_off": "group_unlocked"}.items():
        cues[alias] = cues[cue]
    for name, expected in cues.items():
        path = OUT / (name + ".wav")
        if options.generate:
            path.write_bytes(expected)
        elif path.read_bytes() != expected:
            raise SystemExit(f"Generated WAV differs from shipped file: {name}")
    print("PASS five reproducible interface cues and both PC Meld aliases")


if __name__ == "__main__":
    main()
