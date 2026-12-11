# res://resources/scripts_main/TooltipGenerator.gd
extends RefCounted
class_name TooltipGenerator

# Пороги для особых отображений (настраиваются под баланс)
const WISDOM_BAR_THRESHOLD = 30
const WISDOM_PREDICT_THRESHOLD = 45
const INTEL_EXPERT_THRESHOLD = 35
const INTEL_VEGAPANK_THRESHOLD = 50
const REPAIR_PRECISE_THRESHOLD = 250  # навык Ремонта в %, при котором прочность показывается числами

# Цвета для типов патронов (ключ – часть item_id)
static var AMMO_COLORS = {
	"ap": Color.CRIMSON,
	"hp": Color.ORANGE,
	"tracer": Color.YELLOW,
	"incendiary": Color.RED,
	"explosive": Color.PURPLE,
}

# --------------------- ГЛАВНЫЙ МЕТОД ---------------------
static func generate(item: ItemData, player_state: PlayerState) -> String:
	var intel = _effective_intelligence(player_state)
	var wisdom = player_state.get_wisdom()
	var repair_skill = player_state.get_skill_value("repair")
	
	var text = ""
	if item is WeaponData:
		text = _weapon_tooltip(item, intel, wisdom, repair_skill, player_state)
	elif item is MagazineData:
		text = _magazine_tooltip(item, wisdom, player_state)
	elif item is ArmorData or item is ClothingData:
		text = _armor_tooltip(item, intel, player_state)
	else:
		# Для всех остальных предметов (расходники, хлам, книги и т.д.)
		text = "[b]" + item.display_name + "[/b]\n"
		if item.description:
			text += item.description + "\n"
	
	# Добавляем вес в конец (если его ещё нет)
	if not text.contains("Вес:"):
		text += _format_weight(item)
	
	return text

# --------------------- ОРУЖИЕ ---------------------
static func _weapon_tooltip(w: WeaponData, intel: int, _wisdom: int, repair: int, state: PlayerState) -> String:
	var text = "[b]" + w.display_name + "[/b]\n"
	text += "Тип: " + w.weapon_type + "\n"
	
	# --- Слой Интеллекта ---
	if intel <= 10:
		text += _subjective_weapon_description(w)
	elif intel <= 25:
		text += "Урон: %d – %d\n" % [w.damage_min, w.damage_max]
		text += "Точность: %d%%\n" % w.weapon_accuracy
	else:
		text += "Урон: %d – %d\n" % [w.damage_min, w.damage_max]
		text += "Точность: +%d%% | Длина ствола: %d мм\n" % [w.weapon_accuracy, w.barrel_length_mm]
		text += "Крит. шанс: %d%%\n" % w.base_crit_chance
		if w.current_magazine:
			text += "Магазин: [%d/%d]\n" % [w.current_magazine.ammo_stack.size(), w.current_magazine.capacity]
	
	# --- Слой Эксперта / Вегапанка ---
	if intel >= INTEL_EXPERT_THRESHOLD:
		text += "Эффект. дальность: %d клеток\n" % Formulas.get_effective_range(w)
	if intel >= INTEL_VEGAPANK_THRESHOLD:
		text += "[color=yellow]Скрыто: ночью +5% к точности[/color]\n"
	
	# --- Слой Ремонта (прочность) ---
	text += _format_durability(w, repair)
	
	# --- Слой Трейтов ---
	if _has_trait(state, "pornlover"):
		text += "[color=pink]Эротично изогнутый ствол[/color]\n"
	
	return text

# --------------------- БРОНЯ / ОДЕЖДА ---------------------
static func _armor_tooltip(a: ItemData, intel: int, _state: PlayerState) -> String:
	var text = "[b]" + a.display_name + "[/b]\n"
	if intel <= 15:
		text += "Защита: норм\n" if a.armor_class > 5 else "Защита: так себе\n"
	else:
		text += "Класс брони (DT): %d\n" % a.armor_class
		if a is ArmorData:
			text += "Резист (огонь): %d%%\n" % a.fire_resist
	return text

