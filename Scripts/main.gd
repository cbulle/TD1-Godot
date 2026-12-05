extends Node2D

const BASE_SCROLL_SPEED: float = 100.0

@export var bonus_scene: PackedScene
@export_range(0.0, 1.0) var bonus_drop_chance: float = 0.15

@onready var parallax: Parallax2D = $Parallax2D

var scroll_tween: Tween

func _ready() -> void:
	parallax.autoscroll = Vector2(0, BASE_SCROLL_SPEED * GameManager.get_scroll_multiplier())
	if not GameManager.difficulty_changed.is_connected(_on_difficulty_changed):
		GameManager.difficulty_changed.connect(_on_difficulty_changed)
	if not GameManager.enemy_killed.is_connected(_on_enemy_killed):
		GameManager.enemy_killed.connect(_on_enemy_killed)

func _on_difficulty_changed(_level: int) -> void:
	if scroll_tween and scroll_tween.is_running():
		scroll_tween.kill()
	var target: Vector2 = Vector2(0, BASE_SCROLL_SPEED * GameManager.get_scroll_multiplier())
	scroll_tween = create_tween()
	scroll_tween.tween_property(parallax, "autoscroll", target, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _on_enemy_killed(pos: Vector2) -> void:
	if bonus_scene == null or randf() > bonus_drop_chance:
		return
	var bonus: Node2D = bonus_scene.instantiate()
	add_child.call_deferred(bonus)
	bonus.set_deferred("global_position", pos)
