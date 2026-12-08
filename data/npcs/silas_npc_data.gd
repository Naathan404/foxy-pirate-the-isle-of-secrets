class_name SilasNpcData
extends NpcData

## Merchant-specific dialogue configuration. Silas stays at the scene's spawn position.

@export_group("Silas Dialogue")
@export_file("*.dtl") var greeting_timeline: String
@export_file("*.dtl") var farewell_timeline: String
## Goodbye after the very first shop visit: sends Foxy off to explore.
@export_file("*.dtl") var first_farewell_timeline: String
## Said once, on the first visit after Captain Blubberbeard has fallen.
@export_file("*.dtl") var captain_fallen_timeline: String
@export_group("Welcome Charm")
## Said after the first shop visit, before the welcome Charm choice appears.
@export_file("*.dtl") var welcome_charm_timeline: String
## Said once Foxy has picked: how to equip it and what to watch for.
@export_file("*.dtl") var welcome_charm_equip_timeline: String
## The Charms Silas lets Foxy pick one from as a first-meeting gift.
@export var welcome_charms: Array[CharmData] = []
@export_group("Silas Dialogue")
## Session shuffle bags use these pools; the single timelines remain fallbacks.
@export_file("*.dtl") var returning_timelines: Array[String] = []
@export_file("*.dtl") var shipment_timelines: Array[String] = []
@export_file("*.dtl") var farewell_timelines: Array[String] = []
