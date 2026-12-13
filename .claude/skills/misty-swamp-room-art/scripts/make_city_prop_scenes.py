"""Write one DestructibleProp scene per forgotten-city sprite painted by paint_city_props.py.

Every ruin and household piece of the western Misty Swamp can be broken. Like the rotten
stump they use the still wind material (swingable, amplitude 0), which sorts tall billboards
upright and sinks the base into pond water or mud (water_contact). stone props sound
like stone and may drop a pebble, wooden ones sound like wood and may drop a log. Big pieces
block movement with a box; rubble is walk-through.

Run from the project root after paint_city_props.py:
  python .claude/skills/misty-swamp-room-art/scripts/make_city_prop_scenes.py
"""
from pathlib import Path

from PIL import Image

ART = Path("assets/sprites/biomes/misty_swamp/props/city")
OUT = Path("world/biomes/misty_swamp/objects/city")
GROUND_MARGIN_PX = 24  # paint_city_props.py leaves the ground line this far above the bottom
# Read against the 5-6.5 m melaleuca and the tilted camera, true-to-life sizes look like toys.
SIZE_BOOST = 1.35
STONE, WOOD = 3, 2
PEBBLE = "res://data/items/materials/pebble.tres"
WOOD_LOG = "res://data/items/materials/wood_log.tres"

# name: (height of the sprite in metres, material, hp, movement box (width, depth) or None)
PROPS = {
	"wall_a": (2.6, STONE, 5.0, (2.7, 0.9)),
	"wall_b": (3.0, STONE, 5.0, (2.5, 0.9)),
	"wall_low": (1.5, STONE, 4.0, (2.0, 0.8)),
	"column": (3.4, STONE, 4.0, (1.0, 1.0)),
	"column_short": (2.1, STONE, 3.0, (1.0, 1.0)),
	"column_fallen": (1.1, STONE, 4.0, (3.4, 0.9)),
	"doorway": (3.6, STONE, 6.0, (2.2, 0.9)),
	"well": (2.9, STONE, 5.0, (2.2, 1.2)),
	"stele": (2.6, STONE, 4.0, (1.0, 0.7)),
	"stilt_house": (4.4, WOOD, 6.0, (3.2, 1.6)),
	"fence": (1.5, WOOD, 2.0, (2.8, 0.4)),
	"herb_bed": (1.7, WOOD, 2.0, (2.6, 0.9)),
	"crates": (1.9, WOOD, 3.0, (2.7, 1.0)),
	"tent": (1.8, WOOD, 2.0, (2.8, 1.2)),
	"workbench": (2.4, WOOD, 3.0, (2.6, 0.9)),
	"cradle": (1.4, WOOD, 2.0, (1.8, 0.8)),
	"sickbed": (1.9, WOOD, 3.0, (2.6, 1.0)),
	"lamp_post": (3.2, WOOD, 2.0, (0.4, 0.4)),
	"temple_arch": (5.6, STONE, 8.0, (4.4, 1.2)),
	"rubble": (0.6, STONE, 2.0, None),
	"bookshelf": (3.0, WOOD, 3.0, (2.2, 0.7)),
	"cauldron": (1.9, STONE, 4.0, (2.4, 1.2)),
	"luggage": (1.3, WOOD, 2.0, (2.6, 1.0)),
	"toys": (1.3, WOOD, 2.0, (2.4, 0.8)),
	"cart": (1.7, WOOD, 3.0, (3.2, 1.2)),
	"laundry": (2.4, WOOD, 2.0, None),
	"altar": (1.7, STONE, 5.0, (2.8, 1.2)),
	"root_wall": (3.2, STONE, 6.0, (2.6, 0.9)),
}

TEMPLATE = """[gd_scene format=3]

[ext_resource type="PackedScene" path="res://world/objects/destructible_prop.tscn" id="1_base"]
[ext_resource type="Texture2D" path="res://{art}" id="2_art"]
[ext_resource type="Resource" path="{loot}" id="3_loot"]

[sub_resource type="BoxShape3D" id="HitShape"]
size = Vector3({hit_w:.2f}, {hit_h:.2f}, {hit_d:.2f})
{move_shape}
[node name="{node}" node_paths=PackedStringArray("visual_root", "fragment_source") instance=ExtResource("1_base")]
editor_description = "{desc}"
max_hp = {hp}
sound_material = {sound}
visual_root = NodePath("Visual/Sprite3D")
swingable = true
upright_depth = true
wind_amplitude = 0.0
wind_gust_strength = 0.0
ground_shadow = true
fragment_source = NodePath("Visual/Sprite3D")
fragment_count = {fragments}
fragment_min_size = 0.12
fragment_max_size = 0.3
drop_item = ExtResource("3_loot")
drop_chance = 0.25

[node name="Sprite3D" type="Sprite3D" parent="Visual" index="0"]
offset = Vector2(0, {offset_y:.1f})
pixel_size = {pixel:.6f}
billboard = 1
shaded = true
alpha_cut = 1
texture = ExtResource("2_art")

[node name="CollisionShape3D" parent="HurtBox" index="0"]
position = Vector3(0, {hit_y:.2f}, 0)
shape = SubResource("HitShape")
{move_node}"""


def main():
	OUT.mkdir(parents=True, exist_ok=True)
	for art in sorted(ART.glob("misty_city_*.png")):
		name = art.stem.removeprefix("misty_city_")
		height, sound, hp, box = PROPS[name] if name in PROPS else PROPS[name.removesuffix("_b")]
		width_px, height_px = Image.open(art).size
		height *= SIZE_BOOST
		pixel = height / height_px
		width = width_px * pixel
		hit_h = min(height, 2.2)
		move_shape, move_node = "", ""
		if box is not None:
			move_shape = ('\n[sub_resource type="BoxShape3D" id="MoveShape"]\n'
				f"size = Vector3({box[0] * SIZE_BOOST:.2f}, 1.2, {box[1] * SIZE_BOOST:.2f})\n")
			move_node = ('\n[node name="CollisionShape3D" parent="MovementBody" index="0"]\n'
				"position = Vector3(0, 0.6, 0)\nshape = SubResource(\"MoveShape\")\ndisabled = false\n")
		kind = "stone" if sound == STONE else "wood"
		text = TEMPLATE.format(
			art=art.as_posix(), loot=PEBBLE if sound == STONE else WOOD_LOG,
			node="MistyCity" + "".join(part.title() for part in name.split("_")),
			desc=(f"Forgotten-city {kind} prop of the western Misty Swamp. Breakable; "
				f"{'blocks movement' if box else 'walk-through'}. Art: paint_city_props.py."),
			hp=hp, sound=sound, fragments=10 if hp < 5 else 16,
			hit_w=max(0.6, width * 0.8), hit_h=hit_h, hit_d=max(0.6, box[1] + 0.3 if box else 0.8),
			hit_y=hit_h / 2, offset_y=height_px / 2 - GROUND_MARGIN_PX, pixel=pixel,
			move_shape=move_shape, move_node=move_node)
		path = OUT / f"misty_city_{name}.tscn"
		path.write_text(text, encoding="utf-8", newline="\n")
		print(f"{path} {width:.1f} x {height:.1f} m")


if __name__ == "__main__":
	main()
