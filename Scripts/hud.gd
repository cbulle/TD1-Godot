extends CanvasLayer

@export var ui_font: Font
@export var announce_sound: AudioStream
@export_file("*.tscn") var title_scene_path: String
@export var level_colors: Array[Color] = [Color.WHITE, Color(1.0, 0.75, 0.15), Color(1.0, 0.3, 0.25)]

@onready var score_label: Label = $Score
@onready var pv: HBoxContainer = $PV
@onready var damage_flash: ColorRect = $Damage
@onready var game_over: Control = $GameOver
@onready var panel: Control = $GameOver/VBoxContainer
@onready var restart_button: BaseButton = $GameOver/VBoxContainer/Restart
@onready var quit_button: BaseButton = $GameOver/VBoxContainer/Quit
@onready var pause_menu: Control = $Pause
@onready var pause_panel: Control = $Pause/VBoxContainer
@onready var resume_button: BaseButton = $Pause/VBoxContainer/Resume
@onready var menu_button: BaseButton = $Pause/VBoxContainer/Menu
@onready var pause_quit_button: BaseButton = $Pause/VBoxContainer/Quit

var game_over_tween: Tween
var announce_tween: Tween
var pause_tween: Tween
var announce_label: Label
var announce_player: AudioStreamPlayer
var pause_button: Button
var last_life: int

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for node: Control in [game_over, panel, restart_button, quit_button, pause_menu, pause_panel, resume_button, menu_button, pause_quit_button]:
		node.process_mode = Node.PROCESS_MODE_ALWAYS

	if not GameManager.score_changed.is_connected(_on_score_changed):
		GameManager.score_changed.connect(_on_score_changed)
	if not GameManager.player_life_changed.is_connected(_on_player_life_changed):
		GameManager.player_life_changed.connect(_on_player_life_changed)
	if not GameManager.game_over.is_connected(_on_game_over):
		GameManager.game_over.connect(_on_game_over)
	if not GameManager.difficulty_changed.is_connected(_on_difficulty_changed):
		GameManager.difficulty_changed.connect(_on_difficulty_changed)

	_reconnect(restart_button, _on_restart_pressed)
	_reconnect(quit_button, _on_quit_pressed)
	_reconnect(resume_button, toggle_pause)
	_reconnect(menu_button, _on_menu_pressed)
	_reconnect(pause_quit_button, _on_quit_pressed)

	score_label.text = "%06d" % GameManager.score
	last_life = pv.get_child_count()
	game_over.visible = false
	game_over.modulate.a = 0.0
	panel.scale = Vector2.ZERO
	pause_menu.visible = false

	_setup_announce()
	_setup_pause_button()

func _reconnect(button: BaseButton, callback: Callable) -> void:
	for connection: Dictionary in button.pressed.get_connections():
		button.pressed.disconnect(connection["callable"])
	button.pressed.connect(callback)

func _setup_announce() -> void:
	announce_label = Label.new()
	announce_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	announce_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	announce_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	announce_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if ui_font:
		announce_label.add_theme_font_override("font", ui_font)
	announce_label.add_theme_font_size_override("font_size", 44)
	announce_label.add_theme_color_override("font_outline_color", Color.BLACK)
	announce_label.add_theme_constant_override("outline_size", 10)
	announce_label.visible = false
	add_child(announce_label)
	announce_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	announce_label.offset_bottom = -280.0

	announce_player = AudioStreamPlayer.new()
	announce_player.stream = announce_sound
	add_child(announce_player)

func _on_difficulty_changed(level: int) -> void:
	if GameManager.is_game_over:
		return
	var level_name: String = GameManager.DIFFICULTIES[level]["name"]
	announce_label.text = "NIVEAU %s !" % level_name.to_upper()
	if not level_colors.is_empty():
		announce_label.add_theme_color_override("font_color", level_colors[clampi(level, 0, level_colors.size() - 1)])
	announce_label.pivot_offset = announce_label.size / 2.0
	announce_label.scale = Vector2.ZERO
	announce_label.modulate.a = 1.0
	announce_label.visible = true

	if announce_tween and announce_tween.is_running():
		announce_tween.kill()
	announce_tween = create_tween()
	announce_tween.tween_property(announce_label, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	announce_tween.tween_interval(1.0)
	announce_tween.tween_property(announce_label, "modulate:a", 0.0, 0.4)
	announce_tween.tween_callback(announce_label.hide)

	if announce_sound:
		announce_player.play()
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera and camera.has_method("add_trauma"):
		camera.add_trauma(0.4)
	GameManager.vibrate(GameManager.Haptic.HIT)


func _setup_pause_button() -> void:
	pause_button = Button.new()
	pause_button.text = "II"
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.custom_minimum_size = Vector2(64, 64)
	if ui_font:
		pause_button.add_theme_font_override("font", ui_font)
	pause_button.add_theme_font_size_override("font_size", 24)
	add_child(pause_button)
	pause_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 8)
	pause_button.pressed.connect(toggle_pause)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		toggle_pause()

func toggle_pause() -> void:
	if GameManager.is_game_over:
		return
	var is_pausing: bool = not get_tree().paused
	get_tree().paused = is_pausing
	pause_menu.visible = is_pausing

	if is_pausing:
		pause_panel.pivot_offset = pause_panel.size / 2.0
		pause_panel.scale = Vector2.ZERO
		if pause_tween and pause_tween.is_running():
			pause_tween.kill()
		pause_tween = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		pause_tween.tween_property(pause_panel, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_menu_pressed() -> void:
	GameManager.go_to_title(title_scene_path)


func _on_game_over() -> void:
	if game_over.visible:
		return

	pause_button.visible = false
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
	if life < last_life:
		damage_flash.color = Color(1.0, 0.0, 0.0, 0.4)
		var flash_tween: Tween = create_tween()
		flash_tween.tween_property(damage_flash, "color:a", 0.0, 0.3)

	for i: int in pv.get_child_count():
		pv.get_child(i).visible = i < life

	for i: int in range(last_life, mini(life, pv.get_child_count())):
		var icon: Control = pv.get_child(i) as Control
		icon.pivot_offset = icon.size / 2.0
		icon.scale = Vector2.ZERO
		create_tween().tween_property(icon, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	last_life = life

func _on_restart_pressed() -> void:
	GameManager.restart()

func _on_quit_pressed() -> void:
	get_tree().quit()
