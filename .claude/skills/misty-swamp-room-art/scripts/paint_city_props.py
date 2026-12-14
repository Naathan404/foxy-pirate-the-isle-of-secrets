"""Paint the "forgotten city" prop kit of the western Misty Swamp: ruined stone walls, columns,
a stilt house, a well, garden beds, abandoned camps, a workbench of bottles, a cradle and toys.

Every prop is drawn as ink-outlined painted shapes (the look of the existing swamp props: bold
dark outline, soft light from the upper left, brushy texture, moss), supersampled and reduced.

Run from the project root:
  python .claude/skills/misty-swamp-room-art/scripts/paint_city_props.py [--sheet]

Writes assets/sprites/biomes/misty_swamp/props/city/misty_city_<name>.png (RGBA, transparent,
trimmed to the art with a small margin, bottom centre = ground contact) and prints each size.
Pieces a room repeats often also get a `_b` look: another seed, mirrored.
--sheet also saves output/misty_swamp_room_art/city_props_sheet.png on light and dark backdrops
(review only, not for the game).
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

OUT = Path("assets/sprites/biomes/misty_swamp/props/city")
SHEET = Path("output/misty_swamp_room_art/city_props_sheet.png")
SS = 2  # supersample
INK = (29, 28, 24)
INK_WIDTH = 6  # final pixels on a 512 px prop
MARGIN = 6

C = {
	"stone": (150, 146, 124), "stone_light": (178, 173, 146), "stone_dark": (96, 95, 80),
	"stone_deep": (70, 70, 60), "mortar": (58, 60, 50),
	"moss": (104, 122, 60), "moss_light": (140, 156, 78), "moss_dark": (70, 86, 44),
	"wood": (118, 88, 58), "wood_light": (150, 114, 74), "wood_dark": (80, 58, 40),
	"wood_rot": (92, 84, 64),
	"thatch": (140, 118, 74), "thatch_dark": (100, 82, 50),
	"cloth": (136, 112, 86), "cloth_dark": (96, 76, 58), "cloth_red": (128, 74, 64),
	"clay": (156, 100, 68), "clay_dark": (110, 66, 44), "glass": (110, 168, 150),
	"glass_amber": (190, 140, 70), "glass_violet": (130, 110, 150), "paper": (196, 184, 150),
	"iron": (74, 74, 70), "rope": (170, 146, 100), "water": (40, 70, 70),
}


class Canvas:
	"""RGBA canvas drawn at SS x scale; shapes are painted in order, back to front."""

	def __init__(self, width, height, seed):
		self.w, self.h = width * SS, height * SS
		self.img = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
		self.rng = np.random.default_rng(seed)

	def p(self, points):
		return [(x * SS, y * SS) for x, y in points]

	def _mask(self, points):
		mask = Image.new("L", (self.w, self.h), 0)
		ImageDraw.Draw(mask).polygon(self.p(points), fill=255)
		return mask

	def _texture(self, base, mask, light=0.22, grain=0.16, strokes=260, stroke_angle=None,
			stroke_len=(6, 16)):
		"""Base colour lit from the upper left, with soft noise and short brush strokes."""
		box = mask.getbbox()
		if box is None:
			return None
		x0, y0, x1, y1 = box
		w, h = x1 - x0, y1 - y0
		yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
		ramp = 1.0 + light * (0.55 - (xx / max(w, 1)) * 0.45 - (yy / max(h, 1)) * 0.55)
		small = self.rng.random((max(2, h // (14 * SS)), max(2, w // (14 * SS)))).astype(np.float32)
		noise = np.asarray(Image.fromarray(small, "F").resize((w, h), Image.BICUBIC))
		ramp *= 1.0 + (noise - 0.5) * grain
		rgb = np.clip(np.array(base, np.float32)[None, None, :] * ramp[..., None], 0, 255)
		tile = Image.fromarray(rgb.astype(np.uint8), "RGB").convert("RGBA")
		draw = ImageDraw.Draw(tile)
		for _ in range(int(strokes * w * h / (200 * 200 * SS * SS)) + 1):
			sx, sy = self.rng.uniform(0, w), self.rng.uniform(0, h)
			angle = stroke_angle if stroke_angle is not None else self.rng.uniform(0, math.pi)
			angle += self.rng.normal(0, 0.18)
			length = self.rng.uniform(*stroke_len) * SS
			shade = self.rng.choice([-1, 1]) * self.rng.uniform(10, 24)
			colour = tuple(int(np.clip(c + shade, 0, 255)) for c in base) + (150,)
			draw.line([(sx, sy), (sx + math.cos(angle) * length, sy + math.sin(angle) * length)],
				fill=colour, width=int(self.rng.integers(2, 4)) * SS)
		full = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
		full.paste(tile, (x0, y0))
		return full

	def shape(self, points, base, outline=True, width=INK_WIDTH, **texture):
		mask = self._mask(points)
		fill = self._texture(base, mask, **texture)
		if fill is None:
			return
		self.img.paste(fill, (0, 0), mask)
		if outline:
			self.outline(points, width)

	def outline(self, points, width=INK_WIDTH, closed=True):
		pts = self.p(points)
		if closed:
			pts = pts + [pts[0]]
		ImageDraw.Draw(self.img).line(pts, fill=INK + (255,), width=int(width * SS), joint="curve")
		r = width * SS / 2
		draw = ImageDraw.Draw(self.img)
		for x, y in pts:
			draw.ellipse([x - r, y - r, x + r, y + r], fill=INK + (255,))

	def line(self, points, colour=INK, width=3):
		ImageDraw.Draw(self.img).line(self.p(points), fill=tuple(colour) + (255,),
			width=int(width * SS), joint="curve")

	def ellipse(self, box, base, outline=True, width=INK_WIDTH, **texture):
		x0, y0, x1, y1 = box
		points = [((x0 + x1) / 2 + math.cos(t) * (x1 - x0) / 2,
			(y0 + y1) / 2 + math.sin(t) * (y1 - y0) / 2)
			for t in np.linspace(0, 2 * math.pi, 48, endpoint=False)]
		self.shape(points, base, outline, width, **texture)

	def shade_band(self, points, colour, alpha=110):
		"""Flat translucent shadow/highlight inside the art (no outline)."""
		layer = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
		ImageDraw.Draw(layer).polygon(self.p(points), fill=tuple(colour) + (alpha,))
		clipped = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
		clipped.paste(layer, (0, 0), ImageChops.multiply(layer.split()[3], self.img.split()[3]))
		self.img = Image.alpha_composite(self.img, clipped)

	def moss(self, x0, x1, y, depth=14, drips=3, thick=1.0):
		"""A cushion of moss along an edge from x0 to x1 at height y, with a few drips."""
		rng = self.rng
		top, bottom = [], []
		steps = max(6, int((x1 - x0) / 9))
		for i in range(steps + 1):
			x = x0 + (x1 - x0) * i / steps
			top.append((x, y - rng.uniform(2, 7) * thick))
		drip_at = set(rng.choice(range(1, steps), size=min(drips, steps - 1), replace=False)) if steps > 2 else set()
		for i in range(steps, -1, -1):
			x = x0 + (x1 - x0) * i / steps
			down = depth * thick * (rng.uniform(0.55, 1.0) if i not in drip_at else rng.uniform(1.8, 2.6))
			bottom.append((x + rng.uniform(-2, 2), y + down))
		points = top + bottom
		self.shape(points, C["moss"], width=4, light=0.3, strokes=200, stroke_angle=math.pi / 2,
			stroke_len=(3, 7))
		for _ in range(max(2, steps // 2)):
			cx = rng.uniform(x0 + 4, x1 - 4)
			self.line([(cx - 4, y - 1), (cx + 3, y - 3)], C["moss_light"], 2.2)

	def vine(self, start, length, sway=10, leaves=6):
		rng = self.rng
		x, y = start
		pts = [(x, y)]
		for i in range(1, 12):
			pts.append((x + math.sin(i * 0.9 + rng.uniform(0, 1)) * sway, y + length * i / 11))
		self.line(pts, INK, 4.5)
		self.line(pts, C["moss_dark"], 2.2)
		for i in range(leaves):
			px, py = pts[int(rng.integers(2, len(pts)))]
			side = rng.choice([-1, 1])
			leaf = [(px, py), (px + side * 9, py - 4), (px + side * 13, py + 2), (px + side * 6, py + 5)]
			self.shape(leaf, C["moss_light"], width=2, light=0.1, strokes=0)

	def cracks(self, x, y, length, count=2):
		rng = self.rng
		for _ in range(count):
			pts = [(x, y)]
			angle = rng.uniform(0.9, 2.2)
			for _ in range(4):
				angle += rng.normal(0, 0.45)
				x2 = pts[-1][0] + math.cos(angle) * length / 4
				y2 = pts[-1][1] + math.sin(angle) * length / 4
				pts.append((x2, y2))
			self.line(pts, INK, 2.2)

	def finish(self, name, shadow=True):
		img = self.img
		if shadow:
			# Thin dark rim outside the outline so the prop separates from dark ground.
			alpha = img.split()[3].filter(ImageFilter.MaxFilter(3))
			rim = Image.new("RGBA", img.size, INK + (0,))
			rim.putalpha(alpha.point(lambda a: 255 if a > 40 else 0))
			img = Image.alpha_composite(rim, img)
		img = img.resize((self.w // SS, self.h // SS), Image.LANCZOS)
		box = img.split()[3].point(lambda a: 255 if a > 8 else 0).getbbox()
		x0, y0, x1, y1 = box
		# Keep the bottom centre of the canvas as the ground point: trim symmetrically in x.
		cx = img.width / 2
		half = max(cx - x0, x1 - cx) + MARGIN
		left, right = int(max(0, cx - half)), int(min(img.width, cx + half))
		img = img.crop((left, max(0, y0 - MARGIN), right, img.height))
		OUT.mkdir(parents=True, exist_ok=True)
		path = OUT / f"misty_city_{name}.png"
		img.save(path, optimize=True)
		print(f"{path} {img.width}x{img.height} {path.stat().st_size // 1024} KB")
		return img


# --- Stone -----------------------------------------------------------------------------------
def stone_blocks(cv, x0, x1, y_top_fn, y_bottom, row_h=26, jag=None):
	"""Coursed stone blocks between x0..x1 from y_bottom up to the (broken) top line."""
	rng = cv.rng
	y = y_bottom
	row = 0
	while True:
		y_next = y - row_h * rng.uniform(0.85, 1.1)
		offset = (row % 2) * rng.uniform(14, 26)
		x = x0 - offset
		while x < x1:
			w = rng.uniform(34, 58)
			bx0, bx1 = max(x, x0), min(x + w, x1)
			top_here = max(y_top_fn(bx0), y_top_fn(bx1), y_top_fn((bx0 + bx1) / 2))
			if bx1 - bx0 > 8 and y_next > top_here - 2:
				pad = 2.2
				tone = C["stone"] if rng.random() < 0.6 else (
					C["stone_light"] if rng.random() < 0.5 else C["stone_dark"])
				pts = [(bx0 + pad + rng.uniform(-1, 1), y_next + pad + rng.uniform(-1.5, 1.5)),
					(bx1 - pad + rng.uniform(-1, 1), y_next + pad + rng.uniform(-1.5, 1.5)),
					(bx1 - pad + rng.uniform(-1, 1), y - pad), (bx0 + pad + rng.uniform(-1, 1), y - pad)]
				cv.shape(pts, tone, width=3, light=0.35, grain=0.25, strokes=120, stroke_len=(3, 9))
			x += w
		y = y_next
		row += 1
		if y < min(y_top_fn(x0), y_top_fn(x1)) - row_h * 2 or y < 0:
			break


def broken_top(x0, x1, base_y, rng, drop=60, teeth=5):
	"""A jagged ruined top line as a function of x."""
	xs = np.linspace(x0, x1, teeth * 2 + 1)
	ys = [base_y + rng.uniform(0, drop) * (0.4 if i % 2 else 1.0) for i in range(len(xs))]
	ys[0] = base_y + drop * rng.uniform(0.3, 1.0)
	return lambda x: float(np.interp(x, xs, ys)), list(zip(xs, ys))


def wall(name, seed, width=300, height=260, window=False):
	W, H = width + 120, height + 120
	cv = Canvas(W, H, seed)
	rng = cv.rng
	x0, x1 = 60, 60 + width
	bottom = H - 30
	top_fn, top_pts = broken_top(x0, x1, bottom - height, rng, drop=height * 0.45)
	silhouette = [(x0, bottom)] + top_pts + [(x1, bottom)]
	cv.shape(silhouette, C["mortar"], light=0.1, strokes=40)
	stone_blocks(cv, x0, x1, top_fn, bottom)
	if window:
		wx, wy = (x0 + x1) / 2 + rng.uniform(-30, 30), bottom - height * 0.55
		hole = [(wx - 30, wy + 34), (wx - 30, wy - 18), (wx - 18, wy - 36), (wx + 18, wy - 36),
			(wx + 30, wy - 18), (wx + 30, wy + 34)]
		cv.shape(hole, (34, 38, 32), light=0.05, strokes=10)
		cv.shape([(wx - 38, wy + 34), (wx + 38, wy + 34), (wx + 36, wy + 44), (wx - 36, wy + 44)],
			C["stone_light"], width=4)
	# Clip the blocks back into the broken silhouette and redraw its outline.
	mask = cv._mask(silhouette)
	cv.img.putalpha(ImageChops.multiply(cv.img.split()[3], mask))
	cv.outline(silhouette)
	cv.shade_band([(x0, bottom - 40), (x1, bottom - 40), (x1, bottom), (x0, bottom)], C["mortar"], 90)
	for _ in range(3):
		cv.cracks(rng.uniform(x0 + 30, x1 - 30), rng.uniform(bottom - height * 0.7, bottom - 40), 50)
	# Moss along the highest stretches of the broken top, vines down the face.
	for a, b in zip(top_pts[:-1], top_pts[1:]):
		if rng.random() < 0.65:
			cv.moss(a[0], b[0], (a[1] + b[1]) / 2 + 4, depth=12, drips=1)
	for _ in range(2):
		vx = rng.uniform(x0 + 20, x1 - 20)
		cv.vine((vx, top_fn(vx) + 6), rng.uniform(60, 130))
	# Rubble at the foot.
	for _ in range(5):
		rx, ry = rng.uniform(x0 - 30, x1 + 30), bottom + rng.uniform(-4, 10)
		r = rng.uniform(9, 18)
		cv.shape([(rx - r, ry), (rx - r * 0.6, ry - r * 0.8), (rx + r * 0.5, ry - r * 0.9), (rx + r, ry)],
			C["stone_dark"], width=3, light=0.3, strokes=20)
	return cv.finish(name)


def column(name, seed, height=330, broken=True):
	W, H = 220, height + 110
	cv = Canvas(W, H, seed)
	rng = cv.rng
	cx, bottom = W / 2, H - 28
	# Plinth.
	cv.shape([(cx - 70, bottom), (cx - 66, bottom - 30), (cx + 66, bottom - 30), (cx + 70, bottom)],
		C["stone_dark"], light=0.3)
	cv.shape([(cx - 58, bottom - 30), (cx - 54, bottom - 52), (cx + 54, bottom - 52), (cx + 58, bottom - 30)],
		C["stone"], light=0.3)
	top = bottom - height
	shaft_top = top + (rng.uniform(10, 40) if broken else 30)
	left = [(cx - 44, bottom - 52), (cx - 41, shaft_top + 20)]
	right = [(cx + 41, shaft_top + 26), (cx + 44, bottom - 52)]
	if broken:
		crown = [(cx - 41, shaft_top + 20), (cx - 20, shaft_top - 6), (cx - 4, shaft_top + 18),
			(cx + 14, shaft_top - 14), (cx + 30, shaft_top + 10), (cx + 41, shaft_top + 26)]
	else:
		crown = [(cx - 41, shaft_top + 20), (cx + 41, shaft_top + 26)]
	shaft = left + crown + right
	cv.shape(shaft, C["stone"], light=0.4, grain=0.2, strokes=160, stroke_angle=math.pi / 2)
	# Flutes.
	for fx in (-26, -9, 8, 25):
		cv.line([(cx + fx, bottom - 58), (cx + fx * 0.96, shaft_top + 34)], C["stone_dark"], 3)
	cv.shade_band([(cx + 18, bottom - 52), (cx + 44, bottom - 52), (cx + 41, shaft_top + 26),
		(cx + 18, shaft_top + 20)], C["stone_deep"], 80)
	cv.outline(shaft)
	# Drum joints.
	for jy in np.linspace(bottom - 52, shaft_top + 30, 4)[1:-1]:
		cv.line([(cx - 43, jy), (cx + 43, jy + 2)], INK, 3)
	cv.cracks(cx + rng.uniform(-20, 10), bottom - height * 0.5, 70, 2)
	if not broken:
		cv.shape([(cx - 60, shaft_top + 22), (cx - 52, shaft_top - 6), (cx + 52, shaft_top - 6),
			(cx + 60, shaft_top + 22)], C["stone_light"], light=0.3)
	cv.moss(cx - 42, cx + 30, shaft_top + 22, depth=16, drips=2)
	cv.moss(cx - 66, cx + 10, bottom - 30, depth=10, drips=1, thick=0.8)
	cv.vine((cx + 20, shaft_top + 30), height * 0.55, sway=8)
	return cv.finish(name)


def fallen_column(name, seed):
	W, H = 460, 200
	cv = Canvas(W, H, seed)
	rng = cv.rng
	bottom = H - 30
	for i, (x, length) in enumerate([(40, 150), (200, 120), (330, 90)]):
		y = bottom - rng.uniform(0, 8)
		r = 44 - i * 4
		body = [(x, y), (x, y - r * 1.6), (x + length, y - r * 1.6 - rng.uniform(-6, 6)), (x + length, y)]
		cv.shape(body, C["stone"], light=0.35, strokes=140, stroke_angle=0.0)
		cv.ellipse([x + length - 22, y - r * 1.6, x + length + 22, y + 2], C["stone_light"], light=0.25)
		for fy in np.linspace(y - r * 1.4, y - 10, 4):
			cv.line([(x + 6, fy), (x + length - 20, fy)], C["stone_dark"], 2.5)
		cv.moss(x + 6, x + length - 24, y - r * 1.6 + 2, depth=12, drips=1)
	return cv.finish(name)


def doorway(name, seed):
	W, H = 380, 430
	cv = Canvas(W, H, seed)
	rng = cv.rng
	bottom = H - 28
	cx = W / 2
	outer = [(cx - 140, bottom), (cx - 140, bottom - 250), (cx - 110, bottom - 330),
		(cx - 40, bottom - 372), (cx + 20, bottom - 368), (cx + 60, bottom - 340),
		(cx + 72, bottom - 300), (cx + 110, bottom - 292), (cx + 140, bottom - 230), (cx + 140, bottom)]
	cv.shape(outer, C["mortar"], light=0.1, strokes=30)
	top_fn = lambda x: float(np.interp(x, [p[0] for p in outer[1:-1]], [p[1] for p in outer[1:-1]]))
	stone_blocks(cv, cx - 140, cx + 140, top_fn, bottom, row_h=30)
	mask = cv._mask(outer)
	cv.img.putalpha(ImageChops.multiply(cv.img.split()[3], mask))
	cv.outline(outer)
	# The opening: a dark arched passage.
	door = [(cx - 52, bottom), (cx - 52, bottom - 170)] + [
		(cx + math.cos(t) * 52, bottom - 170 - math.sin(t) * 52)
		for t in np.linspace(math.pi, 0, 14)] + [(cx + 52, bottom - 170), (cx + 52, bottom)]
	cv.shape(door, (30, 34, 30), light=0.05, strokes=8)
	# Voussoirs around the arch.
	for t in np.linspace(math.pi, 0, 8):
		a, b = t - 0.11, t + 0.11
		pts = [(cx + math.cos(a) * 56, bottom - 170 - math.sin(a) * 56),
			(cx + math.cos(a) * 84, bottom - 170 - math.sin(a) * 84),
			(cx + math.cos(b) * 84, bottom - 170 - math.sin(b) * 84),
			(cx + math.cos(b) * 56, bottom - 170 - math.sin(b) * 56)]
		cv.shape(pts, C["stone_light"], width=3, light=0.3, strokes=30)
	cv.moss(cx - 140, cx - 40, bottom - 300, depth=16, drips=2)
	cv.moss(cx + 60, cx + 140, bottom - 260, depth=14, drips=1)
	cv.vine((cx - 100, bottom - 300), 170)
	cv.vine((cx + 104, bottom - 270), 120)
	return cv.finish(name)


def well(name, seed):
	"""The village well: a stone ring, a small shingled roof on two posts, a crank, rope and bucket."""
	W, H = 360, 420
	cv = Canvas(W, H, seed)
	cx, bottom = W / 2, H - 30
	ring_top = bottom - 95
	# Posts behind the ring.
	for sx in (-104, 104):
		plank(cv, (cx + sx, ring_top + 20), (cx + sx, bottom - 300), 20, C["wood_dark"])
	# Crank axle, rope and bucket.
	plank(cv, (cx - 112, bottom - 238), (cx + 112, bottom - 238), 12, C["wood"])
	cv.line([(cx + 112, bottom - 238), (cx + 132, bottom - 226), (cx + 132, bottom - 206)], INK, 5)
	cv.ellipse([cx - 30, bottom - 252, cx + 30, bottom - 224], C["rope"], width=3, strokes=30)
	cv.line([(cx, bottom - 228), (cx + 2, bottom - 150)], C["rope"], 3)
	cv.shape([(cx - 18, bottom - 150), (cx + 22, bottom - 150), (cx + 18, bottom - 118), (cx - 14, bottom - 118)],
		C["wood_dark"], width=4)
	cv.line([(cx - 18, bottom - 150), (cx + 2, bottom - 166), (cx + 22, bottom - 150)], INK, 3)
	# Roof: two shingled slopes, one corner broken.
	roof_l = [(cx - 150, bottom - 280), (cx, bottom - 360), (cx + 6, bottom - 330), (cx - 130, bottom - 262)]
	roof_r = [(cx, bottom - 360), (cx + 150, bottom - 284), (cx + 120, bottom - 270), (cx + 92, bottom - 288),
		(cx + 70, bottom - 268), (cx + 6, bottom - 330)]
	cv.shape(roof_l, C["wood_rot"], light=0.4, stroke_angle=-0.5, stroke_len=(10, 22))
	cv.shape(roof_r, C["wood"], light=0.3, stroke_angle=0.5, stroke_len=(10, 22))
	for k in range(1, 4):
		t = k / 4
		cv.line([(cx - 150 * (1 - t) + 0, bottom - 280 - 80 * t), (cx - 130 * (1 - t) + 6 * t, bottom - 262 - 68 * t)],
			C["wood_dark"], 2.5)
	cv.moss(cx - 120, cx - 10, bottom - 330, depth=12, drips=2, thick=0.8)
	# Stone ring: back lip, dark water, front body of coursed stone.
	cv.ellipse([cx - 120, ring_top - 35, cx + 120, ring_top + 35], C["stone_dark"], light=0.2)
	cv.ellipse([cx - 98, ring_top - 25, cx + 98, ring_top + 23], C["water"], light=0.1, strokes=20)
	body = [(cx - 120, ring_top)] + [(cx + __import__("math").cos(t) * 120, ring_top + __import__("math").sin(t) * 35)
		for t in np.linspace(math.pi, 0, 20)] + [(cx + 120, bottom - 20), (cx + 90, bottom - 4),
		(cx, bottom + 4), (cx - 90, bottom - 4), (cx - 120, bottom - 20)]
	cv.shape(body, C["mortar"], light=0.1)
	top_fn = lambda x: ring_top + 35 * math.sqrt(max(0, 1 - ((x - cx) / 120) ** 2))
	stone_blocks(cv, cx - 120, cx + 120, top_fn, bottom, row_h=24)
	mask = cv._mask(body)
	keep_above = Image.new("L", cv.img.size, 0)
	ImageDraw.Draw(keep_above).polygon(cv.p([(0, 0), (W, 0), (W, ring_top + 2), (0, ring_top + 2)]), fill=255)
	outside = ImageChops.invert(ImageChops.lighter(keep_above, Image.new("L", cv.img.size, 0)))
	# Blocks spill below the ring outline: clip them to the body.
	clip = ImageChops.lighter(mask, keep_above)
	cv.img.putalpha(ImageChops.multiply(cv.img.split()[3], ImageChops.lighter(clip, ImageChops.subtract(outside, outside))))
	cv.outline(body)
	cv.moss(cx - 118, cx - 20, ring_top + 3, depth=14, drips=2)
	cv.moss(cx + 40, cx + 116, ring_top + 9, depth=10, drips=1)
	cv.vine((cx - 104, bottom - 290), 150, sway=6, leaves=5)
	return cv.finish(name)


def stele(name, seed):
	"""A weathered standing stone with a worn carving: a spiral of leaves around an eye."""
	W, H = 230, 360
	cv = Canvas(W, H, seed)
	rng = cv.rng
	cx, bottom = W / 2, H - 28
	slab = [(cx - 62, bottom), (cx - 66, bottom - 200), (cx - 48, bottom - 262), (cx - 6, bottom - 290),
		(cx + 40, bottom - 270), (cx + 62, bottom - 214), (cx + 60, bottom)]
	cv.shape(slab, C["stone"], light=0.45, grain=0.3, strokes=220)
	cv.shade_band([(cx + 24, bottom), (cx + 60, bottom), (cx + 62, bottom - 214), (cx + 30, bottom - 240)],
		C["stone_deep"], 80)
	cv.outline(slab)
	ey = bottom - 170
	for t in np.linspace(0, 2 * math.pi, 7, endpoint=False):
		lx, ly = cx + math.cos(t) * 34, ey + math.sin(t) * 34
		cv.line([(cx + math.cos(t) * 16, ey + math.sin(t) * 16), (lx, ly)], C["stone_deep"], 4)
	cv.ellipse([cx - 20, ey - 11, cx + 20, ey + 11], C["stone_dark"], width=3, light=0.1, strokes=5)
	cv.ellipse([cx - 6, ey - 6, cx + 6, ey + 6], C["moss_dark"], width=2, strokes=0)
	for row in range(3):
		y = bottom - 100 + row * 22
		cv.line([(cx - 34, y), (cx - 10, y - 4), (cx + 6, y + 2), (cx + 32, y - 3)], C["stone_deep"], 3)
	cv.moss(cx - 48, cx + 38, bottom - 262, depth=18, drips=2)
	cv.moss(cx - 62, cx + 58, bottom - 8, depth=10, drips=0, thick=0.8)
	cv.cracks(cx + 26, bottom - 230, 80)
	return cv.finish(name)


# --- Wood and households ---------------------------------------------------------------------
def plank(cv, a, b, width, base=None):
	(x0, y0), (x1, y1) = a, b
	angle = math.atan2(y1 - y0, x1 - x0)
	nx, ny = -math.sin(angle) * width / 2, math.cos(angle) * width / 2
	pts = [(x0 + nx, y0 + ny), (x1 + nx, y1 + ny), (x1 - nx, y1 - ny), (x0 - nx, y0 - ny)]
	cv.shape(pts, base or C["wood"], width=4, light=0.3, strokes=120, stroke_angle=angle,
		stroke_len=(10, 26))


def stilt_house(name, seed):
	"""The wreck of a stilt house: posts in the mud, a sagging floor, a half-fallen roof frame."""
	W, H = 560, 520
	cv = Canvas(W, H, seed)
	rng = cv.rng
	bottom = H - 26
	floor_y = bottom - 120
	# Back posts and back wall planks.
	for x in (110, 280, 450):
		plank(cv, (x, bottom - 6), (x + rng.uniform(-4, 4), floor_y - 210), 22, C["wood_dark"])
	for i, x in enumerate(np.arange(120, 440, 34)):
		if rng.random() < 0.22:
			continue
		top = floor_y - rng.uniform(120, 200)
		plank(cv, (x, floor_y), (x + rng.uniform(-3, 3), top), 30,
			C["wood_rot"] if rng.random() < 0.5 else C["wood"])
	# Floor platform, sagging and broken on the right.
	deck = [(70, floor_y + 6), (80, floor_y - 18), (330, floor_y - 22), (372, floor_y - 6),
		(420, floor_y + 22), (440, floor_y + 40), (400, floor_y + 34), (340, floor_y + 14), (70, floor_y + 22)]
	cv.shape(deck, C["wood"], light=0.3, stroke_angle=0.05, stroke_len=(14, 30))
	for x in np.arange(100, 330, 30):
		cv.line([(x, floor_y - 18), (x + 2, floor_y + 18)], C["wood_dark"], 2.5)
	# Front posts.
	for x in (90, 250, 410):
		plank(cv, (x, bottom), (x + rng.uniform(-6, 6), floor_y + 4), 24)
	# Roof: one rafter still up, the other fallen; thatch hanging in tatters.
	plank(cv, (96, floor_y - 200), (290, floor_y - 330), 18, C["wood_dark"])
	plank(cv, (290, floor_y - 330), (470, floor_y - 150), 18, C["wood_dark"])
	thatch = [(110, floor_y - 196), (290, floor_y - 318), (330, floor_y - 286), (300, floor_y - 240),
		(250, floor_y - 214), (210, floor_y - 170), (176, floor_y - 182), (140, floor_y - 150),
		(118, floor_y - 168)]
	cv.shape(thatch, C["thatch"], light=0.3, strokes=420, stroke_angle=1.1, stroke_len=(10, 22))
	for _ in range(16):
		tx = rng.uniform(130, 300)
		ty = float(np.interp(tx, [110, 290], [floor_y - 196, floor_y - 318])) + rng.uniform(20, 80)
		cv.line([(tx, ty), (tx + rng.uniform(-4, 4), ty + rng.uniform(16, 34))], C["thatch_dark"], 2.5)
	# Moss and vines climbing out of the swamp.
	cv.moss(80, 330, floor_y - 18, depth=10, drips=3)
	for x in (90, 410):
		cv.vine((x, floor_y), 100, sway=6, leaves=4)
	cv.vine((300, floor_y - 300), 160, sway=12)
	return cv.finish(name)


def fence(name, seed):
	W, H = 420, 220
	cv = Canvas(W, H, seed)
	rng = cv.rng
	bottom = H - 26
	posts = np.linspace(40, 380, 7)
	plank(cv, (30, bottom - 90), (390, bottom - 84 + rng.uniform(-8, 8)), 14, C["wood_rot"])
	plank(cv, (30, bottom - 44), (250, bottom - 40), 14, C["wood_rot"])
	for i, x in enumerate(posts):
		lean = rng.uniform(-10, 10) if i not in (4,) else 34
		height = rng.uniform(110, 150) if i != 5 else 60
		top = bottom - height
		pts = [(x - 10, bottom), (x - 10 + lean, top + 12), (x + lean, top), (x + 10 + lean, top + 12),
			(x + 10, bottom)]
		cv.shape(pts, C["wood"], width=4, light=0.3, stroke_angle=-math.pi / 2)
	cv.vine((120, bottom - 90), 60, leaves=4)
	cv.vine((300, bottom - 88), 50, leaves=3)
	return cv.finish(name)


def herb_bed(name, seed):
	"""A raised garden bed gone wild: herbs and leaves spilling over rotten boards."""
	W, H = 420, 260
	cv = Canvas(W, H, seed)
	rng = cv.rng
	bottom = H - 24
	box = [(40, bottom), (36, bottom - 60), (384, bottom - 64), (380, bottom)]
	# Plants behind the front board.
	for _ in range(26):
		x = rng.uniform(56, 364)
		h = rng.uniform(50, 130)
		colour = C["moss_light"] if rng.random() < 0.5 else C["moss"]
		if rng.random() < 0.3:
			colour = (150, 132, 90)  # dried stalks
		stem_top = (x + rng.uniform(-14, 14), bottom - 60 - h)
		cv.line([(x, bottom - 50), stem_top], INK, 4)
		cv.line([(x, bottom - 50), stem_top], C["moss_dark"], 2)
		for k in range(int(rng.integers(3, 6))):
			t = rng.uniform(0.3, 1.0)
			lx = x + (stem_top[0] - x) * t
			ly = bottom - 50 + (stem_top[1] - bottom + 50) * t
			side = rng.choice([-1, 1])
			leaf = [(lx, ly), (lx + side * 16, ly - 9), (lx + side * 24, ly + 1), (lx + side * 10, ly + 7)]
			cv.shape(leaf, colour, width=2, light=0.2, strokes=0)
		if rng.random() < 0.25:
			cv.ellipse([stem_top[0] - 6, stem_top[1] - 6, stem_top[0] + 6, stem_top[1] + 6],
				(186, 160, 196) if rng.random() < 0.5 else (214, 190, 100), width=2, strokes=0)
	cv.shape(box, C["wood_rot"], light=0.3, stroke_angle=0.02, stroke_len=(14, 30))
	cv.line([(40, bottom - 32), (380, bottom - 30)], C["wood_dark"], 3)
	for x in (40, 210, 380):
		cv.shape([(x - 10, bottom + 2), (x - 9, bottom - 70), (x + 9, bottom - 70), (x + 10, bottom + 2)],
			C["wood_dark"], width=4)
	cv.moss(36, 200, bottom - 62, depth=9, drips=2, thick=0.8)
	return cv.finish(name)


def crates(name, seed):
	"""Abandoned luggage: crates, a barrel and a bound sea trunk."""
	W, H = 420, 300
	cv = Canvas(W, H, seed)
	rng = cv.rng
	bottom = H - 26

	def crate(x, y, s, tilt=0.0):
		pts = [(x, y), (x + s + tilt, y - 4), (x + s, y - s), (x - tilt, y - s - 2)]
		cv.shape(pts, C["wood"], light=0.35, stroke_angle=0.0, stroke_len=(10, 22))
		cv.line([(x + 6, y - 4), (x + s - 6, y - s + 4)], C["wood_dark"], 4)
		cv.line([(x + 6, y - s + 4), (x + s - 6, y - 6)], C["wood_dark"], 4)
		cv.outline(pts)

	crate(70, bottom - 4, 110)
	crate(100, bottom - 112, 84, tilt=6)
	# Barrel.
	bx, bw, bh = 220, 92, 130
	body = [(bx, bottom - 6)] + [(bx - 10 * math.sin(t), bottom - 6 - bh * t / math.pi)
		for t in np.linspace(0, math.pi, 10)] + [(bx + bw + 10 * math.sin(t), bottom - 6 - bh * (1 - t / math.pi))
		for t in np.linspace(0, math.pi, 10)]
	cv.shape(body, C["wood_light"], light=0.4, stroke_angle=math.pi / 2)
	for hy in (bottom - 30, bottom - 112):
		cv.line([(bx - 6, hy), (bx + bw + 6, hy)], C["iron"], 6)
	cv.ellipse([bx - 2, bottom - 6 - bh - 14, bx + bw + 2, bottom - 6 - bh + 14], C["wood_dark"], light=0.2)
	# Trunk.
	tx = 300
	trunk = [(tx, bottom), (tx, bottom - 64), (tx + 96, bottom - 64), (tx + 96, bottom)]
	cv.shape(trunk, C["cloth_red"], light=0.3, stroke_angle=0.0)
	cv.shape([(tx - 4, bottom - 64), (tx + 6, bottom - 92), (tx + 90, bottom - 92), (tx + 100, bottom - 64)],
		C["cloth_dark"], light=0.3)
	for sx in (tx + 22, tx + 74):
		cv.line([(sx, bottom - 90), (sx, bottom - 2)], C["iron"], 5)
	cv.shape([(tx + 40, bottom - 70), (tx + 56, bottom - 70), (tx + 56, bottom - 54), (tx + 40, bottom - 54)],
		C["glass_amber"], width=3)
	cv.moss(66, 180, bottom - 112, depth=10, drips=2, thick=0.8)
	cv.moss(300, 380, bottom - 92, depth=8, drips=1, thick=0.7)
	return cv.finish(name)


def tent(name, seed):
	"""A collapsed travellers' tent: torn canvas over a broken ridge pole, a bedroll beside it."""
	W, H = 480, 300
	cv = Canvas(W, H, seed)
	rng = cv.rng
	bottom = H - 26
	plank(cv, (120, bottom), (150, bottom - 190), 16, C["wood_dark"])
	plank(cv, (150, bottom - 190), (330, bottom - 120), 14, C["wood_dark"])
	canvas = [(40, bottom), (90, bottom - 90), (150, bottom - 186), (210, bottom - 150), (270, bottom - 138),
		(330, bottom - 112), (380, bottom - 60), (430, bottom - 8), (360, bottom + 2), (300, bottom - 20),
		(240, bottom - 4), (160, bottom - 30), (100, bottom + 2)]
	cv.shape(canvas, C["cloth"], light=0.4, strokes=300, stroke_angle=0.9, stroke_len=(12, 28))
	for a, b in [((150, bottom - 180), (110, bottom - 10)), ((150, bottom - 180), (240, bottom - 12)),
			((270, bottom - 134), (330, bottom - 22))]:
		cv.line([a, b], C["cloth_dark"], 4)
	tear = [(200, bottom - 110), (226, bottom - 96), (214, bottom - 62), (190, bottom - 76)]
	cv.shape(tear, (36, 38, 32), width=3, strokes=0)
	cv.shape([(250, bottom - 120), (282, bottom - 112), (276, bottom - 88), (246, bottom - 96)],
		(116, 128, 84), width=3)
	# Bedroll and a rope.
	cv.shape([(330, bottom + 2), (332, bottom - 30), (440, bottom - 34), (446, bottom)], C["cloth_red"], light=0.3)
	for x in (356, 418):
		cv.line([(x, bottom - 30), (x + 2, bottom)], C["rope"], 4)
	cv.moss(60, 200, bottom - 70, depth=10, drips=2, thick=0.7)
	return cv.finish(name)


