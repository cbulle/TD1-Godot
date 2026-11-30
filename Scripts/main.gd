extends Node2D

const BASE_SCROLL_SPEED: float = 100.0

@onready var parallax: Parallax2D = $Parallax2D

var scroll_tween: Tween

func _ready() -> void:
	parallax.autoscroll = Vector2(0, BASE_SCROLL_SPEED * GameManager.get_scroll_multiplier())
	if not GameManager.difficulty_changed.is_connected(_on_difficulty_changed):
		GameManager.difficulty_changed.connect(_on_difficulty_changed)

func _on_difficulty_changed(_level: int) -> void:
	if scroll_tween and scroll_tween.is_running():
		scroll_tween.kill()
	var target: Vector2 = Vector2(0, BASE_SCROLL_SPEED * GameManager.get_scroll_multiplier())
	scroll_tween = create_tween()
	scroll_tween.tween_property(parallax, "autoscroll", target, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
