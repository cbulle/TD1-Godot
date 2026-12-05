class_name Enemy
extends Area2D

@export var speed: float = 200.0
@export var max_pv: int = 2
@export var knockback: float = 60.0
@export var knockback_recovery: float = 900.0
@export var explosion_scene: PackedScene
@export var debris_scene: PackedScene
@export var score: int = 10
@export var score_font: Font

var scale_tween: Tween
var current_pv: int
var velocity: Vector2
var is_dead: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var flash_timer: Timer = $flash

func _ready() -> void:
	current_pv = max_pv
	velocity = Vector2.DOWN * speed
	scale = Vector2.ZERO
	var pop_tween: Tween = create_tween()
	pop_tween.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _physics_process(delta: float) -> void:
	var target_velocity: Vector2 = Vector2.DOWN * speed
	velocity = velocity.move_toward(target_velocity, knockback_recovery * delta)
	global_position += velocity * delta
	if global_position.y > 800.0:
		queue_free()

func take_damage(damage: int) -> void:
	if is_dead:
		return
	current_pv -= damage
	sprite.modulate = Color(10, 10, 10)
	flash_timer.start()
	velocity.y = -knockback * 0.3

	if scale_tween and scale_tween.is_running():
		scale_tween.kill()

	scale_tween = create_tween()
	scale_tween.tween_property(sprite, "scale", Vector2(1.3, 0.7), 0.1).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	scale_tween.tween_property(sprite, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

	if current_pv <= 0:
		die(true)

func die(killed_by_player: bool) -> void:
	if is_dead:
		return
	is_dead = true

	if explosion_scene:
		var explosion: Node2D = explosion_scene.instantiate()
		explosion.global_position = global_position
		get_tree().current_scene.add_child(explosion)

	if debris_scene:
		var debris: Node2D = debris_scene.instantiate()
		debris.global_position = global_position
		get_tree().current_scene.add_child(debris)

	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera:
		camera.add_trauma(0.25)
	GameManager.hitstop(0.04)

	if killed_by_player:
		GameManager.add_score(score)
		GameManager.vibrate(GameManager.Haptic.KILL)
		GameManager.enemy_killed.emit(global_position)
		_spawn_floating_score()
	queue_free()

func _spawn_floating_score() -> void:
	var label: Label = Label.new()
	label.text = "+%d" % score
	label.z_index = 100
	if score_font:
		label.add_theme_font_override("font", score_font)
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", Color.WHITE if score <= 10 else Color(1.0, 0.75, 0.15))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	get_tree().current_scene.add_child(label)

	label.reset_size()
	label.pivot_offset = label.size / 2.0
	label.global_position = global_position - label.size / 2.0
	label.scale = Vector2(0.5, 0.5)

	var tween: Tween = label.create_tween().set_parallel(true)
	tween.tween_property(label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "position:y", label.position.y - 80.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.5).set_delay(0.4)
	tween.chain().tween_callback(label.queue_free)

func _on_area_entered(area: Area2D) -> void:
	if is_dead:
		return
	if area.has_method("take_damage"):
		area.take_damage(1)
		die(false)

func _on_flash_timeout() -> void:
	sprite.modulate = Color.WHITE
