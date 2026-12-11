extends Node2D

@export var enemy_name: String = "Рейдер"
@export var max_hp: int = 40
var current_hp: int = max_hp

func _ready():
	add_to_group("enemies")
	# Спрайт врага (предположим, что у него есть дочерний Sprite2D с именем "Sprite2D")
	var sprite = get_node_or_null("Sprite2D")
	if not sprite:
		sprite = Sprite2D.new()
		sprite.name = "Sprite2D"
		add_child(sprite)

func take_damage(amount: int):
	current_hp -= amount
	print(enemy_name, " получает ", amount, " урона. Осталось ", current_hp, " HP.")
	if current_hp <= 0:
		die()

func is_dead() -> bool:
	return current_hp <= 0

func die():
	print(enemy_name, " убит!")
	queue_free()
