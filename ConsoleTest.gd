extends Control

@onready var output: RichTextLabel = $VBoxContainer/Output
@onready var input: LineEdit = $VBoxContainer/Input

func _ready():
	if not output or not input:
		print("Ошибка: узлы не найдены")
		return
	input.text_submitted.connect(_on_text_submitted)
	output.append_text("Готов к работе\n")

func _on_text_submitted(text: String):
	output.append_text("> " + text + "\n")
	input.clear()
