"""Checks that the doors of every Misty Swamp room agree with each other, with the layout
table in docs/world/misty_swamp_layout.md, and with world/world_map/world_map.tres.

    python .claude/skills/misty-swamp-room-art/scripts/check_connections.py [room numbers...]

Reads the .tscn text only (no Godot). For each open exit of a room it checks:
  - the destination scene exists;
  - the destination opens the opposite door and that door leads back here;
  - the destination trigger id is a trigger id of the destination room;
  - the layout table lists the same door (Bac/Dong/Nam/Tay -> room or Hub);
  - the world map entry has the same exits (otherwise press "Sync rooms from scenes").
Exit code 1 when any FAIL is printed.
"""

import os
import re
import sys

MAP_DIR = "world/biomes/misty_swamp/map"
LAYOUT_DOC = "docs/world/misty_swamp_layout.md"
WORLD_MAP = "world/world_map/world_map.tres"
HUB_SCENE = "res://world/biomes/hub/map/castaway_cove.tscn"
DIRECTIONS = {"up": 1, "right": 2, "down": 4, "left": 8}
OPPOSITE = {"up": "down", "right": "left", "down": "up", "left": "right"}
# BaseRoom defaults (world/biomes/base/base_room.gd).
DEFAULT_TRIGGER = {d: d for d in DIRECTIONS}
DEFAULT_DESTINATION_TRIGGER = OPPOSITE
LAYOUT_WORDS = {"Bắc": "up", "Đông": "right", "Nam": "down", "Tây": "left"}
MAP_DIRECTION = {"0": "up", "1": "right", "2": "down", "3": "left"}


def res_to_file(path):
	return path.replace("res://", "", 1)


def root_properties(scene_path, seen=None):
	"""Root-node properties of a scene, following `instance=` bases (child values win)."""
	seen = seen or set()
	if scene_path in seen or not os.path.exists(res_to_file(scene_path)):
		return {}
	seen.add(scene_path)
	text = open(res_to_file(scene_path), encoding="utf-8").read()
	resources = dict(
		(m.group(2), m.group(1))
		for m in re.finditer(r'\[ext_resource [^\]]*path="([^"]+)"[^\]]*id="([^"]+)"', text)
	)
	# The header is matched to the end of its line: `groups=["..."]` puts a "]" inside it.
	root = re.search(r"^\[node name=\"[^\"]+\"(?![^\n]*parent=)([^\n]*)\]\n((?:[^\[].*\n)*)", text, re.M)
	if root is None:
		return {}
	props = {}
	base = re.search(r'instance=ExtResource\("([^"]+)"\)', root.group(1))
	if base and base.group(1) in resources:
		props.update(root_properties(resources[base.group(1)], seen))
	for line in root.group(2).splitlines():
		match = re.match(r"(\w+) = (.+)", line)
		if match:
			props[match.group(1)] = match.group(2).strip().strip('"').removeprefix('&"').strip('"')
	props["_all_trigger_ids"] = set(re.findall(r'^trigger_id = &"([^"]+)"', text, re.M))
	return props


def exits_of(scene_path):
	props = root_properties(scene_path)
	if not props:
		return None
	open_flags = int(props.get("open_exits", 15))
	exits = {}
	for name, flag in DIRECTIONS.items():
		if not open_flags & flag:
			continue
		exits[name] = {
			"to": props.get(f"{name}_destination_scene", ""),
			"trigger": props.get(f"{name}_trigger_id", DEFAULT_TRIGGER[name]),
			"to_trigger": props.get(f"{name}_destination_trigger_id", DEFAULT_DESTINATION_TRIGGER[name]),
		}
	trigger_ids = {e["trigger"] for e in exits.values()} | props["_all_trigger_ids"]
	return exits, trigger_ids


def room_scene(number):
	return f"res://{MAP_DIR}/room_{number}.tscn"