def workbench(name, seed):
	"""An apothecary bench: bottles, jars, a mortar, open books and dried herbs."""
	W, H = 440, 330
	cv = Canvas(W, H, seed)
	rng = cv.rng
	bottom = H - 26
	top_y = bottom - 120
	for x in (70, 350):
		plank(cv, (x, bottom), (x + 2, top_y + 10), 18, C["wood_dark"])
	cv.shape([(40, top_y + 22), (44, top_y - 2), (396, top_y - 6), (400, top_y + 18)], C["wood"],
		light=0.35, stroke_angle=0.0, stroke_len=(14, 30))
	plank(cv, (66, bottom - 40), (356, bottom - 44), 12, C["wood_rot"])
	# Things on the bench, back to front.
	books = [(70, top_y - 2, 60, 20, C["cloth_red"]), (74, top_y - 20, 54, 18, (90, 104, 70)),
		(80, top_y - 36, 46, 16, C["cloth_dark"])]
	for x, y, w, h, col in books:
		cv.shape([(x, y), (x, y - h), (x + w, y - h - 2), (x + w, y)], col, width=3, light=0.3)
		cv.line([(x + 4, y - h / 2), (x + w - 4, y - h / 2 - 1)], C["paper"], 2)
	open_book = [(150, top_y - 2), (160, top_y - 18), (200, top_y - 14), (240, top_y - 18), (248, top_y - 2)]
	cv.shape(open_book, C["paper"], width=3, light=0.2, strokes=20)
	cv.line([(200, top_y - 14), (200, top_y - 2)], INK, 2)
	for k in range(3):
		cv.line([(166, top_y - 12 + k * 3), (194, top_y - 10 + k * 3)], C["stone_dark"], 1.5)
	for i, (x, h, col) in enumerate([(266, 52, C["glass"]), (292, 70, C["glass_amber"]),
			(318, 44, C["glass_violet"]), (340, 60, C["glass"])]):
		neck = [(x + 7, top_y - h), (x + 7, top_y - h - 16), (x + 15, top_y - h - 16), (x + 15, top_y - h)]
		bodyp = [(x, top_y - 2), (x - 2, top_y - h + 8), (x + 7, top_y - h), (x + 15, top_y - h),
			(x + 24, top_y - h + 8), (x + 22, top_y - 2)]
		cv.shape(bodyp, col, width=3, light=0.5, strokes=10)
		cv.shape(neck, col, width=3, light=0.3, strokes=0)
		cv.line([(x + 4, top_y - h + 12), (x + 4, top_y - 12)], (230, 236, 220), 2)
	cv.shape([(352, top_y - 2), (350, top_y - 22), (380, top_y - 22), (378, top_y - 2)], C["clay"], width=3)
	# Dried herbs hanging from a bar.
	plank(cv, (60, top_y - 150), (380, top_y - 156), 10, C["wood_dark"])
	for x in np.linspace(90, 350, 6):
		cv.line([(x, top_y - 152), (x, top_y - 132)], C["rope"], 2.5)
		bunch = [(x - 10, top_y - 132), (x + 10, top_y - 132), (x + 6, top_y - 92), (x - 6, top_y - 92)]
		cv.shape(bunch, (126, 132, 78) if rng.random() < 0.6 else (148, 112, 138), width=3, strokes=60,
			stroke_angle=math.pi / 2, stroke_len=(5, 12))
	for x in (60, 380):
		plank(cv, (x, top_y - 4), (x, top_y - 156), 10, C["wood_dark"])
	# Fallen jar on the ground.
	cv.shape([(150, bottom), (138, bottom - 30), (190, bottom - 44), (206, bottom - 16)], C["clay"], light=0.4)
	cv.shape([(206, bottom - 16), (190, bottom - 44), (198, bottom - 48), (214, bottom - 22)], C["clay_dark"], width=3)
	cv.moss(44, 160, top_y - 2, depth=8, drips=2, thick=0.7)
	return cv.finish(name)


