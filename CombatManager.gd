extends Node

static var damage_debug_enabled: bool = false

# =============================================================================
# КОНСТАНТЫ
# =============================================================================
const BODY_PART_TORSO: String = "torso"
const BODY_PART_HEAD: String = "head"
const BODY_PART_EYES: String = "eyes"
const BODY_PART_GROIN: String = "groin"
const BODY_PART_SHOULDERS: String = "shoulders"
const BODY_PART_FOREARMS: String = "forearms"
const BODY_PART_HANDS: String = "hands"
const BODY_PART_THIGHS: String = "thighs"
const BODY_PART_SHINS: String = "shins"
const BODY_PART_FEET: String = "feet"
const BODY_PART_TAIL: String = "tail"

const HIP_PENALTY: Dictionary = {
	"torso": 0, "head": -50, "eyes": -95, "groin": -40, "shoulders": -30,
	"forearms": -40, "hands": -70, "thighs": -25, "shins": -35, "feet": -70, "tail": -80
}

const AIMED_PENALTY: Dictionary = {
	"torso": 0, "head": -40, "eyes": -60, "groin": -30, "shoulders": -20,
	"forearms": -30, "hands": -40, "thighs": -15, "shins": -25, "feet": -40, "tail": -25
}

const SOKOL_PENALTY: Dictionary = {
	"torso": 0, "head": -10, "eyes": -20, "groin": -5, "shoulders": -5,
	"forearms": -10, "hands": -15, "thighs": -5, "shins": -10, "feet": -15, "tail": -5
}

const AIM_TO_EQUIP_ZONE: Dictionary = {
	"torso": "torso", "head": "head", "eyes": "head", "groin": "torso",
	"shoulders": "shoulders", "forearms": "forearms", "hands": "hands",
	"thighs": "thighs", "shins": "shins", "feet": "feet", "tail": "tail"
}

# =============================================================================
# ПРОБИТИЕ БРОНИ
# =============================================================================
# Формула пробития:
#   ratio = pen_total / zone_pc
#   chance = clamp((ratio - 0.3) * 95, 0, 100)
# Если zone_pc = 0 → chance = 100 (нечему противостоять).
static func calculate_penetration_chance(pen: float, zone_pc: int) -> float:
	if zone_pc <= 0:
		return 100.0
	# Теперь для 100% пробития класса 1 нужно 5 pen, для класса 5 нужно 25 pen.
	var pen_for_100 = zone_pc * 5.0
	var pen_for_0 = zone_pc * 1.0
	if pen >= pen_for_100:
		return 100.0
	if pen <= pen_for_0:
		return 0.0
	var ratio = (pen - pen_for_0) / (pen_for_100 - pen_for_0)
	return ratio * 100.0

static func _get_orientation_penalty(target_facing: int, attacker_facing: int, body_part: String) -> int:
	var diff: int = abs(target_facing - attacker_facing)
	if diff > 4:
		diff = 8 - diff
	match body_part:
		"head": return 0
		"eyes": return -100 if diff >= 2 else 0
		"groin": return -100 if diff >= 2 else 0
		"shoulders": return -100 if diff == 4 else (-30 if diff >= 2 else 0)
		"forearms": return -100 if diff == 4 else (-30 if diff >= 2 else 0)
		"hands": return -100 if diff == 4 else (-40 if diff >= 2 else 0)
		"thighs": return -100 if diff == 4 else (-20 if diff >= 2 else 0)
		"shins": return -100 if diff == 4 else (-20 if diff >= 2 else 0)
		"feet": return -100 if diff == 4 else (-50 if diff >= 2 else 0)
		"tail": return -40 if diff <= 1 else (0 if diff == 4 else -10)
	return 0