def layout_table():
	rows = {}
	for line in open(LAYOUT_DOC, encoding="utf-8"):
		cells = [c.strip() for c in line.split("|")]
		if len(cells) < 7 or not re.fullmatch(r"\d\d", cells[1]):
			continue
		doors = {}
		for part in cells[5].split(";"):
			match = re.match(r"\s*(Bắc|Đông|Nam|Tây):\s*(\w+)", part)
			if match:
				target = match.group(2)
				doors[LAYOUT_WORDS[match.group(1)]] = (
					HUB_SCENE if target.lower() == "hub" else room_scene(target.zfill(2))
				)
		rows[cells[1]] = doors
	return rows


def world_map_exits():
	text = open(WORLD_MAP, encoding="utf-8").read()
	result = {}
	for block in text.split("[sub_resource")[1:]:
		scene = re.search(r'scene_path = "([^"]+)"', block)
		if scene is None or "/misty_swamp/map/" not in scene.group(1):
			continue
		exits = dict(
			(MAP_DIRECTION[k], v) for k, v in re.findall(r'^(\d): "([^"]+)"', block, re.M)
		)
		result[scene.group(1)] = exits
	return result


def main():
	os.chdir(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
	wanted = [a.zfill(2) for a in sys.argv[1:]] or sorted(
		f[5:7] for f in os.listdir(MAP_DIR) if re.fullmatch(r"room_\d\d\.tscn", f)
	)
	table = layout_table()
	world = world_map_exits()
	failures = 0

	def report(ok, message, warn=False):
		nonlocal failures
		if not ok:
			failures += 0 if warn else 1
			print(("WARN  " if warn else "FAIL  ") + message)

	for number in wanted:
		scene = room_scene(number)
		parsed = exits_of(scene)
		if parsed is None:
			report(False, f"room_{number}: scene not found")
			continue
		exits, _ = parsed
		for direction, door in exits.items():
			label = f"room_{number} {direction}"
			if not door["to"]:
				report(False, f"{label}: open door has no destination scene")
				continue
			target = exits_of(door["to"])
			if target is None:
				report(False, f"{label}: destination {door['to']} does not exist")
				continue
			target_exits, target_triggers = target
			report(
				door["to_trigger"] in target_triggers,
				f"{label}: destination trigger '{door['to_trigger']}' is not a trigger of "
				f"{door['to'].split('/')[-1]} ({', '.join(sorted(target_triggers))})",
			)
			back = [d for d, e in target_exits.items() if e["to"] == scene]
			report(
				bool(back),
				f"{label} -> {door['to'].split('/')[-1]}: no door there leads back here",
			)
			if back and "/misty_swamp/map/" in door["to"]:
				report(
					OPPOSITE[direction] in back,
					f"{label} -> {door['to'].split('/')[-1]}: comes back through "
					f"{'/'.join(back)}, expected {OPPOSITE[direction]}",
				)
		if number in table:
			expected = table[number]
			actual = {d: e["to"] for d, e in exits.items()}
			report(
				expected == actual,
				f"room_{number}: layout table says {fmt(expected)}, scene has {fmt(actual)}",
			)
		else:
			report(False, f"room_{number}: no row in {LAYOUT_DOC}", warn=True)
		if scene in world:
			actual = {d: e["to"] for d, e in exits.items()}
			report(
				world[scene] == actual,
				f"room_{number}: world map has {fmt(world[scene])}, scene has {fmt(actual)}"
				" (press 'Sync rooms from scenes' on the world map canvas)",
			)
		else:
			report(False, f"room_{number}: not on the world map yet", warn=True)
	print(f"{len(wanted)} rooms checked, {failures} failures")
	sys.exit(1 if failures else 0)


def fmt(exits):
	return ", ".join(f"{d}->{p.split('/')[-1].removesuffix('.tscn')}" for d, p in sorted(exits.items())) or "none"


if __name__ == "__main__":
	main()