def cradle(name, seed):
	"""A child's rocking cradle left by a doorstep, a rag doll and a toy boat beside it."""
	W, H = 380, 250
	cv = Canvas(W, H, seed)
	rng = cv.rng
	bottom = H - 26
	# Rockers.
	rocker = [(60, bottom - 30)] + [(190 + math.cos(t) * 140, bottom - 54 + math.sin(t) * 40)
		for t in np.linspace(math.pi, 0, 16)]
	cv.line(rocker, INK, 16)
	cv.line(rocker, C["wood_dark"], 9)
	# Basket body.
	body = [(80, bottom - 54), (70, bottom - 130), (120, bottom - 150), (300, bottom - 140), (306, bottom - 60)]
	cv.shape(body, C["wood_light"], light=0.35, stroke_angle=0.0, stroke_len=(16, 30))
	for y in np.linspace(bottom - 130, bottom - 66, 4):
		cv.line([(80, y), (300, y + 2)], C["wood"], 3)
	hood = [(70, bottom - 130), (66, bottom - 180), (100, bottom - 206), (150, bottom - 196), (156, bottom - 146)]
	cv.shape(hood, C["cloth"], light=0.35, stroke_angle=1.0)
	cv.shape([(156, bottom - 146), (296, bottom - 138), (290, bottom - 122), (160, bottom - 128)], C["paper"],
		width=3, strokes=20)
	cv.moss(170, 300, bottom - 140, depth=8, drips=2, thick=0.7)
	# Rag doll sitting at the foot.
	dx = 318
	cv.ellipse([dx - 16, bottom - 70, dx + 16, bottom - 40], C["cloth"], width=3)
	cv.shape([(dx - 20, bottom - 44), (dx + 20, bottom - 44), (dx + 26, bottom - 2), (dx - 26, bottom - 2)],
		C["cloth_red"], width=3)
	cv.ellipse([dx - 7, bottom - 60, dx - 3, bottom - 56], INK, width=1, strokes=0)
	cv.ellipse([dx + 3, bottom - 60, dx + 7, bottom - 56], INK, width=1, strokes=0)
	# Toy boat.
	boat = [(20, bottom - 2), (12, bottom - 24), (70, bottom - 26), (60, bottom - 2)]
	cv.shape(boat, C["wood"], width=3)
	cv.line([(40, bottom - 26), (40, bottom - 66)], INK, 3)
	cv.shape([(42, bottom - 64), (64, bottom - 34), (42, bottom - 32)], C["paper"], width=3, strokes=0)
	return cv.finish(name)


