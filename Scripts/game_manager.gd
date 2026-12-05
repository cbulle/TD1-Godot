extends Node

signal score_changed(score: int)
signal player_life_changed(life: int)
signal game_over
signal difficulty_changed(level: int)
signal enemy_killed(position: Vector2)

enum Haptic { SHOOT, KILL, HIT, DEATH, BONUS }

const GAME_OVER_SLOWMO: float = 0.25

const HAPTICS: Dictionary = {
	Haptic.SHOOT: Vector2(15, 0.15),
	Haptic.KILL: Vector2(30, 0.4),
	Haptic.HIT: Vector2(150, 0.8),
	Haptic.DEATH: Vector2(500, 1.0),
	Haptic.BONUS: Vector2(25, 0.3),
}

const DIFFICULTIES: Array[Dictionary] = [
	{"name": "Lent", "score": 0, "scroll": 1.0, "weapons": 1, "spawn": 1.2},
	{"name": "Moyen", "score": 300, "scroll": 2.0, "weapons": 2, "spawn": 0.8},
	{"name": "Rapide", "score": 800, "scroll": 3.2, "weapons": 3, "spawn": 0.45},
]

var score: int = 0
var is_game_over: bool = false
var difficulty: int = 0
var vibration_enabled: bool = true

func add_score(pts: int) -> void:
	score += pts
	score_changed.emit(score)
	_update_difficulty()

func _update_difficulty() -> void:
	var new_level: int = 0
	for i: int in DIFFICULTIES.size():
		if score >= DIFFICULTIES[i]["score"]:
			new_level = i
	if new_level != difficulty:
		difficulty = new_level
		difficulty_changed.emit(difficulty)

func get_scroll_multiplier() -> float:
	return DIFFICULTIES[difficulty]["scroll"]

func get_weapon_count() -> int:
	return DIFFICULTIES[difficulty]["weapons"]

func get_spawn_interval() -> float:
	return DIFFICULTIES[difficulty]["spawn"]

func vibrate(haptic: Haptic) -> void:
	if not vibration_enabled:
		return
	var data: Vector2 = HAPTICS[haptic]
	Input.vibrate_handheld(int(data.x), data.y)

func notify_player_life_changed(life: int) -> void:
	player_life_changed.emit(life)

func trigger_game_over() -> void:
	if is_game_over:
		return
	is_game_over = true
	Engine.time_scale = GAME_OVER_SLOWMO
	get_tree().create_timer(1.5, true, false, true).timeout.connect(_on_game_over_timer_end)

func reset_state() -> void:
	score = 0
	difficulty = 0
	is_game_over = false
	Engine.time_scale = 1.0
	get_tree().paused = false

func restart() -> void:
	reset_state()
	get_tree().reload_current_scene()

func go_to_title(title_path: String) -> void:
	if title_path.is_empty():
		push_warning("Title Scene Path est vide dans l'inspecteur du HUD")
		return
	reset_state()
	get_tree().change_scene_to_file(title_path)

func hitstop(duration: float) -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = GAME_OVER_SLOWMO if is_game_over else 1.0

func _on_game_over_timer_end() -> void:
	Engine.time_scale = 1.0
	game_over.emit()
