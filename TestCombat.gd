extends Node

func _ready() -> void:
	print("=== ТЕСТ БОЕВОЙ СИСТЕМЫ ===")
	
	# 1. Создаём тестового игрока (если PlayerData ещё нет в автозагрузке, создадим временно)
	var player: PlayerData = get_node_or_null("/root/PlayerData")
	if not player:
		player = PlayerData.new()
		print("Создан временный PlayerData")
	
	# Задаём базовые статы игроку для теста
	player.base_perception = 20
	player.base_luck = 10
	player.base_dexterity = 15
	player.base_strength = 12
	# Устанавливаем навык для винтовок
	player.skill_points_spent["rifles"] = 80
	
	# Обновим производные статы
	player.recalculate_all_stats()
	
	# Установим facing игрока (смотрит на север)
	player.set_facing(0)
	
	# 2. Создаём тестового врага (можно использовать тот же PlayerData, но с другими параметрами)
	var enemy: PlayerData = PlayerData.new()
	enemy.base_endurance = 10
	enemy.base_luck = 5
	enemy.recalculate_all_stats()
	# Экипируем врага (заглушка: добавим броню вручную через переменные)
	# Для теста просто зададим DT/DR напрямую через методы, если они есть, или замокаем.
	# В реальности у врага должен быть свой equipped, но пока для теста используем заглушку.
	
	# 3. Загружаем тестовое оружие и патроны (если есть .tres)
	var weapon: WeaponData = load("res://resources/itemsdata/weapons/ak47.tres")
	var ammo: AmmoData = load("res://resources/itemsdata/ammo/762x39_fmj_barnaul.tres")
	
	if not weapon or not ammo:
		print("Ошибка: не найден АК-47 или патроны. Проверь пути.")
		return
	
	print("Оружие: %s (урон %d-%d)" % [weapon.display_name, weapon.damage_min, weapon.damage_max])
	print("Патроны: %s (множитель %.2f, пробитие +%d%%)" % [ammo.display_name, ammo.damage_multiplier, ammo.armor_penetration_bonus])
	print("Навык игрока (rifles): %d" % player.get_skill_value("rifles"))
	print("Восприятие: %d (бонус точности %.1f)" % [player.get_perception(), Formulas.perception_accuracy_bonus(player.get_perception())])
	print("Удача: %d (шанс крита %.1f%%)" % [player.get_luck(), player.crit_chance])
	print("Положение игрока: facing %d, врага: facing %d (лицом к лицу)" % [player.get_facing(), enemy.get_facing()])
	
	# 4. Тест 1: выстрел в торс с 5 гексов
	print("\n--- Тест 1: Торс, дистанция 5 ---")
	var chance: float = CombatManager.calculate_hit_chance(player, weapon, ammo, enemy, "torso", 5)
	print("Шанс попадания: %.1f%%" % chance)
	
	# Симулируем несколько бросков
	for i in range(5):
		var roll = randf() * 100
		var hit = roll <= chance
		print("  Бросок %d: %.1f -> %s" % [i+1, roll, "Попадание" if hit else "Промах"])
	
	# 5. Тест 2: выстрел в голову с 12 гексов
	print("\n--- Тест 2: Голова, дистанция 12 ---")
	chance = CombatManager.calculate_hit_chance(player, weapon, ammo, enemy, "head", 12)
	print("Шанс попадания: %.1f%%" % chance)
	
	# 6. Тест 3: поворот врага спиной
	print("\n--- Тест 3: Враг повёрнут спиной (facing 4) ---")
	enemy.set_facing(4)
	chance = CombatManager.calculate_hit_chance(player, weapon, ammo, enemy, "tail", 5)
	print("Шанс попадания в хвост (дист 5): %.1f%%" % chance)
	chance = CombatManager.calculate_hit_chance(player, weapon, ammo, enemy, "head", 5)
	print("Шанс попадания в голову (дист 5): %.1f%% (ожидаемо низкий)" % chance)
	
	# 7. Тест 4: реальный выстрел с расчётом урона
	print("\n--- Тест 4: Симуляция выстрела (торс, дист 5) ---")
	enemy.set_facing(0) # лицом к лицу
	var result: Dictionary = CombatManager.perform_ranged_attack(player, weapon, ammo, enemy, "torso", 5)
	if result.hit:
		print("Попадание! Урон: %d" % result.damage)
		if result.crit:
			print("КРИТИЧЕСКИЙ УДАР! Уровень: %d" % result.crit_level)
	else:
		print("Промах!")
	
	print("\n=== ТЕСТ ЗАВЕРШЁН ===")
