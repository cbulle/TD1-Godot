class_name Spawnner
extends Node2D

@export var enemy_scenes: Array[PackedScene] = []
@export var enemy_scene: PackedScene
@export var zigzag_scene: PackedScene
@export_range(0.0, 1.0) var zigzag_chance: float = 0.25
@export var x_range: float = 300.0

@onready var timer: Timer = $Timer

func _ready() -> void:
	_apply_difficulty()
	if not GameManager.difficulty_changed.is_connected(_on_difficulty_changed):
		GameManager.difficulty_changed.connect(_on_difficulty_changed)

func _on_difficulty_changed(_level: int) -> void:
	_apply_difficulty()

func _apply_difficulty() -> void:
	timer.wait_time = GameManager.get_spawn_interval()

func _on_timer_timeout() -> void:
	var scene_to_spawn: PackedScene = null

	if zigzag_scene and randf() < zigzag_chance:
		scene_to_spawn = zigzag_scene
	elif not enemy_scenes.is_empty():
		scene_to_spawn = enemy_scenes.pick_random()
	elif enemy_scene:
		scene_to_spawn = enemy_scene

	if scene_to_spawn == null:
		return

	var enemy: Node2D = scene_to_spawn.instantiate()
	enemy.global_position = global_position
	enemy.global_position.x = randf_range(-x_range, x_range)
	get_tree().current_scene.add_child(enemy)
