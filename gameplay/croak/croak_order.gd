class_name CroakOrder
extends RefCounted
## Madame Croak's first errand: she only lends out her cauldron after Foxy has brought the
## ingredients for the brew she left unfinished. What she asks for is in CroakCatalog.
## Then she asks for a mist lotus from room 16; sending it to her earns her formula book.

const GIVEN_FLAG := &"croak_order_given"
const DONE_FLAG := &"croak_order_done"
const LOTUS_ASKED_FLAG := &"croak_lotus_asked"
const LOTUS_PICKED_FLAG := &"croak_lotus_picked"
## Pico has taken the lotus and is on his way to her.
const LOTUS_SENT_FLAG := &"croak_lotus_sent"


## Runs from before this errand existed never got it, so their cauldron stays open.
static func is_open(session: Node) -> bool:
	return session.has_story_flag(GIVEN_FLAG) and not session.has_story_flag(DONE_FLAG)


## Her first errand is behind her and she has not mentioned the lotus yet.
static func wants_lotus(session: Node) -> bool:
	return session.has_story_flag(DONE_FLAG) and not session.has_story_flag(LOTUS_ASKED_FLAG)


## The first ingredient Foxy is still short of; null once she carries them all.
static func first_missing(wanted: Dictionary[BaseItem, int], bag: Inventory) -> BaseItem:
	for item: BaseItem in wanted:
		if not bag.has_item(item.item_id, wanted[item]):
			return item
	return null


## Takes everything at once, or nothing at all.
static func hand_over(wanted: Dictionary[BaseItem, int], bag: Inventory, session: Node) -> bool:
	if first_missing(wanted, bag) != null:
		return false
	for item: BaseItem in wanted:
		bag.remove_item(item.item_id, wanted[item])
	session.set_story_flag(DONE_FLAG)
	return true
