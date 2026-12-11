extends Node

@onready var output: RichTextLabel = $VBoxContainer/Output
@onready var input: LineEdit = $VBoxContainer/Input

# Используем % для доступа к уникальным узлам (если задать Access as Unique Name в сцене)
# Но проще сделать абсолютные пути, которые гарантированно работают.
# Предположим, что у корневого Control есть дочерний VBoxContainer, а в нём RichTextLabel и LineEdit.
# Мы найдём их динамически в _ready().

var player: PlayerData
var enemy: TestEnemy

var current_weapon: WeaponData
var current_ammo: AmmoData

# Локальный класс-заглушка для врага
class TestEnemy extends Node:
	var hp: int = 30
	var max_hp: int = 30
	var facing: int = 0
	var endurance: int = 10
	
	func get_facing() -> int:
		return facing
	
	func set_facing(f: int) -> void:
		facing = f % 8
	
	func get_zone_dt(_zone: String) -> int:
		return 0
	
	func get_zone_resist(_zone: String, _damage_type: String) -> float:
		return 0.0

func _ready():
	# 1. Находим узлы вывода и ввода
	var vbox = find_child("VBoxContainer", true, false)
	if vbox:
		output = vbox.find_child("RichTextLabel", false, false)
		input = vbox.find_child("LineEdit", false, false)
		# Если переименованы, пробуем по имени "Output" / "Input"
		if not output:
			output = vbox.get_node_or_null("Output")
		if not input:
			input = vbox.get_node_or_null("Input")
	
	if not output or not input:
		printerr("Не найдены узлы Output и Input. Проверь структуру сцены.")
		return
	
	# 2. Получаем PlayerData
	player = get_node_or_null("/root/PlayerData")
	if not player:
		printerr("PlayerData не найден в автозагрузке!")
		return
	
	# 3. Инициализируем врага
	enemy = TestEnemy.new()
	
	# 4. Статы игрока
	player.base_perception = 20
	player.base_luck = 10
	player.base_dexterity = 15
	player.base_strength = 12
	player.skill_points_spent["rifles"] = 80
	player.recalculate_all_stats()
	player.set_facing(0)
	
	# 5. Загружаем оружие и патроны
	current_weapon = load("res://resources/itemsdata/weapons/ak47.tres")
	current_ammo = load("res://resources/itemsdata/ammo/762x39_fmj_barnaul.tres")
	
	console_log("=== КОНСОЛЬ БОЕВОЙ СИСТЕМЫ ===")
	console_log("Введите 'help' для списка команд.")
	if current_weapon and current_ammo:
		console_log("Оружие: %s | Патроны: %s" % [current_weapon.display_name, current_ammo.display_name])
	
	input.text_submitted.connect(_on_command_entered)
	input.grab_focus()

func console_log(msg: String) -> void:
	if output:
		output.append_text(msg + "\n")

func _on_command_entered(cmd: String):
	input.clear()
	console_log("> " + cmd)
	process_command(cmd)

func process_command(cmd: String):
	var parts = cmd.strip_edges().split(" ", false)
	if parts.size() == 0:
		return
	
	match parts[0].to_lower():
		"help":
			console_log("Доступные команды:")
			console_log("  stats                — показать статы")
			console_log("  rotate <0-7>         — повернуть игрока")
			console_log("  erotate <0-7>        — повернуть врага")
			console_log("  shoot <часть тела> [дист] — выстрелить")
			console_log("  heal                 — восстановить здоровье")
			console_log("  quit                 — выйти")
		
		"stats":
			console_log("=== ИГРОК ===")
			console_log("HP: %d/%d | AP: %d | Восприятие: %d | Ловкость: %d" % [player.current_hp, player.max_hp, player.action_points, player.get_perception(), player.get_dexterity()])
			console_log("Навык rifles: %d | Крит: %.1f%% | Facing: %d" % [player.get_skill_value("rifles"), player.crit_chance, player.get_facing()])
			console_log("=== ВРАГ ===")
			console_log("HP: %d/%d | Выносливость: %d | Facing: %d" % [enemy.hp, enemy.max_hp, enemy.endurance, enemy.facing])
		
		"rotate":
			if parts.size() < 2:
				console_log("Использование: rotate <0-7>")
				return
			var dir = int(parts[1])
			if dir < 0 or dir > 7:
				console_log("Ошибка: направление должно быть 0-7")
				return
			player.set_facing(dir)
			console_log("Игрок повёрнут в направление %d" % dir)
		
		"erotate":
			if parts.size() < 2:
				console_log("Использование: erotate <0-7>")
				return
			var dir = int(parts[1])
			if dir < 0 or dir > 7:
				console_log("Ошибка: направление должно быть 0-7")
				return
			enemy.set_facing(dir)
			console_log("Враг повёрнут в направление %d" % dir)
		
		"shoot":
			if parts.size() < 2:
				console_log("Использование: shoot <часть тела> [дистанция]")
				return
			var part = parts[1].to_lower()
			var dist = 5
			if parts.size() >= 3:
				dist = int(parts[2])
			var valid_parts = ["torso", "head", "eyes", "groin", "arms", "legs", "tail"]
			if not part in valid_parts:
				console_log("Ошибка: неизвестная часть тела. Допустимые: " + str(valid_parts))
				return
			
			var result = CombatManager.perform_ranged_attack(
				player, current_weapon, current_ammo,
				enemy, part, dist
			)
			if result.hit:
				var msg = "Попадание в %s! Урон: %d" % [part, result.damage]
				if result.crit:
					msg += " (КРИТ! ур. %d)" % result.crit_level
				console_log(msg)
				enemy.hp -= result.damage
				if enemy.hp <= 0:
					console_log("ВРАГ ПОВЕРЖЕН!")
			else:
				console_log("Промах!")
		
		"heal":
			player.current_hp = player.max_hp
			enemy.hp = enemy.max_hp
			console_log("Здоровье восстановлено.")
		
		"quit":
			get_tree().quit()
		
		_:
			console_log("Неизвестная команда. Введите 'help'.")
