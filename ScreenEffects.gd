extends Control

@onready var glitch_line : ColorRect = $GlitchLine
@onready var glitch_material : ShaderMaterial = glitch_line.material

func _ready():
	modulate = Color.BLACK
	await get_tree().create_timer(0.3).timeout
	var tween = create_tween()
	tween.tween_property(self, "modulate", Color.WHITE, 0.5)
	_start_flicker()
	_start_glitch_line()

func _start_flicker():
	while true:
		await get_tree().create_timer(randf_range(2.0, 6.0)).timeout
		if randf() < 0.3:
			var tween = create_tween()
			tween.tween_property(self, "modulate:a", 0.95, 0.05)
			tween.tween_property(self, "modulate:a", 1.0, 0.15)

func _start_glitch_line():
	while true:
		await get_tree().create_timer(randf_range(2.0, 5.0)).timeout
		glitch_material.set_shader_parameter("glow_position", randf_range(0.0, 1.0))
		glitch_line.visible = true
		var tween = create_tween()
		tween.tween_property(glitch_line, "modulate:a", 0.0, 0.5)
		await tween.finished
		glitch_line.visible = false
		glitch_line.modulate.a = 1.0