def sickbed(name, seed):
	"""A low cot under a scrap awning with a basin, cloths and medicine bottles: someone was nursed."""
	W, H = 440, 300
	cv = Canvas(W, H, seed)
	rng = cv.rng
	bottom = H - 26
	plank(cv, (60, bottom), (64, bottom - 200), 14, C["wood_dark"])
	plank(cv, (380, bottom), (376, bottom - 186), 14, C["wood_dark"])
	awning = [(40, bottom - 206), (400, bottom - 190), (390, bottom - 160), (330, bottom - 150), (290, bottom - 166),
		(220, bottom - 150), (150, bottom - 170), (90, bottom - 156), (44, bottom - 176)]
	cv.shape(awning, C["cloth"], light=0.35, stroke_angle=0.1, stroke_len=(14, 30))
	cot = [(80, bottom - 30), (84, bottom - 70), (350, bottom - 74), (354, bottom - 34)]
	for x in (90, 340):
		plank(cv, (x, bottom), (x, bottom - 40), 12, C["wood_dark"])
	cv.shape(cot, C["wood"], light=0.3, stroke_angle=0.0)
	blanket = [(120, bottom - 70), (126, bottom - 96), (240, bottom - 104), (340, bottom - 90), (344, bottom - 66),
		(250, bottom - 58)]
	cv.shape(blanket, (120, 128, 96), light=0.35, stroke_angle=0.3)
	cv.shape([(90, bottom - 70), (94, bottom - 98), (130, bottom - 100), (128, bottom - 70)], C["paper"], width=3)
	# Basin with a cloth and bottles on the ground.
	cv.ellipse([150, bottom - 26, 230, bottom + 2], C["clay"], light=0.3)
	cv.ellipse([158, bottom - 22, 222, bottom - 8], C["water"], width=3, strokes=0)
	cv.shape([(212, bottom - 20), (240, bottom - 12), (232, bottom + 2), (206, bottom - 4)], C["paper"], width=3)
	for x, col in ((262, C["glass"]), (284, C["glass_amber"])):
		cv.shape([(x, bottom), (x - 2, bottom - 30), (x + 6, bottom - 38), (x + 14, bottom - 30), (x + 12, bottom)],
			col, width=3, light=0.5, strokes=0)
	cv.moss(44, 180, bottom - 172, depth=9, drips=2, thick=0.7)
	return cv.finish(name)


