class_name QuestStep
extends Resource
## One line of a quest's checklist.

@export var text: String = ""
@export var done: QuestCondition
## Optional. Until the step is done, the chart circles the area around this room in gold, and pins
## the room itself once Foxy has stood there.
@export_file("*.tscn") var clue_room: String = ""
## Optional. The clue, and the step in the Voyage Log, stay hidden until this holds.
@export var known: QuestCondition