# --------------------- МАГАЗИН ---------------------
static func _magazine_tooltip(mag: MagazineData, wisdom: int, _state: PlayerState) -> String:
	var text = mag.display_name + "\n"
	
	if wisdom >= WISDOM_BAR_THRESHOLD:
		text += _build_ammo_bar(mag)
	else:
		text += "Патронов: %d/%d" % [mag.ammo_stack.size(), mag.capacity]
	
	if wisdom >= WISDOM_PREDICT_THRESHOLD:
		text += "\n" + _predict_next_shots(mag, 3)
	
	return text

# --------------------- ВСПОМОГАТЕЛЬНЫЕ ---------------------

# Вычисляет эффективный интеллект с учётом трейтов
static func _effective_intelligence(state: PlayerState) -> int:
	var base = state.get_intelligence()
	if _has_trait(state, "dumb"):      # Затупок
		return 5   # всегда как овощ
	if _has_trait(state, "smart"):    # Умник
		return clampi(base + 15, 16, 50)  # минимум "профессионал"
	return base

# Проверяет наличие трейта по perk_id
static func _has_trait(state: PlayerState, trait_id: String) -> bool:
	for t in state.traits:
		if t is PerkData and t.perk_id == trait_id:
			return true
	return false

# Субъективное описание урона/точности для низкого интеллекта
static func _subjective_weapon_description(w: WeaponData) -> String:
	var out = ""
	var avg = (w.damage_min + w.damage_max) / 2
	if avg < 15: out += "Больно: слабо\n"
	elif avg < 30: out += "Больно: средне\n"
	else: out += "Больно: сильно\n"
	
	if w.weapon_accuracy < 10: out += "Метко: так себе\n"
	elif w.weapon_accuracy < 25: out += "Метко: нормально\n"
	else: out += "Метко: точно в глаз\n"
	return out

# Прочность: субъективно → проценты → числа
static func _format_durability(w: WeaponData, repair: int) -> String:
	var current_durability = w.max_durability - int(w.durability_loss_per_shot * 10)
	if repair <= 30:
		if current_durability > w.max_durability * 0.7:
			return "Состояние: крепкое\n"
		elif current_durability > w.max_durability * 0.3:
			return "Состояние: так себе\n"
		else:
			return "Состояние: разваливается\n"
	elif repair <= REPAIR_PRECISE_THRESHOLD:
		var pct = int(float(current_durability) / w.max_durability * 100.0)
		return "Прочность: %d%%\n" % pct
	else:
		return "Прочность: %d/%d\n" % [current_durability, w.max_durability]

# Цветные полоски для магазина
static func _build_ammo_bar(mag: MagazineData) -> String:
	var bar = "Патроны [%d/%d]: " % [mag.ammo_stack.size(), mag.capacity]
	for ammo_id in mag.ammo_stack:
		var color = AMMO_COLORS.get(ammo_id, Color.GRAY)
		bar += "[color=#%s]|[/color]" % color.to_html()
	return bar

# Предсказание следующих выстрелов
static func _predict_next_shots(mag: MagazineData, count: int) -> String:
	var stack = mag.ammo_stack
	if stack.is_empty():
		return "Нет патронов"
	var pred = "След: "
	for i in range(min(count, stack.size())):
		var ammo_id = stack[stack.size() - 1 - i]
		var color = AMMO_COLORS.get(ammo_id, Color.GRAY)
		pred += "[color=#%s]%s[/color] " % [color.to_html(), ammo_id]
	return pred

static func _format_weight(item: ItemData) -> String:
	var total_weight = item.weight
	if item.stackable and item.stack_count > 1:
		total_weight = item.weight * item.stack_count
		return "Вес: %.2f кг (%d шт.)" % [total_weight, item.stack_count]
	else:
		return "Вес: %.2f кг" % total_weight