static func calculate_hit_chance(attacker: PlayerState, weapon: WeaponData, ammo: AmmoData, target: Node, body_part: String, distance_hexes: int, extra_accuracy: int = 0, fire_method: int = 0) -> float:
	var skill_id: String = weapon.required_skill_id
	var skill_value: int = attacker.get_skill_value(skill_id)
	var base_chance: float = skill_value - 30.0
	var perception_bonus: float = Formulas.perception_accuracy_bonus(attacker.get_perception())
	base_chance += perception_bonus
	base_chance += extra_accuracy

	# Точность оружия + моды
	base_chance += weapon.get_effective_accuracy()
	base_chance += weapon.get_total_player_accuracy_mod()
	base_chance += weapon.get_wear_accuracy_penalty()

	var penalty_table: Dictionary = AIMED_PENALTY
	if fire_method == 0:
		penalty_table = HIP_PENALTY
	elif fire_method == 2:
		penalty_table = SOKOL_PENALTY

	var effective_range: int = Formulas.get_effective_range(weapon)
	if distance_hexes > effective_range:
		var extra_hexes: int = distance_hexes - effective_range
		base_chance -= extra_hexes * 4.0
	base_chance += penalty_table.get(body_part, 0)

	var orientation_penalty: int = 0
	if target.has_method("get_facing"):
		orientation_penalty = _get_orientation_penalty(target.get_facing(), attacker.get_facing(), body_part)
	base_chance += orientation_penalty
	base_chance += attacker.get_environment_accuracy_penalty()
	base_chance += attacker.accuracy_modifier
	if ammo.is_tracer:
		base_chance += ammo.accuracy_bonus
	var final_chance: float = base_chance
	final_chance = min(final_chance, Formulas.ABSOLUTE_MAX_HIT_CHANCE)
	final_chance = max(final_chance, 5.0)
	return final_chance

# =============================================================================
# РАСЧЁТ УРОНА — НОВАЯ МОДЕЛЬ
# =============================================================================
# Возвращает Dictionary:
#   {
#     "damage": int,          # итоговый урон телу
#     "penetrated": bool,     # пробило ли броню
#     "chance": float,        # шанс пробития
#     "roll": float,          # бросок
#     "durability_loss": int, # сколько прочности зоне снесло
#     "material": String,     # материал зоны
#     "fragmented": bool      # сработала ли фрагментация
#   }
static func calculate_damage(weapon: WeaponData, ammo: AmmoData, target: Node, body_part: String, is_crit: bool, _crit_level: int, distance_m: float = 5.0) -> Dictionary:
	var result = {
		"damage": 0, "penetrated": false, "chance": 0.0, "roll": 0.0,
		"durability_loss": 0, "material": "", "fragmented": false,
		"pen_value": 0.0, "backface": 0, "organ_hit": "", "organ_damage": 0,
		"wound_type": "", "wound_severity": 0, "wound_bleed_rate": 0.0
	}
	
	var equip_zone: String = AIM_TO_EQUIP_ZONE.get(body_part, "torso")
	
	var barrel_len = weapon.get_effective_barrel_length()
	if barrel_len <= 0:
		barrel_len = ammo.reference_barrel_mm
	var velocity_mult = weapon.get_total_velocity_mod() * weapon.get_wear_velocity_mod()
	var actual_v = ammo.get_actual_velocity(barrel_len) * velocity_mult
	if distance_m > 0:
		actual_v = ammo.get_velocity_at_distance(actual_v, distance_m)
	
	var energy = ammo.get_energy_joules(actual_v)
	var base_damage = int(energy / 40.0)
	base_damage = max(1, base_damage)
	
	if is_crit:
		base_damage = int(base_damage * weapon.crit_multiplier)
	
	var fragmented = false
	var frag_chance = ammo.get_fragmentation_chance(actual_v)
	if frag_chance > 0 and randf() * 100.0 < frag_chance:
		base_damage = int(base_damage * randf_range(1.5, 2.5))
		fragmented = true
	result["fragmented"] = fragmented
	
	var end_factor = _get_endurance_factor(target)
	var current_damage = base_damage
	var current_pen = ammo.get_penetration(barrel_len, distance_m) * velocity_mult
	var penetrated_all = true
	var has_armor = false
	var final_material = ""
	
	# --- ПОСЛОЙНАЯ БРОНЯ ---
	for layer in range(4, 0, -1):
		var item = null
		if "equipped" in target and target.equipped is Dictionary:
			item = target.equipped.get(equip_zone, {}).get(layer, null)
		
		if item is ArmorData:
			has_armor = true
			var layer_pc = item.get_zone_pc(equip_zone)
			var layer_dr = item.get_zone_dr(equip_zone, weapon.damage_type)
			if final_material == "": final_material = item.get_material(equip_zone)
			
			if layer_pc > 0:
				var layer_chance = calculate_penetration_chance(current_pen, layer_pc)
				var layer_roll = randf() * 100.0
				result["chance"] = layer_chance
				result["roll"] = layer_roll
				
				if layer_roll < layer_chance:
					# Пробили слой
					current_pen *= 0.5 # Теряем энергию
					current_damage = int(current_damage * (1.0 - layer_dr))
					_apply_durability_damage(target, equip_zone, 10, final_material)
				else:
					# Не пробили слой — пуля застревает
					penetrated_all = false
					result["penetrated"] = false
					var cap = _get_zone_cap(target, equip_zone)
					var backface = ammo.get_backface_momentum(barrel_len, distance_m) * (1.0 - cap) * 3.0 * end_factor
					if is_crit: backface *= 1.5
					result["damage"] = max(1, int(backface))
					result["backface"] = int(backface)
					result["material"] = final_material
					_apply_durability_damage(target, equip_zone, 30, final_material) # Броня мнется
					return result
					
	if not has_armor:
		result["chance"] = 100.0
		result["roll"] = 0.0
		
	if penetrated_all:
		result["penetrated"] = true
		result["damage"] = max(1, current_damage)
		result["material"] = final_material
		
		# --- ГЕНЕРАЦИЯ РАНЫ ---
		var wound_type = "penetrating"
		var severity = 2
		var bleed_mod = 1.0
		if fragmented:
			wound_type = "laceration"
			severity += 1
			bleed_mod = 2.5
		elif is_crit:
			severity += 1
		if result["damage"] > 50: severity += 1
		elif result["damage"] < 15: severity = max(1, severity - 1)
		var bleed_base = 5.0 + (severity * 5.0)
		if body_part in ["head", "torso"] and severity >= 3: bleed_base *= 2.0
		
		result["wound_type"] = wound_type
		result["wound_severity"] = severity
		result["wound_bleed_rate"] = bleed_base * (ammo.bleed_modifier if ammo else 1.0) * bleed_mod
		
		# --- ОРГАНЫ ---
		if target.has_method("get_organs"):
			var target_organs = target.get_organs()
			if target_organs:
				var hit_slot = target_organs.roll_organ_hit(equip_zone)
				if hit_slot != "":
					result["organ_hit"] = hit_slot
					result["organ_damage"] = result["damage"]
					
	return result

