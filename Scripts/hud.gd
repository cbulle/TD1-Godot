extends CanvasLayer

@onready var score_label: Label = $Score
@onready var pv: HBoxContainer = $PV
@onready var damage_flash: ColorRect = $Damage
@onready var game_over: Control = $GameOver
@onready var panel: Control = $GameOver/VBoxContainer
@onready var restart_button: BaseButton = $GameOver/VBoxContainer/Restart
@onready var quit_button: BaseButton = $GameOver/VBoxContainer/Quit

var game_over_tween: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	game_over.process_mode = Node.PROCESS_MODE_ALWAYS
	panel.process_mode = Node.PROCESS_MODE_ALWAYS
	restart_button.process_mode = Node.PROCESS_MODE_ALWAYS
	quit_button.process_mode = Node.PROCESS_MODE_ALWAYS

	if not GameManager.score_changed.is_connected(_on_score_changed):
		GameManager.score_changed.connect(_on_score_changed)
	if not GameManager.player_life_changed.is_connected(_on_player_life_changed):
		GameManager.player_life_changed.connect(_on_player_life_changed)
	if not GameManager.game_over.is_connected(_on_game_over):
		GameManager.game_over.connect(_on_game_over)
	if restart_button and not restart_button.pressed.is_connected(_on_restart_pressed):
		restart_button.pressed.connect(_on_restart_pressed)
	if quit_button and not quit_button.pressed.is_connected(_on_quit_pressed):
		quit_button.pressed.connect(_on_quit_pressed)

	score_label.text = "%06d" % GameManager.score
	game_over.visible = false
	game_over.modulate.a = 0.0
	panel.scale = Vector2.ZERO

func _on_game_over() -> void:
	if game_over.visible:
		return

	game_over.visible = true
	game_over.modulate.a = 0.0
	panel.scale = Vector2.ZERO
	panel.pivot_offset = panel.size / 2.0

	if game_over_tween and game_over_tween.is_running():
		game_over_tween.kill()

	game_over_tween = create_tween().set_parallel(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	game_over_tween.tween_property(game_over, "modulate:a", 1.0, 0.4)
	game_over_tween.tween_property(panel, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _on_score_changed(score: int) -> void:
	score_label.text = "%06d" % score
	score_label.scale = Vector2(1.4, 1.4)
	create_tween().tween_property(score_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_player_life_changed(life: int) -> void:
	damage_flash.color = Color(1.0, 0.0, 0.0, 0.4)
	var flash_tween: Tween = create_tween()
	flash_tween.tween_property(damage_flash, "color:a", 0.0, 0.3)

	for i: int in pv.get_child_count():
		pv.get_child(i).visible = i < life

func _on_restart_pressed() -> void:
	GameManager.restart()

func _on_quit_pressed() -> void:
	get_tree().quit()
