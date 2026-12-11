extends Control

@onready var label: Label = $FPSLabel

func _process(_delta):
	label.text = "FPS: " + str(Engine.get_frames_per_second())
