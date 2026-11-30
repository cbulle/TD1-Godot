class_name Bullet
extends Area2D

@export var speed: float = 900.0
@export var damage: int = 1
@export var hit_effect_scene: PackedScene
@export var trail_length: int = 10
@export var trail_width: float = 8.0
@export var trail_color: Color = Color(0.4, 0.8, 1.0, 0.8)

var trail: Line2D

func _ready() -> void:
	scale = Vector2(0.4, 1.8)
	var pop_tween: Tween = create_tween()
	pop_tween.tween_property(self, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_create_trail()

func _create_trail() -> void:
	trail = Line2D.new()
	trail.top_level = true  
	trail.show_behind_parent = true
	trail.width = trail_width
	trail.end_cap_mode = Line2D.LINE_CAP_ROUND

	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0.0, 0.0))
	curve.add_point(Vector2(1.0, 1.0))
	trail.width_curve = curve

	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(trail_color, 0.0))
	gradient.set_color(1, trail_color)
	trail.gradient = gradient

	add_child(trail)
	trail.add_point(global_position)

func _physics_process(delta: float) -> void:
	position += Vector2.UP.rotated(rotation) * speed * delta
	if trail:
		trail.add_point(global_position)
		if trail.get_point_count() > trail_length:
			trail.remove_point(0)
	if position.y < -1000.0:
		queue_free()

func _detach_trail() -> void:
	if trail == null:
		return
	trail.reparent(get_tree().current_scene)
	var fade: Tween = trail.create_tween()
	fade.tween_property(trail, "modulate:a", 0.0, 0.2)
	fade.tween_callback(trail.queue_free)
	trail = null

func _on_area_entered(area: Area2D) -> void:
	if area.has_method("take_damage"):
		area.take_damage(damage)

	if hit_effect_scene:
		var hit_effect: Node2D = hit_effect_scene.instantiate()
		hit_effect.global_position = global_position
		get_tree().current_scene.add_child(hit_effect)
	_detach_trail()
	queue_free()
