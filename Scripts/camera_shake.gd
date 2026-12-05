extends Camera2D

@export_category("Shake Settings")
@export var decay: float = 1.5
@export var max_offset: Vector2 = Vector2(16.0, 16.0)
@export var max_roll: float = 0.05
@export var noise_speed: float = 30.0
@export var noise_frequency: float = 0.5

var trauma: float = 0.0
var noise: FastNoiseLite = FastNoiseLite.new()
var noise_y: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	noise.seed = randi()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = noise_frequency

func _process(delta: float) -> void:
	trauma = max(trauma - decay * delta, 0.0)
	var shake: float = trauma * trauma

	if trauma > 0.0:
		noise_y += delta * noise_speed
		offset = Vector2(
			noise.get_noise_2d(noise_y, 0.0) * max_offset.x * shake,
			noise.get_noise_2d(noise_y, 100.0) * max_offset.y * shake
		)
		rotation = noise.get_noise_2d(noise_y, 200.0) * max_roll * shake
	else:
		offset = Vector2.ZERO
		rotation = 0.0

func add_trauma(amount: float) -> void:
	trauma = min(trauma + amount, 1.0)