def lamp_post(name, seed):
	W, H = 200, 400
	cv = Canvas(W, H, seed)
	cx, bottom = 90, H - 26
	plank(cv, (cx, bottom), (cx + 4, bottom - 300), 20, C["wood_dark"])
	plank(cv, (cx + 2, bottom - 290), (cx + 74, bottom - 300), 12, C["wood_dark"])
	cv.line([(cx + 64, bottom - 298), (cx + 66, bottom - 268)], C["iron"], 4)
	lantern = [(cx + 50, bottom - 268), (cx + 82, bottom - 268), (cx + 86, bottom - 226), (cx + 46, bottom - 226)]
	cv.shape(lantern, C["iron"], light=0.2)
	cv.shape([(cx + 56, bottom - 262), (cx + 76, bottom - 262), (cx + 78, bottom - 234), (cx + 54, bottom - 234)],
		(86, 92, 74), width=2, strokes=0)
	cv.line([(cx + 60, bottom - 258), (cx + 72, bottom - 240)], INK, 2)
	cv.vine((cx, bottom - 250), 200, sway=8)
	cv.moss(cx - 14, cx + 16, bottom - 290, depth=12, drips=1, thick=0.8)
	return cv.finish(name)


def temple_arch(name, seed):
	"""The broken great arch of an old sanctuary: two piers, half an arch, a carved keystone."""
	W, H = 720, 640
	cv = Canvas(W, H, seed)
	rng = cv.rng
	bottom = H - 30
	cx = W / 2
	for side in (-1, 1):
		px = cx + side * 220
		pier = [(px - 56, bottom), (px - 52, bottom - 330), (px + 52, bottom - 330), (px + 56, bottom)]
		if side == 1:
			pier[1] = (px - 52, bottom - 260)
			pier[2] = (px + 52, bottom - 230)
		cv.shape(pier, C["mortar"], light=0.1, strokes=20)
		top_fn = lambda x, p=pier: float(np.interp(x, [p[1][0], p[2][0]], [p[1][1], p[2][1]]))
		stone_blocks(cv, px - 56, px + 56, top_fn, bottom, row_h=34)
		mask = cv._mask(pier)
		layer = cv.img.copy()
		region = Image.new("L", cv.img.size, 0)
		ImageDraw.Draw(region).rectangle(cv.p([(px - 60, 0), (px + 60, H)]), fill=255)
		alpha = cv.img.split()[3]
		alpha = ImageChops.lighter(ImageChops.multiply(alpha, ImageChops.invert(region)),
			ImageChops.multiply(alpha, mask))
		cv.img.putalpha(alpha)
		cv.outline(pier)
		cv.shape([(px - 66, bottom - 330 if side < 0 else bottom - 262), (px + 66, bottom - 330 if side < 0 else bottom - 232),
			(px + 62, bottom - 304 if side < 0 else bottom - 210), (px - 62, bottom - 304 if side < 0 else bottom - 238)],
			C["stone_light"], light=0.3)
	# Left half of the arch still standing, ending in a broken edge.
	for t in np.linspace(math.pi, math.pi * 0.48, 7):
		a, b = t - 0.1, t + 0.1
		r0, r1 = 160, 238
		ay = bottom - 330
		pts = [(cx + math.cos(a) * r0, ay - math.sin(a) * r0), (cx + math.cos(a) * r1, ay - math.sin(a) * r1),
			(cx + math.cos(b) * r1, ay - math.sin(b) * r1), (cx + math.cos(b) * r0, ay - math.sin(b) * r0)]
		cv.shape(pts, C["stone"] if rng.random() < 0.6 else C["stone_light"], light=0.35, width=5)
	# Keystone fallen at the foot, carved with the same leaf-and-eye mark as the steles.
	kx, ky = cx + 40, bottom - 6
	key = [(kx - 50, ky), (kx - 60, ky - 70), (kx + 60, ky - 74), (kx + 48, ky)]
	cv.shape(key, C["stone_light"], light=0.4)
	cv.ellipse([kx - 18, ky - 50, kx + 18, ky - 28], C["stone_dark"], width=3, strokes=0)
	for t in np.linspace(0, 2 * math.pi, 6, endpoint=False):
		cv.line([(kx + math.cos(t) * 22, ky - 39 + math.sin(t) * 13),
			(kx + math.cos(t) * 34, ky - 39 + math.sin(t) * 20)], C["stone_deep"], 3)
	cv.moss(cx - 276, cx - 166, bottom - 330, depth=18, drips=2)
	cv.moss(cx + 164, cx + 272, bottom - 246, depth=16, drips=2)
	cv.moss(cx - 238, cx - 120, bottom - 520, depth=14, drips=2)
	cv.vine((cx - 250, bottom - 320), 240)
	cv.vine((cx + 200, bottom - 236), 180)
	cv.vine((cx - 150, bottom - 520), 200, sway=14)
	return cv.finish(name)


