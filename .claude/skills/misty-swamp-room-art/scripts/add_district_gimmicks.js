// Writes the district gimmicks of docs/world/misty_district_gimmicks.md into Misty room scenes.
// Input: district_gimmicks.json next to this file. Every node it writes is named District*
// (or sits under one), so running it again first removes its earlier output; nodes the room
// already had are never touched. Run from the repo root:
//   node .claude/skills/misty-swamp-room-art/scripts/add_district_gimmicks.js [room ...]
// Then re-probe and rebuild the room so trees and ponds keep clear of the new pieces.
"use strict";
const fs = require("fs");
const path = require("path");

const MAP = "world/biomes/misty_swamp/map/";
const LAYOUTS = path.join(__dirname, "layouts");
const SURFACE_Y = { large: 0.2941122, medium: 0.252, horizontal: 0.252, vertical: 0.252 };
const SCENES = {
	gale_bulb: "res://world/gimmick/swamp_flora/gale_bulb.tscn",
	blast_gourd: "res://world/gimmick/swamp_flora/blast_gourd.tscn",
	luminous_bloom: "res://world/gimmick/swamp_flora/luminous_bloom.tscn",
	fog_lantern: "res://world/gimmick/misty_mechanisms/misty_fog_lantern.tscn",
	dense_fog: "res://world/gimmick/fog/dense_fog_zone.tscn",
	lightning_rod: "res://world/gimmick/storm/lightning_rod.tscn",
	coffin: "res://world/gimmick/misty_mechanisms/misty_shove_coffin.tscn",
	blood_vent: "res://world/gimmick/misty_mechanisms/misty_blood_vent.tscn",
	blood_rock: "res://world/gimmick/misty_mechanisms/misty_blood_rock.tscn",
	blood_tide: "res://world/gimmick/misty_mechanisms/misty_blood_tide.tscn",
	mud_hand: "res://world/gimmick/misty_mechanisms/misty_mud_hand.tscn",
	spear_lane: "res://world/gimmick/misty_mechanisms/misty_spear_lane.tscn",
	root_wall: "res://world/gimmick/misty_mechanisms/misty_root_wall.tscn",
	spore_sac: "res://world/gimmick/misty_mechanisms/misty_spore_sac.tscn",
	dye_vat: "res://world/gimmick/misty_mechanisms/misty_dye_vat.tscn",
	grey_veil: "res://world/gimmick/misty_mechanisms/misty_grey_veil.tscn",
	scarecrow: "res://world/gimmick/misty_mechanisms/misty_scarecrow.tscn",
	bounce_mushroom: "res://world/gimmick/misty_mechanisms/misty_bounce_mushroom.tscn",
	anchor_bell: "res://world/gimmick/misty_mechanisms/misty_anchor_bell.tscn",
	ghost_order: "res://world/gimmick/misty_mechanisms/misty_ghost_order.tscn",
	dye_vat_red: "res://world/gimmick/misty_mechanisms/misty_dye_vat_red.tscn",
	dye_vat_green: "res://world/gimmick/misty_mechanisms/misty_dye_vat_green.tscn",
	dye_vat_teal: "res://world/gimmick/misty_mechanisms/misty_dye_vat_teal.tscn",
	mirror: "res://world/gimmick/misty_mechanisms/misty_mirror.tscn",
	mirror_beam: "res://world/gimmick/misty_mechanisms/misty_mirror_beam.tscn",
	cloaked_statue: "res://world/gimmick/misty_mechanisms/misty_cloaked_statue.tscn",
	bird_statue: "res://world/gimmick/misty_mechanisms/misty_bird_statue.tscn",
	bird_chorus: "res://world/gimmick/misty_mechanisms/misty_bird_chorus.tscn",
	flood_plot: "res://world/gimmick/misty_mechanisms/misty_flood_plot.tscn",
	sluice_gate: "res://world/gimmick/misty_mechanisms/misty_sluice_gate.tscn",
	raft_line: "res://world/gimmick/misty_mechanisms/misty_raft_line.tscn",
	winch: "res://world/gimmick/misty_mechanisms/misty_winch.tscn",
	sunbeam: "res://world/gimmick/misty_mechanisms/misty_sunbeam.tscn",
	paper_lantern: "res://world/gimmick/misty_mechanisms/misty_paper_lantern.tscn",
	lantern_festival: "res://world/gimmick/misty_mechanisms/misty_lantern_festival.tscn",
	hide_haystack: "res://world/gimmick/misty_mechanisms/misty_hide_haystack.tscn",
	rest_bench: "res://world/gimmick/misty_mechanisms/misty_rest_bench.tscn",
	dugout: "res://world/gimmick/misty_mechanisms/misty_dugout.tscn",
	ghost_haulers: "res://world/gimmick/misty_mechanisms/misty_ghost_haulers.tscn",
	clear_pool: "res://world/gimmick/misty_mechanisms/misty_clear_pool.tscn",
	shooting_gallery: "res://world/gimmick/misty_mechanisms/misty_shooting_gallery.tscn",
	regrow_hedge: "res://world/gimmick/misty_mechanisms/misty_regrow_hedge.tscn",
	falling_tree: "res://world/gimmick/misty_mechanisms/misty_falling_tree.tscn",
	mud_zone: "res://world/gimmick/mud/mud_zone.tscn",
	firework_crate: "res://world/gimmick/misty_mechanisms/misty_firework_crate.tscn",
};
const DIRECTOR = "res://world/gimmick/storm/storm_director.gd";
const PROFILES = "res://world/gimmick/storm/profiles/";
const TARGETING = { around_player: 0, rods: 1, pattern: 2 };

