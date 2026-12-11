@tool
extends EditorScript

const CONCEPT_PATH = "res://developer/armor_concept.txt"
const OUTPUT_DIR = "res://resources/itemsdata/armors/"

const CATEGORY_RULES = {
	"СОВСЕМ НИЗ":            {"key": "cloth_low",   "mat": "cloth",       "pc": 0, "w": 0.3,  "v": 5,    "size": [1,1], "layer_default": 1},
	"КОЖА И ШКУРЫ":          {"key": "leather",     "mat": "leather",     "pc": 1, "w": 2.0,  "v": 40,   "size": [2,2], "layer_default": 2},
	"МЕТАЛЛОЛОМ И СБОРКА":   {"key": "steel_scrap", "mat": "steel_scrap", "pc": 3, "w": 6.0,  "v": 80,   "size": [2,2], "layer_default": 4},
	"ГРАЖДАНСКАЯ ОДЕЖДА":    {"key": "civilian",    "mat": "cloth",       "pc": 0, "w": 0.5,  "v": 20,   "size": [2,2], "layer_default": 2},
	"ВОЕННАЯ ФОРМА":         {"key": "military",    "mat": "kevlar",      "pc": 3, "w": 1.5,  "v": 150,  "size": [2,2], "layer_default": 2},
	"ФРАКЦИОННАЯ":           {"key": "faction",     "mat": "composite",   "pc": 4, "w": 4.0,  "v": 400,  "size": [3,2], "layer_default": 4},
	"СПЕЦИАЛИЗИРОВАННАЯ":    {"key": "special",     "mat": "special",     "pc": 3, "w": 3.0,  "v": 350,  "size": [3,2], "layer_default": 3},
	"НАЁМНИКИ И ЧВК":        {"key": "merc",        "mat": "composite",   "pc": 5, "w": 5.0,  "v": 600,  "size": [3,2], "layer_default": 4},
	"КУЛЬТЫ И РЕЛИГИЯ":      {"key": "cult",        "mat": "cloth",       "pc": 2, "w": 1.5,  "v": 100,  "size": [2,2], "layer_default": 2},
	"РАСОВАЯ":               {"key": "racial",      "mat": "organic",     "pc": 4, "w": 4.0,  "v": 500,  "size": [3,2], "layer_default": 3},
	"УНИКАЛЬНАЯ / СЮЖЕТНАЯ": {"key": "unique",      "mat": "unique",      "pc": 5, "w": 3.0,  "v": 1500, "size": [3,2], "layer_default": 4},
	"ТОП (экзоскелеты)":     {"key": "exo",         "mat": "exoskeleton", "pc": 8, "w": 25.0, "v": 8000, "size": [3,3], "layer_default": 4}
}

const MATERIAL_DR = {
	"cloth":       {"physical_pierce": 0,  "physical_cut": 0,  "physical_blunt": 0,  "fire": 0,  "energy": 0,  "toxic": 0,  "radiation": 0,  "electric": 0,  "psychic": 0},
	"leather":     {"physical_pierce": 10, "physical_cut": 15, "physical_blunt": 5,  "fire": 5,  "energy": 5,  "toxic": 5,  "radiation": 5,  "electric": 5,  "psychic": 0},
	"steel_scrap": {"physical_pierce": 15, "physical_cut": 10, "physical_blunt": 20, "fire": 5,  "energy": 10, "toxic": 0,  "radiation": 5,  "electric": 20, "psychic": 0},
	"kevlar":      {"physical_pierce": 20, "physical_cut": 10, "physical_blunt": 15, "fire": 5,  "energy": 5,  "toxic": 5,  "radiation": 5,  "electric": 5,  "psychic": 0},
	"composite":   {"physical_pierce": 30, "physical_cut": 20, "physical_blunt": 25, "fire": 15, "energy": 15, "toxic": 10, "radiation": 10, "electric": 10, "psychic": 5},
	"special":     {"physical_pierce": 15, "physical_cut": 10, "physical_blunt": 10, "fire": 20, "energy": 15, "toxic": 30, "radiation": 25, "electric": 10, "psychic": 5},
	"organic":     {"physical_pierce": 20, "physical_cut": 25, "physical_blunt": 15, "fire": 5,  "energy": 10, "toxic": 10, "radiation": 10, "electric": 10, "psychic": 5},
	"unique":      {"physical_pierce": 35, "physical_cut": 25, "physical_blunt": 30, "fire": 20, "energy": 20, "toxic": 15, "radiation": 15, "electric": 15, "psychic": 10},
	"exoskeleton": {"physical_pierce": 55, "physical_cut": 45, "physical_blunt": 50, "fire": 30, "energy": 35, "toxic": 20, "radiation": 25, "electric": 40, "psychic": 15}
}

