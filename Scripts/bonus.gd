class_name Bonus
extends Area2D

enum Type { HEAL, SHIELD, RAPID_FIRE }

const COLORS: Dictionary = {
	Type.HEAL: Color(1.0, 0.4, 0.5),
	Type.SHIELD: Color(0.5, 0.85, 1.0),
	Type.RAPID_FIRE: Color(1.0, 0.85, 0.2),
}
const LABELS: Dictionary = {
	Type.HEAL: "+1 PV",
	Type.SHIELD: "BOUCLIER",
	Type.RAPID_FIRE: "TIR RAPIDE",
}

@export var fall_speed: float = 140.0
@export var pickup_radius: float = 28.0
@export var shield_duration: float = 6.0
@export var rapid_fire_duration: float = 8.0
@export var heal_texture: Texture2D
@export var shield_texture: Texture2D
@export var rapid_fire_texture: Texture2D
@export var text_font: Font

var type: Type = Type.HEAL
var sprite: Sprite2D

func _ready() -> void:
	# Layer 4 (le bonus), il détecte le layer 1 (le joueur)
	collision_layer = 8
	collision_mask = 1
	type = _pick_type()

	# Le sprite et la zone de ramassage sont créés ici, pas besoin de les ajouter à la main
	sprite = Sprite2D.new()
	sprite.texture = _get_texture()
	add_child(sprite)

	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = pickup_radius
	shape.shape = circle
	add_child(shape)

	area_entered.connect(_on_area_entered)

	# Pop d'apparition, puis pulsation en boucle
	scale = Vector2.ZERO
	var pop_tween: Tween = create_tween()
	pop_tween.tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var pulse: Tween = create_tween().set_loops()
	pulse.tween_property(sprite, "scale", Vector2(1.15, 1.15), 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse.tween_property(sprite, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	queue_redraw()

func _pick_type() -> Type:
	var roll: float = randf()
	if roll < 0.4:
		return Type.HEAL
	if roll < 0.7:
		return Type.SHIELD
	return Type.RAPID_FIRE

func _get_texture() -> Texture2D:
	match type:
		Type.HEAL:
			return heal_texture
		Type.SHIELD:
			return shield_texture
		_:
			return rapid_fire_texture

# Si tu n'as pas mis de texture, on dessine un rond de couleur à la place
func _draw() -> void:
	if sprite and sprite.texture == null:
		draw_circle(Vector2.ZERO, pickup_radius * 0.8, COLORS[type])
		draw_arc(Vector2.ZERO, pickup_radius * 0.8, 0.0, TAU, 32, Color.WHITE, 3.0)

func _physics_process(delta: float) -> void:
	position.y += fall_speed * delta
	if global_position.y > 800.0:
		queue_free()

func _on_area_entered(area: Area2D) -> void:
	if not area is Player:
		return
	var player: Player = area as Player

	match type:
		Type.HEAL:
			player.heal(1)
		Type.SHIELD:
			player.activate_shield(shield_duration)
		Type.RAPID_FIRE:
			player.activate_rapid_fire(rapid_fire_duration)

	GameManager.vibrate(GameManager.Haptic.BONUS)
	_spawn_floating_text()
	set_deferred("monitoring", false)
	queue_free()

func _spawn_floating_text() -> void:
	var label: Label = Label.new()
	label.text = LABELS[type]
	label.z_index = 100
	if text_font:
		label.add_theme_font_override("font", text_font)
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", COLORS[type])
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