const config = JSON.parse(fs.readFileSync(path.join(__dirname, "district_gimmicks.json"), "utf8"));
const only = process.argv.slice(2);

// yaw in degrees about Y. The rows written here turn the node by -yaw, so its local +Z
// points along (-sin, 0, cos): the opposite sign of a layout `bridges` yaw.
function transform(x, y, z, yaw = 0) {
	const r = (yaw * Math.PI) / 180;
	const c = +Math.cos(r).toFixed(6);
	const s = +Math.sin(r).toFixed(6);
	return `transform = Transform3D(${c}, 0, ${-s}, 0, 1, 0, ${s}, 0, ${c}, ${x}, ${y}, ${z})`;
}

function value(v) {
	if (typeof v === "string") return v;
	if (Array.isArray(v)) return `Vector2(${v[0]}, ${v[1]})`;
	return String(v);
}

function stripOld(blocks) {
	// Only node blocks are dropped whole. Resource lines go one by one: a block can hold other
	// resources glued under ours with no blank line, and those must stay.
	const ours = (header) => /node name="District/.test(header) && /parent="\."/.test(header)
		|| /parent="District/.test(header);
	return blocks.filter((block) => !ours(block.split("\n")[0]))
		.map((block) => block.split("\n").filter((line) => !/id="district_/.test(line)).join("\n"))
		.filter((block) => block.trim() !== "");
}

function build(room, spec) {
	const layout = JSON.parse(fs.readFileSync(path.join(LAYOUTS, `room_${room}.json`), "utf8"));
	const y = SURFACE_Y[layout.base || "large"];
	const resources = new Map();
	const use = (key, type, resPath) => {
		resources.set(key, `[ext_resource type="${type}" path="${resPath}" id="district_${key}"]`);
		return `ExtResource("district_${key}")`;
	};
	const nodes = [];
	if (spec.pieces && spec.pieces.length) {
		nodes.push(`[node name="DistrictGimmicks" type="Node3D" parent="."]\neditor_description = "${spec.note || "District gimmicks"} (add_district_gimmicks.js)."\n`);
		for (const piece of spec.pieces) {
			const paths = Object.keys(piece.paths || {});
			const nodePaths = paths.length ? ` node_paths=PackedStringArray(${paths.map((p) => `"${p}"`).join(", ")})` : "";
			const lines = [`[node name="${piece.name}" parent="DistrictGimmicks"${nodePaths} instance=${use(piece.kind, "PackedScene", SCENES[piece.kind])}]`,
				transform(piece.at[0], y, piece.at[1], piece.yaw || 0)];
			for (const [k, v] of Object.entries(piece.set || {})) lines.push(`${k} = ${value(v)}`);
			for (const [k, v] of Object.entries(piece.paths || {})) {
				const list = Array.isArray(v) ? `[${v.map((p) => `NodePath("${p}")`).join(", ")}]` : `NodePath("${v}")`;
				lines.push(`${k} = ${list}`);
			}
			nodes.push(lines.join("\n") + "\n");
		}
	}
	if (spec.storm) {
		const storm = spec.storm;
		const paths = [];
		const lines = [];
		if (storm.pattern) {
			nodes.push(`[node name="DistrictVents" type="Node3D" parent="."]\neditor_description = "Vents of the district hazard. Each child group erupts together, in order."\n`);
			storm.pattern.forEach((group, g) => {
				nodes.push(`[node name="Beat${g + 1}" type="Node3D" parent="DistrictVents"]\n`);
				group.forEach((p, i) => nodes.push(`[node name="Vent${i + 1}" type="Marker3D" parent="DistrictVents/Beat${g + 1}"]\n${transform(p[0], y, p[1])}\n`));
			});
			paths.push("pattern_groups");
			lines.push(`pattern_groups = [${storm.pattern.map((_, g) => `NodePath("../DistrictVents/Beat${g + 1}")`).join(", ")}]`);
		}
		if (storm.stage) {
			paths.push("stage");
			lines.push(`stage = NodePath("../${storm.stage}")`);
			if (storm.first_wave) lines.push(`first_wave = ${storm.first_wave}`);
		}
		if (storm.rods) {
			paths.push("rods");
			lines.push(`rods = [${storm.rods.map((r) => `NodePath("../DistrictGimmicks/${r}")`).join(", ")}]`);
		}
		const header = `[node name="DistrictStorm" type="Node3D" parent="."${paths.length ? ` node_paths=PackedStringArray(${paths.map((p) => `"${p}"`).join(", ")})` : ""}]`;
		const body = [header, `editor_description = "${storm.note}"`,
			`script = ${use("storm_director", "Script", DIRECTOR)}`,
			`profile = ${use("profile_" + storm.profile, "Resource", PROFILES + storm.profile + ".tres")}`,
			`targeting = ${TARGETING[storm.targeting]}`];
		if (storm.stage) body.push("autostart = false");
		for (const [k, v] of Object.entries(storm.set || {})) body.push(`${k} = ${value(v)}`);
		nodes.push(body.concat(lines).join("\n") + "\n");
	}
	return { resources: [...resources.values()], nodes };
}

for (const [room, spec] of Object.entries(config.rooms)) {
	if (only.length && !only.includes(room)) continue;
	const file = `${MAP}room_${room}.tscn`;
	let blocks = fs.readFileSync(file, "utf8").replace(/\n+$/, "").split(/\n\n(?=\[)/);
	blocks = stripOld(blocks);
	const { resources, nodes } = build(room, spec);
	const lastResource = blocks.map((b) => b.startsWith("[ext_resource")).lastIndexOf(true);
	const resourceBlock = blocks[lastResource].split("\n");
	blocks[lastResource] = resourceBlock.concat(resources).join("\n");
	// Content goes before the builder's generated groups (Forest...) or the editable list.
	let insertAt = blocks.findIndex((b) => /^\[node name="(Forest|Backdrop)" type="Node3D" parent="\."\]/.test(b));
	if (insertAt < 0) insertAt = blocks.findIndex((b) => b.startsWith("[editable path"));
	if (insertAt < 0) insertAt = blocks.length;
	blocks.splice(insertAt, 0, ...nodes.map((n) => n.replace(/\n+$/, "")));
	fs.writeFileSync(file, blocks.join("\n\n") + "\n");
	console.log(`room_${room}: ${resources.length} resources, ${nodes.length} nodes`);
}
