class_name SilasParcelState
extends RefCounted
## What the save keeps about Silas's sealed crates. `seed_value` and `total_opened` decide what
## the next crate holds, so reloading a save cannot reroll it.

## Largest seed that survives a round trip through a JSON number.
const MAX_SEED := 0x7fffffff

## Bit N is set once crate N of the current shipment is open.
var opened_mask := 0
## Crates opened since the last Charm came out of one.
var crates_without_charm := 0
var total_opened := 0
var seed_value := 0


func is_opened(index: int) -> bool:
	return opened_mask & (1 << index) != 0


func mark_opened(index: int) -> void:
	opened_mask |= 1 << index
	total_opened += 1


## A restock brings sealed crates again; the Charm guarantee keeps counting.
func new_shipment() -> void:
	opened_mask = 0


func get_roll_seed() -> int:
	if seed_value == 0:
		seed_value = randi_range(1, MAX_SEED)
	return hash([seed_value, total_opened])


func to_data() -> Dictionary:
	return {
		"opened_mask": opened_mask,
		"crates_without_charm": crates_without_charm,
		"total_opened": total_opened,
		"seed": seed_value,
	}


## Older saves have no crate data and start fresh.
func apply(data: Variant) -> void:
	var saved: Dictionary = data if data is Dictionary else {}
	opened_mask = int(saved.get("opened_mask", 0))
	crates_without_charm = int(saved.get("crates_without_charm", 0))
	total_opened = int(saved.get("total_opened", 0))
	seed_value = int(saved.get("seed", 0))