def rubble(name, seed):
	W, H = 320, 150
	cv = Canvas(W, H, seed)
	rng = cv.rng
	bottom = H - 24
	for _ in range(9):
		x = rng.uniform(40, 280)
		y = bottom - rng.uniform(0, 30)
		w, h = rng.uniform(30, 64), rng.uniform(18, 36)
		pts = [(x - w / 2, y), (x - w / 2 + rng.uniform(0, 8), y - h), (x + w / 2 - rng.uniform(0, 8), y - h - rng.uniform(-6, 6)),
			(x + w / 2, y)]
		cv.shape(pts, C["stone"] if rng.random() < 0.6 else C["stone_dark"], width=4, light=0.4, strokes=50)
	cv.moss(60, 200, bottom - 30, depth=9, drips=1, thick=0.7)
	return cv.finish(name)


# --- Storytelling pieces (12/2026, second pass) ----------------------------------------------
def books_on(cv, x0, x1, y, rng, max_h=46):
	"""A row of upright and leaning books standing on a shelf line at y."""
	x = x0
	cols = [C["cloth_red"], (90, 104, 70), C["cloth_dark"], (84, 86, 112), C["clay_dark"], C["paper"]]
	while x < x1 - 10:
		w = rng.uniform(9, 16)
		h = rng.uniform(max_h * 0.6, max_h)
		lean = rng.uniform(-8, 8) if rng.random() < 0.2 else 0
		col = cols[int(rng.integers(len(cols)))]
		cv.shape([(x, y), (x + lean, y - h), (x + w + lean, y - h), (x + w, y)], col, width=2.5, light=0.3, strokes=6)
		cv.line([(x + 2 + lean * 0.7, y - h * 0.7), (x + w - 2 + lean * 0.7, y - h * 0.7)], C["paper"], 1.5)
		x += w + rng.uniform(0, 3)


def bottle(cv, x, y, h, col):
	cv.shape([(x, y), (x - 2, y - h + 8), (x + 7, y - h), (x + 15, y - h), (x + 24, y - h + 8), (x + 22, y)],
		col, width=3, light=0.5, strokes=8)
	cv.shape([(x + 7, y - h), (x + 7, y - h - 14), (x + 15, y - h - 14), (x + 15, y - h)], col, width=3, strokes=0)
	cv.line([(x + 4, y - h + 12), (x + 4, y - 10)], (230, 236, 220), 2)


def bookshelf(name, seed):
	"""A tall research shelf: crammed books, labelled jars, a skull-free specimen jar, loose notes."""
	W, H = 340, 470
	cv = Canvas(W, H, seed)
	rng = cv.rng
	bottom = H - 26
	x0, x1, top = 50, 290, bottom - 390
	frame = [(x0 - 10, bottom), (x0 - 12, top), (x1 + 12, top - 6), (x1 + 10, bottom)]
	cv.shape(frame, C["wood_dark"], light=0.3, stroke_angle=math.pi / 2)
	cv.shape([(x0, bottom - 10), (x0, top + 12), (x1, top + 8), (x1, bottom - 10)], (52, 44, 34), light=0.1, strokes=20)
	shelves = [bottom - 12, bottom - 104, bottom - 196, bottom - 288]
	for y in shelves:
		plank(cv, (x0 - 6, y), (x1 + 6, y - 2), 12, C["wood"])
	books_on(cv, x0 + 4, x1 - 70, shelves[1] - 6, rng)
	books_on(cv, x0 + 70, x1 - 4, shelves[2] - 6, rng)
	books_on(cv, x0 + 4, x0 + 110, shelves[3] - 6, rng, 40)
	for i, (x, h, col) in enumerate([(x1 - 62, 40, C["glass"]), (x1 - 34, 56, C["glass_violet"])]):
		bottle(cv, x, shelves[1] - 6, h, col)
	for x, col in ((x0 + 8, C["glass_amber"]), (x0 + 36, C["glass"])):
		cv.shape([(x, shelves[2] - 6), (x, shelves[2] - 46), (x + 24, shelves[2] - 46), (x + 24, shelves[2] - 6)],
			col, width=3, light=0.5, strokes=6)
		cv.shape([(x - 2, shelves[2] - 46), (x - 2, shelves[2] - 54), (x + 26, shelves[2] - 54), (x + 26, shelves[2] - 46)],
			C["clay_dark"], width=2, strokes=0)
		cv.shape([(x + 4, shelves[2] - 32), (x + 20, shelves[2] - 32), (x + 20, shelves[2] - 20), (x + 4, shelves[2] - 20)],
			C["paper"], width=1.5, strokes=0)
	# Specimen jar with a curled plant.
	jx = x1 - 110
	cv.shape([(jx, shelves[3] - 6), (jx, shelves[3] - 64), (jx + 50, shelves[3] - 64), (jx + 50, shelves[3] - 6)],
		(96, 140, 110), width=3, light=0.5, strokes=10)
	cv.line([(jx + 25, shelves[3] - 10), (jx + 18, shelves[3] - 30), (jx + 32, shelves[3] - 44), (jx + 22, shelves[3] - 56)],
		C["moss_dark"], 4)
	# Bottom shelf: a stack of fallen books and a rolled map.
	for k in range(4):
		y = shelves[0] - 6 - k * 14
		cv.shape([(x0 + 14 + k * 3, y), (x0 + 16 + k * 3, y - 13), (x0 + 96 - k * 4, y - 14), (x0 + 94 - k * 4, y)],
			[C["cloth_red"], C["cloth_dark"], (90, 104, 70), (84, 86, 112)][k], width=2.5, light=0.3, strokes=6)
	cv.shape([(x1 - 110, shelves[0] - 6), (x1 - 112, shelves[0] - 30), (x1 - 10, shelves[0] - 34), (x1 - 8, shelves[0] - 8)],
		C["paper"], width=3, strokes=10)
	# Loose notes fallen on the ground.
	for _ in range(4):
		x = rng.uniform(20, W - 60)
		cv.shape([(x, bottom + 2), (x + 4, bottom - 14), (x + 34, bottom - 12), (x + 30, bottom + 4)], C["paper"],
			width=2.5, strokes=4)
	cv.moss(x0 - 12, x1 - 60, top - 2, depth=14, drips=3)
	cv.vine((x1 + 8, top), 260, sway=6)
	return cv.finish(name)


