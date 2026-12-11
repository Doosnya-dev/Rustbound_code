extends Control

const IDLE_TIME_TO_RUST: float = 15.0 * 60.0  # 15 минут
const RUST_DECAY_SPEED: float = 15            # как быстро сбрасывается при движении

@onready var title_rect: TextureRect = $RustboundTitle

var _rust_amount: float = 0.0
var _idle_time: float = 0.0
var _rust_material: ShaderMaterial

func _ready():
	if title_rect.material is ShaderMaterial:
		_rust_material = title_rect.material
		_rust_material.set_shader_parameter("mask_texture", title_rect.texture)
		_rust_material.set_shader_parameter("rust_amount", 0.0)
	else:
		push_error("На RustboundTitle нет ShaderMaterial!")

func _process(delta):
	# Таймер бездействия
	if _idle_time < IDLE_TIME_TO_RUST:
		_idle_time += delta
	
	# Прогресс ржавчины 0..1
	var target_rust = clamp(_idle_time / IDLE_TIME_TO_RUST, 0.0, 1.0)
	
	# Плавное движение к target (не дёргано)
	_rust_amount = lerp(_rust_amount, target_rust, delta * 0.5)
	
	if _rust_material:
		_rust_material.set_shader_parameter("rust_amount", _rust_amount)

# Любое действие игрока сбрасывает бездействие
func _input(event: InputEvent):
	if event is InputEventMouseMotion or event is InputEventMouseButton or event is InputEventKey:
		# Мышь не сбрасывает сразу — иначе любой микро-сдвиг убивает ржавчину.
		# Сбрасываем только если реально двигались сильно или нажимали.
		if event is InputEventMouseMotion:
			if event.relative.length() > 5.0:
				_reset_idle()
		else:
			_reset_idle()

func _reset_idle():
	_idle_time = 0.0
	# Ржавчина сходит не мгновенно — плавно (в _process через lerp)
