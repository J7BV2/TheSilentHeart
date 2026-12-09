extends Interactable


const SIGN_UI_SCENE: PackedScene = preload(
	"res://scenes/ui/interactables/Sign.tscn"
)


func get_prompt_text() -> String:

	return "Нажмите, чтобы пойти за ресурсами"


func interact(_actor: Node) -> void:

	if is_instance_valid(InterfaceManager.current_ui):
		return

	InterfaceManager.open_ui(
		SIGN_UI_SCENE
	)