const TYPE_HINTS = [
	{"keys": ["шлем"],                                              "pc_mult": 1.1, "size": [2,2]},
	{"keys": ["каска"],                                             "pc_mult": 1.0, "size": [2,2]},
	{"keys": ["маска"],                                             "pc_mult": 0.7, "size": [1,1]},
	{"keys": ["шапка","капюшон","очки","пилотка","берет","фуражка","колпак","сетка","ореол","метка","вьетнамка"], "pc_mult": 0.5, "size": [1,1]},
	{"keys": ["шляпа"],                                             "pc_mult": 0.5, "size": [2,1]},
	{"keys": ["кираса"],                                            "pc_mult": 1.0, "size": [3,2]},
	{"keys": ["броня"],                                             "pc_mult": 0.9, "size": [3,2]},
	{"keys": ["куртка"],                                            "pc_mult": 0.7, "size": [3,2]},
	{"keys": ["жилет"],                                             "pc_mult": 0.9, "size": [2,2]},
	{"keys": ["комбинезон"],                                        "pc_mult": 0.8, "size": [3,3]},
	{"keys": ["рубаха","рубашка"],                                  "pc_mult": 0.5, "size": [2,2]},
	{"keys": ["пиджак"],                                            "pc_mult": 0.6, "size": [3,2]},
	{"keys": ["плащ"],                                              "pc_mult": 0.6, "size": [3,3]},
	{"keys": ["пальто"],                                            "pc_mult": 0.7, "size": [3,3]},
	{"keys": ["роба"],                                              "pc_mult": 0.5, "size": [3,2]},
	{"keys": ["халат"],                                             "pc_mult": 0.5, "size": [3,2]},
	{"keys": ["фартук"],                                            "pc_mult": 0.5, "size": [2,2]},
	{"keys": ["наплечник"],                                         "pc_mult": 0.8, "size": [2,1]},
	{"keys": ["налокотник","наруч","наручи"],                       "pc_mult": 0.8, "size": [1,2]},
	{"keys": ["перчатк","обмотк","бинт","рукавиц","рукав"],         "pc_mult": 0.7, "size": [1,1]},
	{"keys": ["понож"],                                             "pc_mult": 0.8, "size": [2,2]},
	{"keys": ["наколенник"],                                        "pc_mult": 0.8, "size": [2,1]},
	{"keys": ["сапог","ботинк","берц","туфл","ласт"],               "pc_mult": 0.7, "size": [2,1]},
	{"keys": ["штаны","брюки","джинсы","семейники"],                "pc_mult": 0.7, "size": [2,3]}
]

const ZONE_MAP = {
	"голова": ["head"],
	"торс": ["torso"],
	"живот": ["stomach"],
	"плечи": ["left_shoulder", "right_shoulder"],
	"предплечья": ["left_forearm", "right_forearm"],
	"кисти": ["left_hand", "right_hand"],
	"бёдра": ["left_thigh", "right_thigh"],
	"бедра": ["left_thigh", "right_thigh"],
	"голени": ["left_shin", "right_shin"],
	"стопы": ["left_foot", "right_foot"],
	"хвост": ["tail"],
	"левое плечо": ["left_shoulder"],
	"правое плечо": ["right_shoulder"],
	"левое предплечье": ["left_forearm"],
	"правое предплечье": ["right_forearm"],
	"левая кисть": ["left_hand"],
	"правая кисть": ["right_hand"],
	"левое бедро": ["left_thigh"],
	"правое бедро": ["right_thigh"],
	"левая голень": ["left_shin"],
	"правая голень": ["right_shin"],
	"левая стопа": ["left_foot"],
	"правая стопа": ["right_foot"]
}

const LAYER_MULT = {1: 0.5, 2: 0.7, 3: 0.9, 4: 1.0}