def cauldron(name, seed):
	"""A brewing pot over a cold hearth of stones, ladle in, bottles and herbs left beside it."""
	W, H = 380, 300
	cv = Canvas(W, H, seed)
	rng = cv.rng
	cx, bottom = 170, H - 26
	# Tripod.
	for a, b in (((cx - 110, bottom), (cx, bottom - 230)), ((cx + 110, bottom), (cx, bottom - 230))):
		plank(cv, a, b, 12, C["wood_dark"])
	cv.line([(cx, bottom - 226), (cx, bottom - 160)], C["iron"], 5)
	# Hearth stones and ash.
	cv.ellipse([cx - 100, bottom - 34, cx + 100, bottom + 4], (70, 66, 60), light=0.1, strokes=30)
	for t in np.linspace(math.pi * 0.05, math.pi * 0.95, 6):
		sx = cx - math.cos(t) * 96
		cv.shape([(sx - 22, bottom), (sx - 18, bottom - 26), (sx + 18, bottom - 28), (sx + 22, bottom)],
			C["stone"] if rng.random() < 0.6 else C["stone_dark"], width=4, light=0.4, strokes=30)
	# Pot.
	pot = [(cx - 78, bottom - 150)] + [(cx + math.cos(t) * 80, bottom - 120 + math.sin(t) * 76)
		for t in np.linspace(math.pi, 0, 24)][1:-1] + [(cx + 78, bottom - 150)]
	pot = [(cx - 80, bottom - 150)] + [(cx - math.cos(t) * 82, bottom - 140 + math.sin(t) * 90)
		for t in np.linspace(0.05, math.pi - 0.05, 24)] + [(cx + 80, bottom - 150)]
	cv.shape(pot, C["iron"], light=0.45, strokes=80)
	cv.ellipse([cx - 82, bottom - 164, cx + 82, bottom - 136], (40, 40, 38), light=0.1, strokes=10)
	cv.ellipse([cx - 70, bottom - 160, cx + 70, bottom - 140], (78, 110, 70), light=0.2, strokes=30)
	for _ in range(4):
		bx = rng.uniform(cx - 50, cx + 50)
		cv.ellipse([bx - 6, bottom - 156, bx + 6, bottom - 146], (120, 156, 96), width=2, strokes=0)
	plank(cv, (cx + 30, bottom - 150), (cx + 76, bottom - 230), 9, C["wood"])
	# Bottles and a bundle of herbs.
	for x, h, col in ((cx + 120, 50, C["glass_violet"]), (cx + 150, 36, C["glass"]), (cx + 172, 60, C["glass_amber"])):
		bottle(cv, x, bottom, h, col)
	cv.shape([(cx - 150, bottom), (cx - 158, bottom - 40), (cx - 120, bottom - 46), (cx - 118, bottom - 4)],
		(126, 132, 78), width=3, strokes=60, stroke_angle=math.pi / 2, stroke_len=(5, 12))
	cv.moss(cx - 70, cx + 20, bottom - 160, depth=9, drips=2, thick=0.7)
	return cv.finish(name)


def luggage(name, seed):
	"""Travellers' things dropped in a hurry: a strapped trunk, a split sack, a bundle and a walking stick."""
	W, H = 400, 270
	cv = Canvas(W, H, seed)
	rng = cv.rng
	bottom = H - 26
	# Trunk.
	trunk = [(40, bottom), (44, bottom - 110), (220, bottom - 118), (222, bottom - 2)]
	cv.shape(trunk, C["wood"], light=0.35, stroke_angle=0.0, stroke_len=(14, 30))
	lid = [(38, bottom - 106), (44, bottom - 150), (130, bottom - 168), (216, bottom - 156), (224, bottom - 114)]
	cv.shape(lid, C["wood_light"], light=0.4, stroke_angle=0.0)
	for x in (80, 180):
		cv.shape([(x, bottom), (x, bottom - 160 + abs(x - 130) * 0.2), (x + 14, bottom - 162 + abs(x - 130) * 0.2),
			(x + 14, bottom)], C["clay_dark"], width=3, strokes=10)
	cv.shape([(122, bottom - 80), (122, bottom - 104), (140, bottom - 104), (140, bottom - 80)], C["glass_amber"], width=3, strokes=0)
	# Sack slumped against it, grain spilling.
	sack = [(214, bottom), (206, bottom - 70), (236, bottom - 120), (262, bottom - 116), (276, bottom - 76),
		(300, bottom - 6)]
	cv.shape(sack, C["cloth"], light=0.35, stroke_angle=1.2)
	cv.line([(232, bottom - 112), (262, bottom - 108)], C["rope"], 4)
	for _ in range(30):
		gx, gy = rng.uniform(290, 350), bottom - rng.uniform(0, 8)
		cv.ellipse([gx - 3, gy - 2, gx + 3, gy + 2], C["thatch"], width=1, strokes=0)
	# Cloth bundle tied to a stick, lying down.
	plank(cv, (250, bottom - 4), (390, bottom - 40), 8, C["wood_dark"])
	cv.ellipse([320, bottom - 70, 380, bottom - 22], C["cloth_red"], light=0.35)
	cv.line([(346, bottom - 70), (352, bottom - 82), (360, bottom - 70)], INK, 3)
	cv.moss(46, 140, bottom - 156, depth=9, drips=2, thick=0.7)
	return cv.finish(name)


def toys(name, seed):
	"""A child's corner: a wooden rocking horse, stacked blocks, a ball and a little pinwheel."""
	W, H = 360, 260
	cv = Canvas(W, H, seed)
	rng = cv.rng
	bottom = H - 26
	# Rocking horse.
	rocker = [(30, bottom - 20)] + [(120 + math.cos(t) * 100, bottom - 40 + math.sin(t) * 30)
		for t in np.linspace(math.pi, 0, 14)]
	cv.line(rocker, INK, 14)
	cv.line(rocker, C["wood_dark"], 8)
	for x in (70, 170):
		plank(cv, (x, bottom - 30), (x + (20 if x < 120 else -20), bottom - 100), 10, C["wood_dark"])
	body = [(60, bottom - 96), (66, bottom - 130), (180, bottom - 132), (186, bottom - 100)]
	cv.shape(body, C["wood_light"], light=0.4, stroke_angle=0.0)
	head = [(170, bottom - 126), (184, bottom - 196), (220, bottom - 200), (232, bottom - 176), (200, bottom - 168),
		(196, bottom - 124)]
	cv.shape(head, C["wood_light"], light=0.4)
	cv.shape([(176, bottom - 190), (168, bottom - 160), (162, bottom - 128), (178, bottom - 140), (184, bottom - 196)],
		C["cloth_red"], width=3)
	cv.ellipse([206, bottom - 190, 214, bottom - 182], INK, width=1, strokes=0)
	cv.line([(66, bottom - 116), (40, bottom - 96), (36, bottom - 70)], C["rope"], 4)
	# Blocks.
	for i, (x, y, col) in enumerate([(240, bottom, C["cloth_red"]), (282, bottom, (84, 86, 112)),
			(258, bottom - 38, C["glass_amber"])]):
		cv.shape([(x, y), (x, y - 38), (x + 38, y - 38), (x + 38, y)], col, width=3, light=0.4, strokes=10)
		cv.line([(x + 10, y - 26), (x + 28, y - 12)], C["paper"], 3)
	# Ball.
	cv.ellipse([320, bottom - 34, 354, bottom], (150, 128, 70), light=0.5, strokes=10)
	cv.line([(322, bottom - 18), (352, bottom - 16)], C["cloth_red"], 4)
	cv.moss(66, 150, bottom - 130, depth=8, drips=2, thick=0.6)
	return cv.finish(name)


def cart(name, seed):
	"""A broken handcart tipped on one wheel, sacks and a jar spilled from it."""
	W, H = 460, 300
	cv = Canvas(W, H, seed)
	rng = cv.rng
	bottom = H - 26
	# Shafts.
	plank(cv, (260, bottom - 120), (440, bottom - 6), 12, C["wood_dark"])
	plank(cv, (250, bottom - 96), (420, bottom + 2), 12, C["wood_dark"])
	# Tilted bed.
	bed = [(40, bottom - 60), (60, bottom - 160), (300, bottom - 130), (280, bottom - 40)]
	cv.shape(bed, C["wood"], light=0.35, stroke_angle=0.12, stroke_len=(16, 30))
	for t in (0.33, 0.66):
		a = (40 + 240 * t, bottom - 60 + 20 * t)
		b = (60 + 240 * t, bottom - 160 + 30 * t)
		cv.line([a, b], C["wood_dark"], 4)
	# Sacks still in it.
	cv.ellipse([90, bottom - 200, 170, bottom - 136], C["cloth"], light=0.35)
	cv.ellipse([160, bottom - 190, 236, bottom - 126], C["cloth_dark"], light=0.35)
	# Wheel (whole) and broken wheel lying flat.
	wx, wy, r = 180, bottom - 50, 52
	cv.ellipse([wx - r, wy - r, wx + r, wy + r], C["wood_dark"], light=0.3, strokes=20)
	cv.ellipse([wx - r + 12, wy - r + 12, wx + r - 12, wy + r - 12], (52, 44, 34), width=3, strokes=0)
	for t in np.linspace(0, math.pi, 4, endpoint=False):
		cv.line([(wx - math.cos(t) * (r - 10), wy - math.sin(t) * (r - 10)),
			(wx + math.cos(t) * (r - 10), wy + math.sin(t) * (r - 10))], C["wood"], 6)
	cv.ellipse([wx - 10, wy - 10, wx + 10, wy + 10], C["iron"], width=3, strokes=0)
	cv.ellipse([10, bottom - 22, 110, bottom + 4], C["wood_dark"], light=0.3, strokes=10)
	cv.ellipse([34, bottom - 16, 86, bottom - 2], (52, 44, 34), width=2, strokes=0)
	# Spilled sack.
	cv.shape([(300, bottom), (296, bottom - 40), (340, bottom - 54), (370, bottom - 8)], C["cloth"], light=0.35)
	cv.moss(66, 200, bottom - 152, depth=9, drips=2, thick=0.7)
	cv.vine((60, bottom - 150), 100, sway=6, leaves=4)
	return cv.finish(name)


