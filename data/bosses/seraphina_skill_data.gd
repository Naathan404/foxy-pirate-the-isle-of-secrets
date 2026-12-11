class_name SeraphinaSkillData
extends BossSkillData
## Tuning parameters for Seraphina's serpent skills and behaviors across phases.

enum Kind {
	COBRA_SLAM,
	COILING_WHIP,
	VENOM_SPIT,
	SPRING_LEAP,
	CLINGING_RING,
	SHED_DECOY,
	VENOMOUS_GAZE,
}

@export var kind: Kind = Kind.COBRA_SLAM
@export_range(1.0, 30.0, 0.25, "suffix:s") var cooldown_seconds: float = 5.0
@export_range(1, 8, 1) var count: int = 1
@export_range(0.5, 25.0, 0.1, "suffix:m") var reach_meters: float = 5.0
@export_range(1.0, 40.0, 0.5, "suffix:m/s") var speed_meters: float = 15.0
@export_range(0.0, 12.0, 0.05, "suffix:s") var secondary_duration: float = 0.0
@export_range(0.0, 360.0, 5.0, "suffix:deg") var arc_degrees: float = 210.0
