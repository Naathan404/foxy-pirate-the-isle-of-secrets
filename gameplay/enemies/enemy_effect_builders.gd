extends RefCounted
## Builds the effects that enemies create from script, so that the loading screen can draw them
## once. Kept out of the effect warmup, which loads this file only for a room that needs it:
## naming these classes reads all their scripts, and the first room of a session has no use for
## them.

const WARMUP := preload("res://gameplay/enemies/enemy_effect_warmup.gd")
## Every look but the sea geyser shares one ring and one bolt shader, so one strike covers them.
const LIGHTNING_PROFILE: StormStrikeProfile = preload(
	"res://world/gimmick/storm/profiles/storm_lightning.tres"
)
const BROOD_MARKER_METERS := 1.0
const WARMUP_DUST_COUNT := 4
const WARMUP_RADIUS_METERS := 1.0
const WARMUP_SECONDS := 1.0
## Turns the acid of a vine into an elite one's; see EliteVenomVine.build_pool_config().
const ELITE_ACID := {"snare_slow_ratio": 0.5, "use_thorny_pod": true}


## Returns detached, script-free nodes; effects with static spawners add to `holder` directly.
static func build(effect: WARMUP.Effect, holder: Node3D) -> Array[Node]:
	var nodes: Array[Node] = []
	match effect:
		WARMUP.Effect.VENOM_SHOT:
			nodes = _build_venom_shot(holder)
		WARMUP.Effect.MUSHROOM_SPORES:
			var stream := MushroomSporeStream.new()
			stream.setup({})
			stream.build_warmup_visuals()
			var great_spore := MushroomGreatSpore.new()
			great_spore.setup({})
			great_spore.build_warmup_visuals()
			nodes = [stream, great_spore]
		WARMUP.Effect.MUSHROOM_CLOUD:
			var cloud := MushroomSporeCloud.new()
			cloud.setup(null, 1.0, 1.0, 1.0, 1.0, 0.0)
			cloud.build_warmup_visuals()
			nodes = [cloud]
		WARMUP.Effect.ELITE_CRAB:
			_build_elite_crab(holder)
		WARMUP.Effect.STORM_STRIKE:
			nodes = [StormStrike.build_warmup_visuals(LIGHTNING_PROFILE)]
		WARMUP.Effect.ELITE_FEEDBACK:
			var feedback := EliteFeedback.new()
			feedback.build_warmup_visuals()
			nodes = [feedback]
		WARMUP.Effect.FIREFLY:
			nodes = _build_firefly(holder)
		WARMUP.Effect.ELITE_BARREL:
			nodes = EliteBarrelInkVfx.build_warmup_visuals(holder)
		WARMUP.Effect.MISTY_SKELETON:
			nodes = MistyMist.build_warmup_visuals()
	for node: Node in nodes:
		WARMUP.strip_scripts(node)
	return nodes


## The glow, shots and pools of both kinds of vine, and the dirt of one moving under the ground.
static func _build_venom_shot(holder: Node3D) -> Array[Node]:
	var body := Sprite3D.new()
	body.texture = VenomVineVfx.PARTICLE_SHEET
	var glow := ShaderMaterial.new()
	glow.shader = VenomVine.GLOW_SHADER
	body.material_overlay = glow
	var nodes: Array[Node] = [body]
	var at := holder.global_position
	for acid: Dictionary in [{}, ELITE_ACID]:
		var shot := VenomPoolProjectile.new()
		shot.setup(null, CombatTeams.ENEMY, at, at, WARMUP_SECONDS, WARMUP_RADIUS_METERS, 0.0, acid)
		shot.build_warmup_visuals()
		var pool := VenomAcidPool.new()
		pool.setup(
			null, CombatTeams.ENEMY, WARMUP_RADIUS_METERS, WARMUP_SECONDS, WARMUP_SECONDS, 0.0, acid
		)
		pool.build_warmup_visuals()
		nodes.append_array([shot, pool])
		VenomVineVfx.spawn_muzzle_flash(holder, at, Vector3.FORWARD, 0.0, not acid.is_empty())
	VenomVineVfx.spawn_dirt_dust_burst(holder, "WarmupDust", at, Vector3.UP, WARMUP_DUST_COUNT)
	VenomVineVfx.spawn_burrow_pit(
		holder, at, WARMUP_RADIUS_METERS, WARMUP_SECONDS, WARMUP_SECONDS
	)
	VenomVineVfx.spawn_tunnel_trail_dot(holder, at)
	return nodes


static func _build_firefly(holder: Node3D) -> Array[Node]:
	var at := holder.global_position
	var body := Sprite3D.new()
	body.texture = FireflyVfx.SPARK_MOTE_TEXTURE
	holder.add_child(body)
	# The rig puts the glow of the lantern over the body.
	FireflyVfx.setup_lantern_rig(holder, body, Color.WHITE, 0.0)
	FireflyVfx.create_ground_shadow(holder, 0.0)
	FireflyVfx.create_air_charge_ring(holder)
	FireflyVfx.spawn_blast_vfx(holder, at, WARMUP_RADIUS_METERS)
	var mote := FireflyEmberMote.new()
	mote.build_warmup_visuals()
	var field := FireflyPollenField.new()
	field.build_warmup_visuals()
	return [mote, field]


## The brood ring, the red slam ring and the shell burst of an elite crab, all added to `holder`
## directly.
static func _build_elite_crab(holder: Node3D) -> void:
	CrabBroodVfx.create_marker(holder, holder.global_position, BROOD_MARKER_METERS)
	var slam := CrabBroodVfx.create_marker(holder, holder.global_position, BROOD_MARKER_METERS)
	(slam.material_override as ShaderMaterial).shader = EliteCrabCharge.SLAM_WARNING_SHADER
	# The burst frees itself after a moment and hurts no one.
	CrabBroodVfx.burst(holder, holder.global_position)
