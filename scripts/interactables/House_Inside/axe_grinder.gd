extends Interactable

const AXE_GRINDER_UI: PackedScene = preload(
	"res://scenes/ui/interactables/AxeGrinder.tscn"
)


func get_prompt_text() -> String:
	return "Точило\nНажмите, чтобы наточить топор"


func can_interact(actor: Node) -> bool:

	if actor == null:
		return false

	return actor.get_node_or_null(
		"InventoryComponent"
	) is PlayerInventory


func interact(actor: Node) -> void:

	var inventory := actor.get_node_or_null(
		"InventoryComponent"
	) as PlayerInventory

	if inventory == null:
		return

	InterfaceManager.open_ui(
		AXE_GRINDER_UI,
		inventory
	)
