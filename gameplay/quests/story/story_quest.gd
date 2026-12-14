class_name StoryQuest
extends Resource
## One goal of the run: a main objective, a side quest or a rumor about a Tide Pearl.

enum Category { MAIN, SIDE, RUMOR }

## Stable: it names the story flags that record this quest in saves.
@export var id: StringName = &""
@export var category: Category = Category.MAIN
@export var title: String = ""
@export_multiline var description: String = ""
## Rumors only: where Foxy picks up this trail by exploring, completing "Foxy picked up this
## trail at ...". Empty records no source for the quest.
@export var place: String = ""
@export var reward: String = ""
## Room scene the chart points at for this quest; empty when it has no single place.
@export_file("*.tscn") var map_room: String = ""
## Only for rumors whose pearl is not in `map_room` (a secret room): the chart pins this one
## once Foxy has stood there, and never before. Empty means `map_room`.
@export_file("*.tscn") var exact_room: String = ""
## The quest is revealed once this holds.
@export var appears: QuestCondition
## A revealed quest is finished once this holds.
@export var completes: QuestCondition
## The objective card announces and follows the quest only while this holds; until then it
## sits in the Voyage Log alone. Empty means always.
@export var shown_on_hud: QuestCondition
@export var steps: Array[QuestStep] = []
## Optional tally shown as "met / total", such as the five Tide Pearls.
@export var counter: Array[QuestCondition] = []
