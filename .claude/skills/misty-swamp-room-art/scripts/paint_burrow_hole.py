"""Paint the burrow hole of the Misty water-crossing puzzles, seen from above (flat Sprite3D).

A dark pit that falls away to black, a ragged ring of dug earth, roots across the lip, a few
pebbles, and the ink outline of the other Misty props. Run from the project root:
  python .claude/skills/misty-swamp-room-art/scripts/paint_burrow_hole.py
Writes assets/sprites/biomes/misty_swamp/props/misty_burrow_hole.png (RGBA, centred pivot) and
misty_bridge_post.png, the mooring post at each corner of a raising bridge (bottom-centre pivot).
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path("assets/sprites/biomes/misty_swamp/props/misty_burrow_hole.png")
SIZE, SS = 320, 3
INK = (29, 28, 24, 255)


def ragged(cx, cy, rx, ry, rng, amount, count=40):
	pts = []
	phase = rng.uniform(0, 6.28, 3)
	for i in range(count):
		t = i / count * 2 * math.pi
		r = 1 + amount * (0.5 * math.sin(3 * t + phase[0]) + 0.3 * math.sin(5 * t + phase[1])
			+ 0.2 * math.sin(9 * t + phase[2]))
		pts.append((cx + math.cos(t) * rx * r, cy + math.sin(t) * ry * r))
	return pts


def main():
	rng = np.random.default_rng(4242)
	w = SIZE * SS
	img = Image.new("RGBA", (w, w), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	c = w / 2
	s = lambda pts: [(x * SS, y * SS) for x, y in pts]
	# Dug earth ring with clods.
	ring = ragged(SIZE / 2, SIZE / 2, 138, 130, rng, 0.12)
	d.polygon(s(ring), fill=(96, 78, 54, 255))
	for _ in range(26):
		a = rng.uniform(0, 2 * math.pi)
		r = rng.uniform(98, 132)
		x, y = SIZE / 2 + math.cos(a) * r, SIZE / 2 + math.sin(a) * r
		k = rng.uniform(7, 14)
		d.polygon(s(ragged(x, y, k, k * 0.8, rng, 0.3, 10)), fill=(120, 98, 66, 255) if rng.random() < 0.6 else (78, 64, 46, 255))
	# Pit: concentric darkening to black.
	for i, (scale, col) in enumerate([(1.0, (62, 50, 36)), (0.84, (44, 36, 28)), (0.68, (28, 24, 20)),
			(0.5, (16, 14, 12)), (0.34, (6, 6, 6))]):
		d.polygon(s(ragged(SIZE / 2, SIZE / 2 + 4 * i, 96 * scale, 88 * scale, rng, 0.08)), fill=col + (255,))
	# Roots across the lip.
	for _ in range(5):
		a = rng.uniform(0, 2 * math.pi)
		x0, y0 = SIZE / 2 + math.cos(a) * 128, SIZE / 2 + math.sin(a) * 120
		x1, y1 = SIZE / 2 + math.cos(a + rng.uniform(-0.4, 0.4)) * 70, SIZE / 2 + math.sin(a + rng.uniform(-0.4, 0.4)) * 64
		mx, my = (x0 + x1) / 2 + rng.uniform(-12, 12), (y0 + y1) / 2 + rng.uniform(-12, 12)
		line = s([(x0, y0), (mx, my), (x1, y1)])
		d.line(line, fill=INK, width=11 * SS, joint="curve")
		d.line(line, fill=(112, 92, 64, 255), width=6 * SS, joint="curve")
	# Pebbles.
	for _ in range(9):
		a = rng.uniform(0, 2 * math.pi)
		r = rng.uniform(112, 140)
		x, y = SIZE / 2 + math.cos(a) * r, SIZE / 2 + math.sin(a) * r
		k = rng.uniform(6, 10)
		d.ellipse(s([(x - k, y - k * 0.75), (x + k, y + k * 0.75)]), fill=(150, 146, 124, 255), outline=INK, width=2 * SS)
	# Ink outline of the ring and of the pit lip.
	d.line(s(ring + ring[:1]), fill=INK, width=5 * SS, joint="curve")
	img = img.filter(ImageFilter.SMOOTH)
	img = img.resize((SIZE, SIZE), Image.LANCZOS)
	OUT.parent.mkdir(parents=True, exist_ok=True)
	img.save(OUT, optimize=True)
	print(f"{OUT} {SIZE}x{SIZE} {OUT.stat().st_size // 1024} KB")


def post():
	"""Weathered mooring post: tapered wood, cut top, rope lashing, wet dark foot."""
	w, h = 72, 200
	img = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
	d = ImageDraw.Draw(img)
	s = lambda pts: [(x * SS, y * SS) for x, y in pts]
	body = [(16, 22), (56, 18), (58, 196), (14, 196)]
	d.polygon(s(body), fill=(104, 84, 58, 255))
	d.polygon(s([(16, 22), (30, 20), (28, 196), (14, 196)]), fill=(84, 66, 46, 255))
	d.polygon(s([(44, 19), (56, 18), (58, 196), (48, 196)]), fill=(122, 100, 70, 255))
	for y in (60, 100, 150):
		d.line(s([(22, y), (24, y + 22)]), fill=(64, 50, 36, 255), width=2 * SS)
	d.polygon(s([(14, 150), (58, 150), (58, 196), (14, 196)]), fill=(52, 58, 44, 255))
	d.ellipse(s([(14, 10), (56, 28)]), fill=(140, 118, 84, 255), outline=INK, width=3 * SS)
	for y in (44, 54):
		d.line(s([(12, y), (60, y - 4)]), fill=(150, 132, 92, 255), width=5 * SS)
		d.line(s([(12, y + 3), (60, y - 1)]), fill=INK, width=1 * SS)
	d.line(s(body + body[:1]), fill=INK, width=4 * SS)
	img = img.resize((w, h), Image.LANCZOS)
	out = OUT.parent / "misty_bridge_post.png"
	img.save(out, optimize=True)
	print(f"{out} {w}x{h} {out.stat().st_size // 1024} KB")


if __name__ == "__main__":
	main()
	post()
