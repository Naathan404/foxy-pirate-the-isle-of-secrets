extends RefCounted
## Builds one of every look the charm effects make, so the loading screen can draw them once
## and the renderer compiles their shaders and particle programs before the first cast.
##
## Presentation only: nothing here deals damage, plays sound or shakes the screen. Effects with
## their own spawners are added to `holder` directly; the rest are returned for the caller.

const SCENE_PATHS: PackedStringArray = [
	"res://gameplay/charms/active/devil_contract_particles.tscn",
	"res://gameplay/charms/active/glacial_spike.tscn",
	"res://gameplay/charms/active/dead_mans_anchor_marker.tscn",
	"res://gameplay/charms/passive/sea_phantom_flame.tscn",
	"res://assets/vfx/charm_direction_indicator/charm_direction_indicator.tscn",
	"res://assets/vfx/charm_target_indicator/charm_target_indicator.tscn",
]
const KRAKEN_TENTACLE_SCENE_PATH := "res://gameplay/charms/active/kraken_tentacle.tscn"
const TENTACLE_NODE_NAME := "Flesh"
## Sprite sheets that CharmSpriteVfx plays: the Buckshot Salvo shot and the Tide Grapple hook.
const SPRITE_SHEET_PATHS: PackedStringArray = [
	"res://assets/sprites/effects/charms/buckshot_projectile.png",
	"res://assets/sprites/effects/charms/tide_hook.png",
]
const BLAST_RADIUS_METERS := 1.0
## Long enough that no warmup effect frees itself before it has been drawn.
const EFFECT_SECONDS := 2.0
const SPRITE_WIDTH_METERS := 1.0
const FISSURE_STEP_METERS := 1.0
const FISSURE_REVEAL_SECONDS := 0.1
const FISSURE_POINTS := 3


## `holder` must be in the tree, with `player` as the source of Foxy's cast sprite.
static func build(holder: Node3D, player: Node3D) -> Array[Node]:
	var nodes: Array[Node] = []
	for path: String in SCENE_PATHS:
		var node := (load(path) as PackedScene).instantiate()
		_strip_scripts(node)
		nodes.append(node)
	for node: Node in player.find_children("*", "CharmCastAnimator", true, false):
		var sprite := (node as CharmCastAnimator).get_warmup_sprite()
		if sprite != null:
			nodes.append(sprite)
	_spawn_blasts(holder)
	_spawn_flashes(holder)
	_spawn_kraken(holder)
	_spawn_tide_grapple(holder)
	ChaosMotesVfx.spawn(holder, holder, holder, CharmVfx.TIDE)
	return nodes


## Every blast kind: each brings its own wisps, debris and sprite, and the particle programs
## differ by emission shape, so one blast would leave the others to compile mid-fight.
static func _spawn_blasts(holder: Node3D) -> void:
	for kind: CharmBlastVfx.Kind in CharmBlastVfx.Kind.values():
		var blast := CharmBlastVfx.charge(
			holder, holder.global_position, kind, BLAST_RADIUS_METERS, CharmVfx.GOLD
		)
		blast.detonate()


## The flash and ground mark every skill shares, and the sprite sheets of the projectiles.
static func _spawn_flashes(holder: Node3D) -> void:
	CharmVfx.spawn(
		holder, holder.global_position, CharmVfx.GOLD, 1.0, EFFECT_SECONDS, CharmVfx.Style.IMPACT
	)
	for path: String in SPRITE_SHEET_PATHS:
		CharmSpriteVfx.spawn(
			holder,
			holder.global_position,
			load(path) as Texture2D,
			0,
			SPRITE_WIDTH_METERS,
			EFFECT_SECONDS,
			Vector3.ZERO,
			true
		)


## The tentacle builds its ribbon from script, so its scene keeps the mesh script and draws one
## fully grown tentacle; its own script, which needs a charm definition, is dropped.
static func _spawn_kraken(holder: Node3D) -> void:
	var tentacle := (load(KRAKEN_TENTACLE_SCENE_PATH) as PackedScene).instantiate()
	var flesh := tentacle.get_node(TENTACLE_NODE_NAME) as KrakenTentacleMesh
	tentacle.set_script(null)
	holder.add_child(tentacle)
	flesh.growth = 1.0
	flesh.rebuild()
	var path := PackedVector3Array()
	for index in FISSURE_POINTS:
		path.append(holder.global_position + Vector3.RIGHT * FISSURE_STEP_METERS * index)
	KrakenFissure.spawn(holder, path, FISSURE_REVEAL_SECONDS)


## Tide Grapple finds the node that holds its splashes two levels up, so it gets a middle node.
static func _spawn_tide_grapple(holder: Node3D) -> void:
	var middle := Node3D.new()
	holder.add_child(middle)
	var grapple := TideGrappleFx.new()
	middle.add_child(grapple)
	grapple.build_warmup_visuals()


static func _strip_scripts(node: Node) -> void:
	for child: Node in node.get_children():
		_strip_scripts(child)
	node.set_script(null)
