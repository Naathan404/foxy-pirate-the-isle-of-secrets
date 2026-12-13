"""Moves the additive glow slots of Blubberbeard's eyes and spikes next to his other additive
effects, so the skeleton draws them as one batch instead of one per glow.

Usage:
    python tools/spine/group_glow_slots.py <skeleton.spine-json>

Each `*_eye_*_glow` and `*_spike_NN_glow` slot moves to just before its view's `*_fx_speed` slot,
which opens the trailing run of additive effects. Draw-order timelines are rewritten so every clip
still ends in the same order as before, with the glows in their new place. Running it twice
changes nothing.
"""

import json
import re
import sys

GLOW = re.compile(r"_(eye_\w+_glow|spike_\d+_glow)$")
ANCHOR = re.compile(r"^(p\d\w)_fx_speed$")


def place_glows(rest, glows):
    """`rest` with each view's glows set before that view's fx_speed slot."""
    result = list(rest)
    for view in sorted({n.split("_", 1)[0] for n in glows}):
        group = [n for n in glows if n.startswith(view + "_")]
        anchor = result.index(view + "_fx_speed")
        result[anchor:anchor] = group
    return result


def moved_order(names):
    return place_glows(
        [n for n in names if not GLOW.search(n)], [n for n in names if GLOW.search(n)]
    )


def decode(setup, offsets):
    """Spine's draw-order decoding: `offsets` is a list of (slot, offset)."""
    order = [None] * len(setup)
    unchanged = []
    index = 0
    for slot, offset in offsets:
        original = setup.index(slot)
        while index != original:
            unchanged.append(index)
            index += 1
        order[original + offset] = original
        index += 1
    while index < len(setup):
        unchanged.append(index)
        index += 1
    for i in range(len(setup) - 1, -1, -1):
        if order[i] is None:
            order[i] = unchanged.pop()
    return [setup[i] for i in order]


def encode(setup, target):
    """Offsets that make `decode` return `target`: the slots out of place, plus any that the
    decoding still puts in the wrong spot."""
    moved = {n for i, n in enumerate(target) if setup[i] != n}
    while True:
        offsets = [(n, target.index(n) - setup.index(n)) for n in setup if n in moved]
        decoded = decode(setup, offsets)
        wrong = [t for t, d in zip(target, decoded) if t != d]
        if not wrong:
            return [{"slot": n, "offset": o} for n, o in offsets]
        moved.add(wrong[0])


def main(path):
    with open(path, encoding="utf8") as source:
        skeleton = json.load(source)
    old = [s["name"] for s in skeleton["slots"]]
    new = moved_order(old)
    if new == old:
        print("already grouped")
        return
    by_name = {s["name"]: s for s in skeleton["slots"]}
    for animation in skeleton["animations"].values():
        for key in animation.get("drawOrder", []):
            offsets = [(o["slot"], o["offset"]) for o in key.get("offsets", [])]
            order = decode(old, offsets)
            glows = [n for n in order if GLOW.search(n)]
            rest = [n for n in order if not GLOW.search(n)]
            final = place_glows(rest, glows)
            key["offsets"] = encode(new, final)
            if not key["offsets"]:
                del key["offsets"]
    skeleton["slots"] = [by_name[n] for n in new]
    with open(path, "w", encoding="utf8", newline="") as target:
        json.dump(skeleton, target, separators=(",", ":"), ensure_ascii=False)
    print("moved %d glow slots" % sum(1 for n in old if GLOW.search(n)))


if __name__ == "__main__":
    main(sys.argv[1])