def laundry(name, seed):
	"""A washing line between two posts with clothes still pegged on it, faded and torn."""
	W, H = 480, 330
	cv = Canvas(W, H, seed)
	rng = cv.rng
	bottom = H - 26
	plank(cv, (50, bottom), (54, bottom - 260), 14, C["wood_dark"])
	plank(cv, (430, bottom), (424, bottom - 240), 14, C["wood_dark"])
	line_pts = [(54 + (370 * t), bottom - 250 + 10 * t + math.sin(t * math.pi) * 34) for t in np.linspace(0, 1, 20)]
	cv.line(line_pts, C["rope"], 3)

	def on_line(x):
		t = (x - 54) / 370
		return bottom - 250 + 10 * t + math.sin(t * math.pi) * 34

	clothes = [(90, 60, 80, C["paper"]), (170, 54, 110, (120, 128, 96)), (246, 40, 60, C["cloth_red"]),
		(300, 70, 96, (84, 86, 112)), (386, 30, 40, C["paper"])]
	for x, w, h, col in clothes:
		y = on_line(x + w / 2)
		pts = [(x, y + 2), (x + w, y + 2), (x + w + rng.uniform(-4, 6), y + h), (x + w * 0.6, y + h - rng.uniform(4, 16)),
			(x + w * 0.3, y + h + rng.uniform(-4, 6)), (x - rng.uniform(0, 6), y + h - 6)]
		cv.shape(pts, col, light=0.35, stroke_angle=math.pi / 2, stroke_len=(10, 20))
		for px in (x + 6, x + w - 8):
			cv.line([(px, y - 4), (px, y + 10)], C["wood_dark"], 4)
	# Small child's shirt.
	x, y = 246, on_line(266)
	cv.shape([(x, y + 2), (x + 40, y + 2), (x + 48, y + 18), (x + 36, y + 22), (x + 36, y + 58), (x + 4, y + 58),
		(x + 4, y + 22), (x - 8, y + 18)], C["cloth_red"], light=0.4)
	# Basket under the line.
	cv.shape([(180, bottom), (170, bottom - 46), (290, bottom - 50), (282, bottom)], C["thatch"], light=0.35,
		stroke_angle=0.0, stroke_len=(10, 24))
	cv.moss(40, 70, bottom - 256, depth=10, drips=1, thick=0.8)
	cv.vine((428, bottom - 236), 200, sway=6)
	return cv.finish(name)


def altar(name, seed):
	"""A low stone altar of the old sanctuary: offering bowls, burnt-down candles, the leaf-and-eye mark."""
	W, H = 420, 280
	cv = Canvas(W, H, seed)
	rng = cv.rng
	cx, bottom = W / 2, H - 26
	step = [(cx - 190, bottom), (cx - 184, bottom - 30), (cx + 184, bottom - 32), (cx + 190, bottom)]
	cv.shape(step, C["stone_dark"], light=0.3)
	slab = [(cx - 150, bottom - 30), (cx - 146, bottom - 140), (cx + 146, bottom - 144), (cx + 150, bottom - 30)]
	cv.shape(slab, C["stone"], light=0.45, grain=0.3)
	top = [(cx - 166, bottom - 136), (cx - 160, bottom - 164), (cx + 160, bottom - 168), (cx + 166, bottom - 140)]
	cv.shape(top, C["stone_light"], light=0.4)
	ey = bottom - 88
	for t in np.linspace(0, 2 * math.pi, 7, endpoint=False):
		cv.line([(cx + math.cos(t) * 16, ey + math.sin(t) * 12), (cx + math.cos(t) * 34, ey + math.sin(t) * 26)],
			C["stone_deep"], 4)
	cv.ellipse([cx - 20, ey - 11, cx + 20, ey + 11], C["stone_dark"], width=3, light=0.1, strokes=5)
	cv.ellipse([cx - 6, ey - 6, cx + 6, ey + 6], C["moss_dark"], width=2, strokes=0)
	# Bowls and candles on top.
	for x in (cx - 110, cx + 70):
		cv.shape([(x, bottom - 166), (x + 6, bottom - 184), (x + 56, bottom - 186), (x + 60, bottom - 168)], C["clay"],
			width=3, light=0.4)
	for x, h in ((cx - 30, 30), (cx - 10, 18), (cx + 20, 24)):
		cv.shape([(x, bottom - 166), (x, bottom - 166 - h), (x + 12, bottom - 166 - h), (x + 12, bottom - 166)],
			C["paper"], width=2.5, strokes=0)
		cv.line([(x + 6, bottom - 166 - h), (x + 6, bottom - 172 - h)], INK, 2)
	cv.cracks(cx + 90, bottom - 140, 70)
	cv.moss(cx - 160, cx - 20, bottom - 166, depth=14, drips=3)
	cv.moss(cx - 186, cx + 186, bottom - 4, depth=8, drips=0, thick=0.7)
	cv.vine((cx + 140, bottom - 160), 110, sway=6, leaves=5)
	return cv.finish(name)


def root_wall(name, seed):
	"""A house wall swallowed by swamp roots: the curse taking the town back."""
	W, H = 380, 380
	cv = Canvas(W, H, seed)
	rng = cv.rng
	bottom = H - 26
	x0, x1 = 50, 330
	top_fn, edge = broken_top(x0, x1, bottom - 270, rng, drop=70, teeth=5)
	body = [(x0, bottom)] + edge + [(x1, bottom)]
	cv.shape(body, C["mortar"], light=0.1, strokes=20)
	stone_blocks(cv, x0, x1, top_fn, bottom)
	mask = cv._mask(body)
	cv.img.putalpha(ImageChops.multiply(cv.img.split()[3], mask))
	cv.outline(body)
	# Window hole.
	cv.shape([(150, bottom - 150), (150, bottom - 200), (210, bottom - 204), (212, bottom - 150)], (36, 38, 32), strokes=0)
	# Thick roots pouring over the wall from above and digging into the ground.
	for k in range(4):
		sx = rng.uniform(x0 + 20, x1 - 20)
		pts = [(sx + rng.uniform(-30, 30), bottom - 340)]
		y = bottom - 340
		x = pts[0][0]
		while y < bottom:
			y += rng.uniform(30, 50)
			x += rng.uniform(-28, 28)
			pts.append((x, min(y, bottom + 4)))
		width = rng.uniform(14, 22)
		cv.line(pts, INK, width + 6)
		cv.line(pts, (92, 76, 56), width)
		cv.line([(px - width * 0.2, py) for px, py in pts], (124, 104, 76), width * 0.3)
		fx, fy = pts[-1]
		for d in (-1, 1):
			cv.line([(fx, fy - 4), (fx + d * 30, fy + 2)], INK, 8)
			cv.line([(fx, fy - 4), (fx + d * 30, fy + 2)], (92, 76, 56), 4)
	cv.moss(x0, x1, top_fn((x0 + x1) / 2) + 4, depth=16, drips=4)
	cv.vine((x0 + 20, bottom - 230), 180)
	return cv.finish(name)


PROPS = [
	("wall_a", lambda: wall("wall_a", 11, 300, 250)),
	("wall_b", lambda: wall("wall_b", 23, 260, 300, window=True)),
	("wall_low", lambda: wall("wall_low", 37, 240, 130)),
	("column", lambda: column("column", 41)),
	("column_short", lambda: column("column_short", 43, height=200)),
	("column_fallen", lambda: fallen_column("column_fallen", 47)),
	("doorway", lambda: doorway("doorway", 53)),
	("well", lambda: well("well", 59)),
	("stele", lambda: stele("stele", 61)),
	("stilt_house", lambda: stilt_house("stilt_house", 67)),
	("fence", lambda: fence("fence", 71)),
	("herb_bed", lambda: herb_bed("herb_bed", 73)),
	("crates", lambda: crates("crates", 79)),
	("tent", lambda: tent("tent", 83)),
	("workbench", lambda: workbench("workbench", 89)),
	("cradle", lambda: cradle("cradle", 97)),
	("sickbed", lambda: sickbed("sickbed", 101)),
	("lamp_post", lambda: lamp_post("lamp_post", 103)),
	("temple_arch", lambda: temple_arch("temple_arch", 107)),
	("rubble", lambda: rubble("rubble", 109)),
	("bookshelf", lambda: bookshelf("bookshelf", 113)),
	("cauldron", lambda: cauldron("cauldron", 127)),
	("luggage", lambda: luggage("luggage", 131)),
	("toys", lambda: toys("toys", 137)),
	("cart", lambda: cart("cart", 139)),
	("laundry", lambda: laundry("laundry", 149)),
	("altar", lambda: altar("altar", 151)),
	("root_wall", lambda: root_wall("root_wall", 157)),
]
# Second looks of the pieces a room repeats most: another seed, drawn mirrored.
VARIANTS = [
	("wall_a_b", lambda: wall("wall_a_b", 211, 300, 250)),
	("wall_low_b", lambda: wall("wall_low_b", 237, 240, 130)),
	("stilt_house_b", lambda: stilt_house("stilt_house_b", 267)),
	("fence_b", lambda: fence("fence_b", 271)),
	("herb_bed_b", lambda: herb_bed("herb_bed_b", 273)),
	("crates_b", lambda: crates("crates_b", 279)),
	("tent_b", lambda: tent("tent_b", 283)),
	("workbench_b", lambda: workbench("workbench_b", 289)),
	("column_b", lambda: column("column_b", 241)),
	("stele_b", lambda: stele("stele_b", 261)),
	("luggage_b", lambda: luggage("luggage_b", 331)),
	("root_wall_b", lambda: root_wall("root_wall_b", 357)),
]


def mirrored(name, build):
	build()
	path = OUT / f"misty_city_{name}.png"
	Image.open(path).transpose(Image.FLIP_LEFT_RIGHT).save(path, optimize=True)
	return Image.open(path)


def main(sheet):
	only = [a for a in sys.argv[1:] if not a.startswith("--")]
	images = []
	for name, build in PROPS + VARIANTS:
		if only and name not in only:
			continue
		images.append((name, mirrored(name, build) if (name, build) in VARIANTS else build()))
	if sheet:
		cols = 5
		cell = 380
		rows = math.ceil(len(images) / cols)
		out = Image.new("RGB", (cols * cell, rows * cell * 2), (0, 0, 0))
		for half, bg in enumerate([(196, 200, 186), (52, 70, 60)]):
			ImageDraw.Draw(out).rectangle([0, half * rows * cell, cols * cell, (half + 1) * rows * cell], fill=bg)
			for i, (name, img) in enumerate(images):
				thumb = img.copy()
				thumb.thumbnail((cell - 20, cell - 20))
				x = (i % cols) * cell + (cell - thumb.width) // 2
				y = half * rows * cell + (i // cols) * cell + (cell - thumb.height) // 2
				out.paste(thumb, (x, y), thumb)
		SHEET.parent.mkdir(parents=True, exist_ok=True)
		out.save(SHEET)
		print(f"sheet {SHEET}")


if __name__ == "__main__":
	main("--sheet" in sys.argv)