static func _get_zone_material(target: Node, zone: String) -> String:
	if not "equipped" in target:
		return ""
	var eq = target.equipped
	if not (eq is Dictionary):
		return ""
	for layer in range(4, 0, -1):
		var item = eq.get(zone, {}).get(layer, null)
		if item is ArmorData:
			var mat = item.get_material(zone)
			if mat != "":
				return mat
	return ""

static func _calculate_durability_loss(base_damage: int, material: String, penetrated: bool) -> int:
	# Потери прочности на зоне от попадания
	match material:
		"ceramic":
			# Керамика крошится даже при непробитии
			return 30 if not penetrated else 20
		"steel":
			return 3 if not penetrated else 8
		"composite":
			return 10 if not penetrated else 12
		"kevlar":
			return 2 if not penetrated else 6
		"titanium":
			return 1 if not penetrated else 5
		"nano":
			return 0
		"cloth":
			return 100  # рвётся мгновенно
		_:
			return 5

static func _apply_durability_damage(target: Node, zone: String, loss: int, _material: String) -> void:
	if not "equipped" in target:
		return
	var eq = target.equipped
	if not (eq is Dictionary):
		return
	for layer in range(4, 0, -1):
		var item = eq.get(zone, {}).get(layer, null)
		if item is ArmorData:
			for entry in item.covered_zones:
				if entry.get("zone", "") == zone:
					var cur = entry.get("durability", 100)
					entry["durability"] = max(0, cur - loss)
					return

