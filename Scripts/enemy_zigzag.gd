extends Enemy

@export var zigzag_amplitude: float = 120.0
@export var zigzag_frequency: float = 4.0

var _time: float = 0.0
var _start_x: float = 0.0

func _ready() -> void:
	super._ready()
	_start_x = global_position.x

func _physics_process(delta: float) -> void:
	_time += delta
	var vx: float = cos(_time * zigzag_frequency) * zigzag_amplitude
	velocity = Vector2(vx, speed)
	position += velocity * delta
