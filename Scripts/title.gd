extends Control

@export_file("*.tscn") var game_scene_path: String

@onready var background: ColorRect = $Background
@onready var box: VBoxContainer = $VBoxContainer
@onready var title_label: Label = $VBoxContainer/Label
@onready var play_button: BaseButton = $VBoxContainer/Play
@onready var quit_button: BaseButton = $VBoxContainer/Quit

func _ready() -> void:
	GameManager.reset_state()

	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	for node: Control in [box, play_button, quit_button]:
		node.process_mode = Node.PROCESS_MODE_INHERIT

	_reconnect(play_button, _on_play_pressed)
	_reconnect(quit_button, _on_quit_pressed)

	box.scale = Vector2.ZERO
	await get_tree().process_frame
	box.pivot_offset = box.size / 2.0
	create_tween().tween_property(box, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	title_label.pivot_offset = title_label.size / 2.0
	var pulse: Tween = create_tween().set_loops()
	pulse.tween_property(title_label, "scale", Vector2(1.08, 1.08), 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse.tween_property(title_label, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _reconnect(button: BaseButton, callback: Callable) -> void:
	for connection: Dictionary in button.pressed.get_connections():
		button.pressed.disconnect(connection["callable"])
	button.pressed.connect(callback)

func _on_play_pressed() -> void:
	if game_scene_path.is_empty():
		push_warning("Choisis la scène du jeu dans 'Game Scene Path' (inspecteur du nœud Title)")
		return
	GameManager.reset_state()
	get_tree().change_scene_to_file(game_scene_path)

func _on_quit_pressed() -> void:
	get_tree().quit()
