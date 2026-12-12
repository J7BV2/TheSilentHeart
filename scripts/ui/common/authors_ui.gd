extends Control


@onready var cancel_button: Button = (
	$CenterContainer/Window/CancelButton
)


func _ready() -> void:

	process_mode = Node.PROCESS_MODE_WHEN_PAUSED

	cancel_button.pressed.connect(
		_on_cancel_pressed
	)


func _on_cancel_pressed() -> void:

	InterfaceManager.pop_ui()
