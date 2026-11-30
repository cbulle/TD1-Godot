class_name Weapon
extends Node2D

@export var bullet_scene: PackedScene
@export var time_between_shots: float = 0.5
@export var spread_degrees: float = 3.0
@export var muzzle_flash_scene: PackedScene

var cooldown: float = 0.0
var player: Player

@onready var sound: AudioStreamPlayer2D = $Shoot

func _ready() -> void:
	cooldown = 0.0
	# Remonte les parents jusqu'à trouver le Player
	var node: Node = get_parent()
	while node and not node is Player:
		node = node.get_parent()
	player = node as Player

func _process(delta: float) -> void:
	cooldown -= delta
	if cooldown <= 0.0:
		shoot()
		cooldown = time_between_shots

func shoot() -> void:
	var bullet: Bullet = bullet_scene.instantiate()
	bullet.global_position = global_position
	bullet.rotation = global_rotation + deg_to_rad(randf_range(-spread_degrees, spread_degrees))
	get_tree().current_scene.add_child(bullet)
	sound.play()
	if muzzle_flash_scene:
		add_child(muzzle_flash_scene.instantiate())
	if player:
		player.apply_recoil()
