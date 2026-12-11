class_name Potion
extends BaseItem

enum Kind { HEALTH, STAMINA, DUAL_ESSENCE, IRONSKIN, HASTE, FRUGALITY, REJUVENATION }
enum Size { SMALL, LARGE }

@export var potion_kind: Kind = Kind.HEALTH
@export var potion_size: Size = Size.LARGE