# =============================================================================
# ВЫСТРЕЛ
# =============================================================================
static func perform_ranged_attack(attacker: PlayerState, weapon: WeaponData, ammo: AmmoData, target: Node, body_part: String, distance_hexes: int, extra_accuracy: int = 0, fire_method: int = 0) -> Dictionary:
	var result: Dictionary = {
		"hit": false,
		"damage": 0,
		"crit": false,
		"crit_level": 0,
		"body_part": body_part,
		"hit_chance": 0.0,
		"roll": 0.0,
		"crit_chance": 0.0,
		"penetrated": false,
		"pen_chance": 0.0,
		"pen_roll": 0.0
	}
	
	var hit_chance: float = calculate_hit_chance(attacker, weapon, ammo, target, body_part, distance_hexes, extra_accuracy, fire_method)
	result["hit_chance"] = hit_chance
	var roll: float = randf() * 100.0
	result["roll"] = roll
	if roll > hit_chance:
		return result
	
	result.hit = true
	var magazine: MagazineData = weapon.current_magazine
	var inventory: Array = attacker.inventory.items
	
	# Рельсотрон
	if weapon.energy_per_shot > 0:
		if not _check_railgun_resources(weapon, magazine, inventory):
			result.hit = false
			result.damage = 0
			return result
		_consume_railgun_resources(weapon, magazine, inventory)
	
	# Крит
	var crit_chance: float = attacker.crit_chance + weapon.base_crit_chance
	if ammo.is_tracer:
		crit_chance += 2.0
	result["crit_chance"] = crit_chance
	var crit_roll: float = randf() * 100.0
	var is_crit: bool = crit_roll <= crit_chance
	var crit_level: int = 0
	if is_crit:
		crit_level = Formulas.get_crit_level(crit_chance)
		result.crit = true
		result.crit_level = crit_level
	
	# Урон
	var distance_m = float(distance_hexes) * 2.0  # 1 гекс ≈ 2 метра
	var dmg_data: Dictionary = calculate_damage(weapon, ammo, target, body_part, is_crit, crit_level, distance_m)
	result.damage = dmg_data.damage
	result.penetrated = dmg_data.penetrated
	result.pen_chance = dmg_data.chance
	result.pen_roll = dmg_data.roll
	return result

static func _check_railgun_resources(weapon: WeaponData, magazine: MagazineData, inventory: Array) -> bool:
	if not magazine or magazine.current_energy < weapon.energy_per_shot:
		return false
	for ammo_id in weapon.compatible_ammo_types:
		for item in inventory:
			if item is AmmoData and item.item_id == ammo_id:
				return true
	return false

static func _consume_railgun_resources(weapon: WeaponData, magazine: MagazineData, inventory: Array) -> void:
	magazine.current_energy -= weapon.energy_per_shot
	for ammo_id in weapon.compatible_ammo_types:
		for i in range(inventory.size()):
			var item = inventory[i]
			if item is AmmoData and item.item_id == ammo_id:
				inventory.remove_at(i)
				return

func player_attack_enemy(weapon: WeaponData, ammo: AmmoData, enemy_node: Node, body_part: String) -> Dictionary:
	var attacker = PlayerManager.get_my_state()
	if not attacker:
		return {"hit": false}
	var result = perform_ranged_attack(attacker, weapon, ammo, enemy_node, body_part, 1)
	if result.hit:
		if enemy_node.has_method("apply_ranged_damage"):
			enemy_node.apply_ranged_damage(result.damage, body_part, result.crit, result.crit_level)
		elif enemy_node.has_method("apply_damage"):
			enemy_node.apply_damage(result.damage)
		elif enemy_node.has_method("take_damage"):
			enemy_node.take_damage(result.damage)
	return result

# =============================================================================
# СТРЕЛЬБА
# =============================================================================
static func can_fire(weapon: WeaponData) -> bool:
	var mag = weapon.current_magazine
	if not mag or mag.ammo_stack.is_empty():
		return false
	if weapon.force_duplex:
		return mag.ammo_stack.size() >= 2
	return true

static func pop_ammo(weapon: WeaponData) -> AmmoData:
	var mag = weapon.current_magazine
	if not mag or mag.ammo_stack.is_empty():
		return null
		
	var weapon_cal = weapon.get_effective_caliber()
	var ammo_id = mag.ammo_stack.back()
	
	var ammo = load("res://resources/itemsdata/ammo/" + ammo_id + ".tres")
	if ammo is AmmoData:
		# Валидация калибра
		if weapon_cal != "" and ammo.caliber != "" and ammo.caliber != weapon_cal:
			printerr("[Combat] Калибр не совпадает! Оружие: ", weapon_cal, " Патрон: ", ammo.caliber)
			return null
			
		mag.ammo_stack.pop_back()
		return ammo
	return null