func _run():
	if not FileAccess.file_exists(CONCEPT_PATH):
		printerr("Не найден файл концепта: ", CONCEPT_PATH)
		printerr("Проверь путь: res://developer/armor_concept.txt")
		return
	
	var file = FileAccess.open(CONCEPT_PATH, FileAccess.READ)
	if not file:
		printerr("Не могу открыть концепт")
		return
	var text = file.get_as_text()
	file.close()
	
	var dir = DirAccess.open("res://resources/itemsdata/")
	if dir and not dir.dir_exists("armors"):
		dir.make_dir("armors")
	
	var lines = text.split("\n")
	var current_category = ""
	var current_set = ""
	var count = 0
	var skipped = 0
	
	for raw_line in lines:
		var line = raw_line.strip_edges()
		if line == "":
			continue
		
		var cat_match = _match_category(line)
		if cat_match != "":
			current_category = cat_match
			current_set = ""
			continue
		
		if line.begins_with("Сет") and "Предмет" in line:
			continue
		if line.begins_with("Предмет") and "Зоны" in line:
			continue
		if line.begins_with("Перк"):
			continue
		
		# Разбор строки — разделитель может быть таб или 2+ пробела
		var parts = _split_row(line)
		if parts.size() < 3:
			skipped += 1
			continue
		
		var set_name = ""
		var item_name = ""
		var zones_str = ""
		var layer = 2
		
		if parts.size() >= 4:
			set_name = parts[0]
			item_name = parts[1]
			zones_str = parts[2]
			layer = int(parts[3]) if parts[3].is_valid_int() else 2
		else:
			set_name = current_set
			item_name = parts[0]
			zones_str = parts[1]
			layer = int(parts[2]) if parts[2].is_valid_int() else 2
		
		if set_name != "":
			current_set = set_name
		
		if item_name.to_lower() == "разное":
			skipped += 1
			continue
		
		if current_category == "":
			skipped += 1
			continue
		
		var ok = _create_armor_item(current_category, set_name, item_name, zones_str, layer)
		if ok:
			count += 1
		else:
			skipped += 1
	
	print("[ArmorGen] Создано: ", count, ", пропущено: ", skipped)


func _split_row(line: String) -> Array:
	# Пробуем таб
	if "\t" in line:
		return line.split("\t", false)
	# Пробуем 2+ пробела
	var result: Array = []
	var parts = line.split("  ", false)
	for p in parts:
		var s = p.strip_edges()
		if s != "":
			result.append(s)
	return result


func _match_category(line: String) -> String:
	for cat_key in CATEGORY_RULES.keys():
		if line.begins_with(cat_key):
			return cat_key
	return ""


