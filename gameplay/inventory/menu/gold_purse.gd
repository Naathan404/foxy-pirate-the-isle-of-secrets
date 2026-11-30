class_name InventoryGoldPurse
extends PanelContainer
## The Gold Foxy carries, shown on every tab of the pause menu. The shared wallet stays the
## only owner of the balance; it is read again each time the menu refreshes.

@onready var _amount: Label = %Amount


func refresh() -> void:
	# Looked up every time: a new run replaces the wallet object.
	var wallet: GoldWallet = get_node("/root/GameManager").gold_wallet
	_amount.text = str(wallet.get_balance())