static func hex_shooting_distance(start: Vector2i, end: Vector2i) -> int:
	var distance = 0
	var current = start
	var dx = end.x - start.x
	var dy = end.y - start.y
	var steps = max(abs(dx), abs(dy))
	if steps == 0:
		return 1
	for i in range(steps + 1):
		var t = float(i) / steps
		var ix = start.x + round(dx * t)
		var iy = start.y + round(dy * t)
		var hex = Vector2i(int(ix), int(iy))
		if hex != current:
			distance += 1
			current = hex
	return distance

static func _get_target_name(target: Node) -> String:
	if target == null:
		return "Цель"
	if target is NpcBase and target.npc_data:
		if target.npc_data.display_name != "":
			return target.npc_data.display_name
		return target.name
	if target is TargetDummy:
		return "Болванчик"
	return target.name if target.name != "" else "Цель"

static func fire_burst(
	player_state: PlayerState,
	weapon: WeaponData,
	target: Node,
	fire_method: int,
	hud: HUD = null,
	player_grid_pos: Vector2i = Vector2i.ZERO,
	hex_map_layer: TileMapLayer = null,
	on_ap_spent: Callable = func(ap): pass
) -> void:
	if not weapon or not player_state:
		return
	
	var mag = weapon.current_magazine
	if not mag or mag.ammo_stack.is_empty():
		if hud: hud.add_log_message("Магазин отсутствует или пуст!", Color.RED)
		return
	
	var accuracy_bonus = 0
	var ap_cost_mult = 1.0
	if fire_method == 1:
		accuracy_bonus = 15
		ap_cost_mult = 1.2
	elif fire_method == 2:
		if weapon.sokol_accuracy_bonus <= 0:
			if hud: hud.add_log_message("Модуль Сокол не установлен!", Color.RED)
			return
		accuracy_bonus = weapon.sokol_accuracy_bonus
		ap_cost_mult = weapon.sokol_ap_cost_mult
	
	var base_ap = weapon.ap_cost_single
	var final_ap = int(base_ap * ap_cost_mult)
	
	var cycles = 1
	if weapon.fire_modes.has("auto"):
		cycles = weapon.auto_rounds if weapon.auto_rounds > 0 else 5
	elif weapon.fire_modes.has("burst"):
		cycles = weapon.burst_rounds if weapon.burst_rounds > 0 else 3
	
	var shots_per_cycle = 2 if weapon.force_duplex else 1
	
	var enemy_name = _get_target_name(target)
	var total_damage = 0
	var total_shots = 0
	
	var log_lines: Array[String] = []
	log_lines.append("[b]Огонь из %s![/b]" % weapon.display_name)
	
	for i in range(cycles):
		for s in range(shots_per_cycle):
			if mag.ammo_stack.is_empty():
				log_lines.append("[color=red]Магазин пуст.[/color]")
				break
			
			var ammo = pop_ammo(weapon)
			if ammo == null:
				continue
			
			var target_pos = Vector2i.ZERO
			if target is NpcBase:
				target_pos = target.grid_position
			elif target is TargetDummy and hex_map_layer:
				target_pos = hex_map_layer.local_to_map(target.global_position)
			else:
				continue
			
			var dist = hex_shooting_distance(player_grid_pos, target_pos)
			
			var recoil_penalty = weapon.get_recoil_penalty(total_shots)
			var shot_accuracy = accuracy_bonus - int(recoil_penalty)
			
			var result: Dictionary = perform_ranged_attack(player_state, weapon, ammo, target, "torso", dist, shot_accuracy, fire_method)
			
			total_shots += 1
			
			if result.hit:
				var damage = result.damage
				total_damage += damage
				
				if target.has_method("apply_ranged_damage"):
					target.apply_ranged_damage(damage, "torso", result.crit, result.crit_level)
				elif target.has_method("apply_damage"):
					target.apply_damage(damage, weapon.damage_type)
				elif target.has_method("take_damage"):
					target.take_damage(damage)
				
				# --- УРОН ОРГАНУ ---
				var organ_hit = result.get("organ_hit", "")
				var organ_dmg = result.get("organ_damage", 0)
				if organ_hit != "" and target.has_method("get_organs"):
					var t_organs = target.get_organs()
					if t_organs:
						t_organs.damage_organ(organ_hit, organ_dmg)
						var lethal = t_organs.check_lethal()
						if lethal == "instant":
							if hud: hud.add_log_message("[color=red][b]КРИТИЧЕСКОЕ ПОВРЕЖДЕНИЕ ОРГАНА![/b][/color]", Color.WHITE)
							if target.has_method("die"):
								target.die()
							elif "current_hp" in target:
								target.current_hp = 0
						elif lethal == "next_turn":
							if hud: hud.add_log_message("[color=orange][b]Смертельное повреждение![/b][/color]", Color.WHITE)
							target.set_meta("lethal_next_turn", true)
				
				# --- ПРИМЕНЕНИЕ РАНЫ ---
				if result.get("wound_severity", 0) > 0:
					var new_wound = WoundData.new()
					new_wound.body_zone = "torso"
					new_wound.severity = result.get("wound_severity", 1)
					new_wound.type = result.get("wound_type", "penetrating")
					new_wound.bleed_rate = result.get("wound_bleed_rate", 0.0)
					
					if target.has_method("add_wound"):
						target.add_wound(new_wound)
					elif "wounds" in target:
						target.wounds.append(new_wound)
					
					if hud and not CombatManager.damage_debug_enabled:
						hud.add_log_message("[color=red]%s получает %s[/color]" % [enemy_name, new_wound.get_display_name()], Color.WHITE)
				
				if CombatManager.damage_debug_enabled:
					log_lines.append("  #%d | Поп: %.1f%% | Урон: %d | Пробило: %s (%.1f%% vs %.1f) | Рекойл: -%d | %s" % [
						total_shots,
						result.get("hit_chance", 0.0),
						damage,
						"ДА" if result.get("penetrated", false) else "НЕТ",
						result.get("pen_chance", 0.0),
						result.get("pen_roll", 0.0),
						int(recoil_penalty),
						"[color=orange]КРИТ[/color]" if result.crit else ""
					])
					if organ_hit != "":
						log_lines.append("    [color=red]>> ПОПАДАНИЕ В ОРГАН: %s (%d урона)[/color]" % [organ_hit, organ_dmg])
				else:
					if result.crit:
						log_lines.append("[color=orange][b]КРИТ![/b] %s получает [b]%d[/b] урона[/color]" % [enemy_name, damage])
					else:
						log_lines.append("[color=yellow]%s получает %d урона[/color]" % [enemy_name, damage])
			else:
				if CombatManager.damage_debug_enabled:
					log_lines.append("  #%d | Поп: %.1f%% | Бросок: %.1f | Рекойл: -%d | [color=red]Промах[/color]" % [
						total_shots,
						result.get("hit_chance", 0.0),
						result.get("roll", 0.0),
						int(recoil_penalty)
					])
				else:
					log_lines.append("[color=gray]Промах по %s.[/color]" % enemy_name)
		
		if mag.ammo_stack.is_empty():
			break
	
	weapon.apply_wear(total_shots)
	
	if total_damage > 0 and not CombatManager.damage_debug_enabled:
		log_lines.append("[color=orange]Всего: %d урона за %d выстрелов[/color]" % [total_damage, total_shots])
	
	if hud:
		for line in log_lines:
			hud.add_log_message(line, Color.WHITE)
	
	on_ap_spent.call(final_ap)

static func _get_zone_cap(target: Node, zone: String) -> float:
	# CAP = гашение удара. По умолчанию 0% (нет амортизации).
	# У брони может быть поле cap на зоне.
	if not "equipped" in target:
		return 0.0
	var eq = target.equipped
	if not (eq is Dictionary):
		return 0.0
	for layer in range(4, 0, -1):
		var item = eq.get(zone, {}).get(layer, null)
		if item is ArmorData:
			for entry in item.covered_zones:
				if entry.get("zone", "") == zone:
					return entry.get("cap", 0.0) / 100.0
	return 0.0

static func _get_endurance_factor(target: Node) -> float:
	var end_val = 10
	if target.has_method("get_endurance"):
		end_val = target.get_endurance()
	elif "endurance" in target:
		end_val = target.endurance
	var factor = 1.0 - (end_val - 10) * 0.02
	return clamp(factor, 0.5, 1.5)
