class_name Player
extends Area2D

const WEAPON_LAYOUTS: Array = [
	[Vector2(0, -38)],
	[Vector2(-28, -30), Vector2(28, -30)],
	[Vector2(-32, -24), Vector2(0, -38), Vector2(32, -24)],
]

const SHIELD_COLOR: Color = Color(0.5, 0.85, 1.0)

@export var speed: float = 600.0
@export var acceleration: float = 4000.0
@export var max_rotation: float = 15.0
@export var x_limit: float = 320.0
@export var y_limit: float = 640.0
@export var pv: int = 3
@export var explosion_fx: PackedScene
@export var weapon_scene: PackedScene
@export var recoil_distance: float = 8.0
@export var recoil_duration: float = 0.08
@export var pv_texture: Texture2D
@export var damage_font: Font
@export var rapid_fire_multiplier: float = 2.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var hurt_sound: AudioStreamPlayer2D = $HurtSound
@onready var invincible_timer: Timer = $InvincibleTimer

var velocity: Vector2 = Vector2.ZERO
var current_pv: int
var is_invincible: bool = false
var blink_tween: Tween
var base_sprite_position: Vector2
var base_sprite_scale: Vector2
var recoil_tween: Tween
var weapons: Array[Weapon] = []
var shield_time: float = 0.0
var rapid_time: float = 0.0
var fire_rate_multiplier: float = 1.0

func _ready() -> void:
	base_sprite_position = sprite.position
	base_sprite_scale = sprite.scale
	current_pv = pv
	if invincible_timer and not invincible_timer.timeout.is_connected(_on_invincible_timer_timeout):
		invincible_timer.timeout.connect(_on_invincible_timer_timeout)

	weapons.append($Weapon as Weapon)
	_update_weapons(GameManager.get_weapon_count())
	if not GameManager.difficulty_changed.is_connected(_on_difficulty_changed):
		GameManager.difficulty_changed.connect(_on_difficulty_changed)

	scale = Vector2.ZERO
	var pop_tween: Tween = create_tween()
	pop_tween.tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_difficulty_changed(_level: int) -> void:
	_update_weapons(GameManager.get_weapon_count())

func _update_weapons(count: int) -> void:
	count = clampi(count, 1, WEAPON_LAYOUTS.size())
	while weapons.size() < count:
		var scene: PackedScene = weapon_scene
		if scene == null:
			scene = load(weapons[0].scene_file_path)
		var new_weapon: Weapon = scene.instantiate()
		add_child(new_weapon)
		new_weapon.cooldown = weapons[0].cooldown
		weapons.append(new_weapon)
	var layout: Array = WEAPON_LAYOUTS[count - 1]
	for i: int in weapons.size():
		weapons[i].position = layout[i]

func _physics_process(delta: float) -> void:
	_update_bonus_timers(delta)
	var target_velocity: Vector2 = read_direction() * speed
	velocity = velocity.move_toward(target_velocity, acceleration * delta)
	position += velocity * delta
	position.x = clamp(position.x, -x_limit, x_limit)
	position.y = clamp(position.y, y_limit / 3.0, y_limit)
	sprite.rotation = deg_to_rad(max_rotation) * velocity.x / speed

func _update_bonus_timers(delta: float) -> void:
	if shield_time > 0.0:
		shield_time -= delta
		if shield_time <= 0.0:
			sprite.self_modulate = Color.WHITE
		elif shield_time < 1.5:
			sprite.self_modulate = SHIELD_COLOR if int(shield_time * 8.0) % 2 == 0 else Color.WHITE
	if rapid_time > 0.0:
		rapid_time -= delta
		if rapid_time <= 0.0:
			fire_rate_multiplier = 1.0

func heal(amount: int) -> void:
	current_pv = mini(current_pv + amount, pv)
	GameManager.notify_player_life_changed(current_pv)

func activate_shield(duration: float) -> void:
	shield_time = maxf(shield_time, duration)
	sprite.self_modulate = SHIELD_COLOR

