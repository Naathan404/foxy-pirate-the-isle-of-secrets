class_name SilasNpcData
extends NpcData

## Merchant-specific dialogue configuration. Silas stays at the scene's spawn position.

@export_group("Silas Dialogue")
@export_file("*.dtl") var greeting_timeline: String
@export_file("*.dtl") var farewell_timeline: String
## Goodbye after the very first shop visit: sends Foxy off to explore.
@export_file("*.dtl") var first_farewell_timeline: String
## Session shuffle bags use these pools; the single timelines remain fallbacks.
@export_file("*.dtl") var returning_timelines: Array[String] = []
@export_file("*.dtl") var shipment_timelines: Array[String] = []
@export_file("*.dtl") var farewell_timelines: Array[String] = []