func _create_armor_item(category: String, set_name: String, item_name: String, zones_str: String, layer: int) -> bool:
	var rules = CATEGORY_RULES[category]
	var name_lower = item_name.to_lower()
	
	var set_slug = _slug(set_name) if set_name != "" else "noset"
	var item_slug = _slug(item_name)
	var item_id = set_slug + "_" + item_slug
	
	# Зоны
	var covered: Array[String] = []
	var zones_list = zones_str.split(",", false)
	for z in zones_list:
		var z_clean = z.strip_edges().to_lower()
		if ZONE_MAP.has(z_clean):
			for mapped in ZONE_MAP[z_clean]:
				if mapped not in covered:
					covered.append(mapped)
	if covered.is_empty():
		return false
	
	# Тип
	var pc_mult = 1.0
	var item_size = rules.size
	var type_key = ""
	for hint in TYPE_HINTS:
		var matched = false
		for key in hint.keys:
			if key in name_lower:
				pc_mult = hint.pc_mult
				item_size = hint.size
				type_key = key
				matched = true
				break
		if matched:
			break
	
	# PC
	var layer_mult = LAYER_MULT.get(layer, 1.0)
	var final_pc = int(round(rules.pc * pc_mult * layer_mult))
	final_pc = clamp(final_pc, 0, 9)
	
	# Материал и DR
	var material = rules.mat
	var dr_base = MATERIAL_DR.get(material, MATERIAL_DR["cloth"])
	
	# Активная защита
	var is_active = false
	var active_bonus = 0
	var battery_charge = 0
	if ("тесла" in name_lower) or ("легион" in name_lower) or ("страж" in name_lower) or ("мономах" in name_lower) or (("силов" in name_lower) and ("броня" in name_lower)):
		is_active = true
		active_bonus = 10
		battery_charge = 100
	
	# Зоны данных
	var zones_data: Array[Dictionary] = []
	for zone in covered:
		zones_data.append({
			"zone": zone,
			"pc": final_pc,
			"material": material,
			"durability": 100,
			"dr": dr_base.duplicate(),
			"is_active": is_active,
			"active_bonus_pc": active_bonus,
			"battery_charge": battery_charge
		})
	
	# Вес/цена
	var weight = rules.w
	var value = rules.v
	
	# Загружаем или создаём
	var path = OUTPUT_DIR + item_id + ".tres"
	var armor: ArmorData
	if FileAccess.file_exists(path):
		var loaded = load(path)
		armor = loaded if loaded is ArmorData else ArmorData.new()
	else:
		armor = ArmorData.new()
	
	armor.item_id = item_id
	armor.display_name = item_name
	armor.set_id = _slug(set_name) if set_name != "" else ""
	armor.covered_zones = zones_data
	armor.clothing_layer = layer
	armor.additional_zones = []
	armor.blocks_slots = []
	armor.is_exoskeleton = (category == "ТОП (экзоскелеты)")
	
	# Бафы/дебафы
	var stealth_pen = 0
	var dex_pen = 0
	var ap_pen = 0
	var carry_bonus = 0
	var heat_mod = 0
	var cold_mod = 0
	
	if type_key in ["шлем", "каска"]:
		stealth_pen = 5
	elif type_key in ["маска"]:
		stealth_pen = 10
	elif type_key in ["очки", "сетка"]:
		stealth_pen = 5
	elif type_key in ["плащ", "пальто"]:
		stealth_pen = 10
	elif type_key in ["сапог", "ботинк", "берц"]:
		stealth_pen = 15
	elif type_key in ["кираса", "броня"]:
		dex_pen = 1
		stealth_pen = 15
	elif type_key in ["комбинезон", "роба"]:
		stealth_pen = 5
	
	if layer == 4:
		stealth_pen += 10
		if type_key in ["кираса", "броня", "комбинезон"]:
			dex_pen += 1
	elif layer == 3:
		stealth_pen += 5
	
	if type_key in ["куртка", "пальто", "плащ"] or "мех" in name_lower:
		cold_mod = 10
	if "мех" in name_lower:
		cold_mod += 15
	if "химзащ" in name_lower or "радиац" in name_lower:
		cold_mod += 10
		heat_mod += 10
	
	if armor.is_exoskeleton:
		dex_pen = 0
		ap_pen = 0
		carry_bonus = 2
		stealth_pen = 40
	
	armor.stealth_penalty = stealth_pen
	armor.dexterity_penalty = dex_pen
	armor.movement_ap_penalty = ap_pen
	armor.carry_weight_bonus = carry_bonus
	armor.heat_resist_mod = heat_mod
	armor.cold_resist_mod = cold_mod
	
	# Требования
	if armor.is_exoskeleton:
		armor.required_strength = 8
		armor.required_endurance = 8
		armor.required_skill_id = "repair"
		armor.required_skill_value = 50
	elif layer == 4:
		armor.required_strength = 4
		armor.required_endurance = 4
		armor.required_skill_id = ""
		armor.required_skill_value = 0
	else:
		armor.required_strength = 0
		armor.required_endurance = 0
		armor.required_skill_id = ""
		armor.required_skill_value = 0
	
	armor.stackable = false
	armor.max_stack_size = 1
	armor.inventory_width = item_size[0]
	armor.inventory_height = item_size[1]
	armor.weight = weight
	armor.base_value = value
	
	var err = ResourceSaver.save(armor, path)
	if err != OK:
		printerr("Ошибка сохранения ", path, ": ", err)
		return false
	return true


func _slug(s: String) -> String:
	var r = s.to_lower()
	
	# Транслитерация кириллицы → латиница
	var trans = {
		"а": "a", "б": "b", "в": "v", "г": "g", "д": "d",
		"е": "e", "ё": "e", "ж": "zh", "з": "z", "и": "i",
		"й": "y", "к": "k", "л": "l", "м": "m", "н": "n",
		"о": "o", "п": "p", "р": "r", "с": "s", "т": "t",
		"у": "u", "ф": "f", "х": "h", "ц": "ts", "ч": "ch",
		"ш": "sh", "щ": "shch", "ъ": "", "ы": "y", "ь": "",
		"э": "e", "ю": "yu", "я": "ya"
	}
	var result = ""
	for c in r:
		if trans.has(c):
			result += trans[c]
		else:
			result += c
	
	# Чистка символов
	result = result.replace(" ", "_")
	result = result.replace("-", "_")
	result = result.replace("«", "").replace("»", "")
	result = result.replace(",", "").replace(".", "")
	result = result.replace("(", "").replace(")", "")
	result = result.replace("/", "_")
	result = result.replace("\\", "_")
	result = result.replace("\"", "")
	result = result.replace("'", "")
	result = result.replace(":", "")
	result = result.replace(";", "")
	result = result.replace("!", "")
	result = result.replace("?", "")
	
	# Убираем дубли подчёркиваний
	while "__" in result:
		result = result.replace("__", "_")
	
	# Убираем ведущие/хвостовые подчёркивания
	while result.begins_with("_"):
		result = result.substr(1)
	while result.ends_with("_"):
		result = result.substr(0, result.length() - 1)
	
	return result