func activate_rapid_fire(duration: float) -> void:
	rapid_time = maxf(rapid_time, duration)
	fire_rate_multiplier = rapid_fire_multiplier

func read_direction() -> Vector2:
	var direction: Vector2 = Vector2.ZERO
	direction.x = Input.get_axis("move_left", "move_right")
	direction.y = Input.get_axis("up", "down")
	if Input.is_action_pressed("touch"):
		var distance_to_finger: Vector2 = get_global_mouse_position() - global_position
		direction.x = clamp(distance_to_finger.x / 60.0, -1.0, 1.0)
		direction.y = clamp(distance_to_finger.y / 60.0, -1.0, 1.0)
	return direction

func take_damage(damage: int) -> void:
	if is_invincible or shield_time > 0.0:
		return

	is_invincible = true
	if invincible_timer:
		invincible_timer.start()

	if blink_tween and blink_tween.is_running():
		blink_tween.kill()

	blink_tween = create_tween()
	blink_tween.tween_property(sprite, "modulate:a", 0.4, 0.12)
	blink_tween.tween_property(sprite, "modulate:a", 1.0, 0.12)
	blink_tween.set_loops(5)

	current_pv -= damage
	GameManager.notify_player_life_changed(current_pv)
	GameManager.hitstop(0.2)
	_spawn_floating_damage(damage)

	if current_pv > 0:
		GameManager.vibrate(GameManager.Haptic.HIT)
	else:
		GameManager.vibrate(GameManager.Haptic.DEATH)

	if hurt_sound:
		hurt_sound.play()

	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera and camera.has_method("add_trauma"):
		camera.add_trauma(0.6)

	if current_pv <= 0:
		if blink_tween and blink_tween.is_running():
			blink_tween.kill()
		if explosion_fx:
			var explosion: Node2D = explosion_fx.instantiate()
			explosion.global_position = global_position
			explosion.scale = Vector2.ONE * 2.0
			get_tree().current_scene.add_child(explosion)

		visible = false
		GameManager.trigger_game_over()

func _spawn_floating_damage(damage: int) -> void:
	var box: HBoxContainer = HBoxContainer.new()
	box.z_index = 100
	box.add_theme_constant_override("separation", 6)

	var label: Label = Label.new()
	label.text = "-%d" % damage
	if damage_font:
		label.add_theme_font_override("font", damage_font)
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", Color(1.0, 0.3, 0.3))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	box.add_child(label)

	if pv_texture:
		var pv_icon: TextureRect = TextureRect.new()
		pv_icon.texture = pv_texture
		pv_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pv_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pv_icon.custom_minimum_size = Vector2(28, 28)
		box.add_child(pv_icon)

	get_tree().current_scene.add_child(box)
	box.size = box.get_combined_minimum_size()
	box.pivot_offset = box.size / 2.0
	box.global_position = global_position + Vector2(-box.size.x / 2.0, -70.0)
	box.scale = Vector2(0.5, 0.5)

	var tween: Tween = box.create_tween().set_parallel(true)
	tween.tween_property(box, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(box, "position:y", box.position.y - 70.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(box, "modulate:a", 0.0, 0.5).set_delay(0.4)
	tween.chain().tween_callback(box.queue_free)

func _on_invincible_timer_timeout() -> void:
	is_invincible = false
	if blink_tween and blink_tween.is_running():
		blink_tween.kill()
	if sprite:
		sprite.modulate.a = 1.0

func apply_recoil() -> void:
	if not sprite:
		return
	if recoil_tween and recoil_tween.is_running():
		recoil_tween.kill()

	sprite.position = base_sprite_position + Vector2.DOWN * recoil_distance
	sprite.scale = base_sprite_scale * Vector2(1.2, 0.8)
	recoil_tween = create_tween().set_parallel(true)
	recoil_tween.tween_property(sprite, "position", base_sprite_position, recoil_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	recoil_tween.tween_property(sprite, "scale", base_sprite_scale, recoil_duration * 1.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
