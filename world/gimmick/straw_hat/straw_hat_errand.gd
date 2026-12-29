class_name StrawHatErrand
extends RefCounted
## The scarecrow that lost its field (Misty outskirts, optional). Foxy picks its hat up in room 15
## (LostStrawHat), it hunts her for it, and she hangs the hat on the post in room 31
## (ScarecrowField), where it stands guard from then on.

## The field is won: its chest is due whether or not she hangs the hat.
const FIELD_FLAG := &"misty_straw_hat_field_won"
const HUNG_FLAG := &"misty_straw_hat_hung"

## On while Foxy walks from room 15 to room 31 with the hat. Not saved on purpose: room 15 takes
## the hat back whenever she enters it, so dying, quitting or straying starts the errand over.
static var is_carried := false
