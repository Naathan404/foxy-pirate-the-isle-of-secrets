class_name BuffPotion
extends Potion
## Croak's inventory-only drinks; never assigned to either quick-potion socket.

@export_range(1, 90, 1) var strength_percent: int = 20
@export_range(1.0, 3600.0, 1.0) var duration_seconds: float = 10.0
