"""Push the district looks of themes.json into the finished rooms, without rebuilding them.

Rewrites only three things of each room: the colour/weather keys of its `MistyRoomLook` node,
the colours and drift of its `ambient_fog` nodes, and the `ground` parameters of its ground
material. Ground pictures, props, enemies, gimmicks and doors are never touched, so it is safe
on rooms edited by hand. A layout's own `look` keys still win over its theme.

python apply_theme_look.py [--check] [room ...]      (default: every room with a theme `weather`)
"""
import json
import re
import sys
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parent
PROJECT = SCRIPTS.parents[3]
BIOME = PROJECT / "world/biomes/misty_swamp"
THEMES = json.loads((SCRIPTS / "themes.json").read_text(encoding="utf-8"))


def gd_value(value):
	if not isinstance(value, list):
		return str(value)
	if len(value) == 2:
		return "Vector2(%s, %s)" % tuple(value)
	parts = list(value) + ([1] if len(value) == 3 else [])
	return "Color(%s)" % ", ".join(str(part) for part in parts)


def set_keys(section, values):
	"""Replace `key = ...` lines of one .tscn/.tres section, adding the missing ones."""
	body = section.rstrip("\n")
	tail = section[len(body):]
	for key, value in values.items():
		line = f"{key} = {gd_value(value)}"
		pattern = re.compile(rf"^{re.escape(key)} = .*$", re.M)
		if pattern.search(body):
			body = pattern.sub(lambda _match: line, body, count=1)
		else:
			body += "\n" + line
	return body + tail


def room_files(room):
	return (
		BIOME / f"map/room_{room}.tscn",
		BIOME / f"ground/misty_swamp_room_{room}_ground.tres",
		SCRIPTS / f"layouts/room_{room}.json",
	)


def restyle(room):
	scene_path, material_path, layout_path = room_files(room)
	layout = json.loads(layout_path.read_text(encoding="utf-8"))
	theme = THEMES[layout["theme"]]
	look = {**theme["look"], **layout.get("look", {})}
	scene = scene_path.read_bytes().decode("utf-8")
	fog_ids = re.findall(r'path="[^"]*/ambient_fog_cloud\.tscn" id="([^"]+)"', scene)
	sections = re.split(r"(?m)^(?=\[)", scene)
	for index, section in enumerate(sections):
		header = section.split("\n", 1)[0]
		if header.startswith('[node name="MistyRoomLook"'):
			sections[index] = set_keys(section, look)
		elif any(f'instance=ExtResource("{fog_id}")' in header for fog_id in fog_ids):
			sections[index] = set_keys(section, theme.get("fog_appearance", {}))
	material = material_path.read_bytes().decode("utf-8")
	ground = {f"shader_parameter/{key}": value for key, value in theme.get("ground", {}).items()}
	return {
		scene_path: (scene, "".join(sections)),
		material_path: (material, set_keys(material, ground)),
	}


def main():
	args = sys.argv[1:]
	check = "--check" in args
	rooms = [arg for arg in args if arg != "--check"]
	if not rooms:
		for path in sorted((SCRIPTS / "layouts").glob("room_*.json")):
			theme = json.loads(path.read_text(encoding="utf-8")).get("theme")
			if "weather" in THEMES.get(theme, {}).get("look", {}):
				rooms.append(path.stem[-2:])
	stale = []
	for room in rooms:
		for path, (before, after) in restyle(room).items():
			if before == after:
				continue
			stale.append(path.name)
			if not check:
				path.write_bytes(after.encode("utf-8"))
	print(f"{len(rooms)} rooms, {len(stale)} files {'out of date' if check else 'updated'}")
	for name in stale:
		print(" ", name)
	return 1 if check and stale else 0


if __name__ == "__main__":
	sys.exit(main())
