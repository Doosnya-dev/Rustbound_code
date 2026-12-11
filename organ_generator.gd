@tool
extends EditorScript

const OUTPUT_DIR = "res://resources/itemsdata/organs/"

# =============================================================================
# ДЕФОЛТНЫЕ ОРГАНЫ
# =============================================================================
# Формат:
# {
#   id, slot, name, desc, type, zone, hit_weight,
#   hp, regen, criticality, decay_mod,
#   races (пусто = все)
# }

const ORGANS = [
	# --- ГОЛОВА ---
	{
		"id": "brain", "slot": "brain", "name": "Мозг",
		"desc": "Центральный процессор организма. Не восстанавливается.",
		"type": "biological", "zone": "head", "hit_weight": 10,
		"hp": 80, "regen": 0.0, "crit": "critical", "decay": 1.0, "races": []
	},
	{
		"id": "eye_left", "slot": "eye_left", "name": "Левый глаз",
		"desc": "Орган зрения. При отказе — слепота на этот глаз.",
		"type": "biological", "zone": "head", "hit_weight": 3,
		"hp": 50, "regen": 0.0, "crit": "major", "decay": 2.0, "races": []
	},
	{
		"id": "eye_right", "slot": "eye_right", "name": "Правый глаз",
		"desc": "Орган зрения. При отказе — слепота на этот глаз.",
		"type": "biological", "zone": "head", "hit_weight": 3,
		"hp": 50, "regen": 0.0, "crit": "major", "decay": 2.0, "races": []
	},
	{
		"id": "jaw", "slot": "jaw", "name": "Челюсть",
		"desc": "Костная структура лица. При переломе — проблемы с речью и едой.",
		"type": "biological", "zone": "head", "hit_weight": 6,
		"hp": 70, "regen": 0.3, "crit": "minor", "decay": 0.5, "races": []
	},
	{
		"id": "tongue", "slot": "tongue", "name": "Язык",
		"desc": "Орган вкуса и речи. При отказе — немота.",
		"type": "biological", "zone": "head", "hit_weight": 2,
		"hp": 40, "regen": 0.5, "crit": "minor", "decay": 1.5, "races": []
	},
	{
		"id": "throat", "slot": "throat", "name": "Гортань",
		"desc": "Дыхательный и голосовой путь. При отказе — асфиксия.",
		"type": "biological", "zone": "head", "hit_weight": 6,
		"hp": 60, "regen": 0.2, "crit": "vital", "decay": 1.0, "races": []
	},
	{
		"id": "ears", "slot": "ears", "name": "Уши",
		"desc": "Орган слуха. При отказе — глухота.",
		"type": "biological", "zone": "head", "hit_weight": 2,
		"hp": 40, "regen": 0.0, "crit": "minor", "decay": 1.5, "races": []
	},
	
	# --- ТОРС ---
	{
		"id": "heart", "slot": "heart", "name": "Сердце",
		"desc": "Насос. Остановка — смерть.",
		"type": "biological", "zone": "torso", "hit_weight": 8,
		"hp": 90, "regen": 0.0, "crit": "critical", "decay": 1.0, "races": []
	},
	{
		"id": "heart_2", "slot": "heart_2", "name": "Второе сердце",
		"desc": "Дополнительное сердце. Работает параллельно.",
		"type": "biological", "zone": "torso", "hit_weight": 6,
		"hp": 90, "regen": 0.0, "crit": "critical", "decay": 1.0,
		"races": ["dragon", "deathclaw_sentient"]
	},
	{
		"id": "lungs_left", "slot": "lungs_left", "name": "Левое лёгкое",
		"desc": "Газообмен. Отказ обоих — смерть через ход.",
		"type": "biological", "zone": "torso", "hit_weight": 18,
		"hp": 100, "regen": 0.0, "crit": "vital", "decay": 1.5, "races": []
	},
	{
		"id": "lungs_right", "slot": "lungs_right", "name": "Правое лёгкое",
		"desc": "Газообмен. Отказ обоих — смерть через ход.",
		"type": "biological", "zone": "torso", "hit_weight": 18,
		"hp": 100, "regen": 0.0, "crit": "vital", "decay": 1.5, "races": []
	},
	{
		"id": "spine", "slot": "spine", "name": "Позвоночник",
		"desc": "Опорная и нервная структура. Перелом — паралич ниже.",
		"type": "biological", "zone": "torso", "hit_weight": 5,
		"hp": 80, "regen": 0.0, "crit": "major", "decay": 0.8, "races": []
	},
	{
		"id": "trachea", "slot": "trachea", "name": "Трахея",
		"desc": "Воздуховод к лёгким. При отказе — асфиксия.",
		"type": "biological", "zone": "torso", "hit_weight": 3,
		"hp": 60, "regen": 0.2, "crit": "vital", "decay": 1.0, "races": []
	},
	
	# --- ЖИВОТ ---
	{
		"id": "liver", "slot": "liver", "name": "Печень",
		"desc": "Фильтр токсинов. Регенерирует медленно.",
		"type": "biological", "zone": "stomach", "hit_weight": 12,
		"hp": 150, "regen": 2.0, "crit": "major", "decay": 0.8, "races": []
	},
	{
		"id": "stomach", "slot": "stomach", "name": "Желудок",
		"desc": "Пищеварение. Повреждения вызывают голод и тошноту.",
		"type": "biological", "zone": "stomach", "hit_weight": 10,
		"hp": 100, "regen": 1.0, "crit": "major", "decay": 1.2, "races": []
	},
	{
		"id": "intestines", "slot": "intestines", "name": "Кишечник",
		"desc": "Всасывание питательных веществ. Повреждение — инфекция.",
		"type": "biological", "zone": "stomach", "hit_weight": 20,
		"hp": 120, "regen": 0.5, "crit": "major", "decay": 1.3, "races": []
	},
	{
		"id": "spleen", "slot": "spleen", "name": "Селезёнка",
		"desc": "Иммунитет и фильтрация крови.",
		"type": "biological", "zone": "stomach", "hit_weight": 4,
		"hp": 60, "regen": 0.0, "crit": "minor", "decay": 1.2, "races": []
	},
	{
		"id": "pancreas", "slot": "pancreas", "name": "Поджелудочная",
		"desc": "Ферменты и гормоны. При отказе — диабет и голод.",
		"type": "biological", "zone": "stomach", "hit_weight": 4,
		"hp": 70, "regen": 0.5, "crit": "major", "decay": 1.2, "races": []
	},
	{
		"id": "kidney_left", "slot": "kidney_left", "name": "Левая почка",
		"desc": "Фильтр крови и вывод токсинов.",
		"type": "biological", "zone": "stomach", "hit_weight": 6,
		"hp": 100, "regen": 0.5, "crit": "major", "decay": 1.0, "races": []
	},
	{
		"id": "kidney_right", "slot": "kidney_right", "name": "Правая почка",
		"desc": "Фильтр крови и вывод токсинов.",
		"type": "biological", "zone": "stomach", "hit_weight": 6,
		"hp": 100, "regen": 0.5, "crit": "major", "decay": 1.0, "races": []
	},
	{
		"id": "bladder", "slot": "bladder", "name": "Мочевой пузырь",
		"desc": "Сбор мочи. Повреждение — токсины накапливаются.",
		"type": "biological", "zone": "stomach", "hit_weight": 4,
		"hp": 60, "regen": 1.0, "crit": "minor", "decay": 1.3, "races": []
	},
	{
		"id": "anus", "slot": "anus", "name": "Анус",
		"desc": "Выделение. Повреждение — риск инфекции.",
		"type": "biological", "zone": "stomach", "hit_weight": 2,
		"hp": 50, "regen": 1.0, "crit": "minor", "decay": 1.5, "races": []
	},
	{
		"id": "genitals", "slot": "genitals", "name": "Гениталии",
		"desc": "Органы размножения.",
		"type": "biological", "zone": "stomach", "hit_weight": 3,
		"hp": 50, "regen": 1.0, "crit": "minor", "decay": 1.5, "races": []
	},
	
	# --- ХВОСТ ---
	{
		"id": "tail", "slot": "tail", "name": "Хвост",
		"desc": "Придаток. Отбрасывается у гекконов при стрессе.",
		"type": "biological", "zone": "tail", "hit_weight": 50,
		"hp": 80, "regen": 0.5, "crit": "minor", "decay": 1.0, "races": []
	},
	
	# --- РАСОВЫЕ ---
	{
		"id": "gills", "slot": "gills", "name": "Жабры",
		"desc": "Дыхание под водой.",
		"type": "biological", "zone": "torso", "hit_weight": 4,
		"hp": 70, "regen": 0.5, "crit": "vital", "decay": 1.5,
		"races": ["shark"]
	},
	{
		"id": "venom_glands", "slot": "venom_glands", "name": "Ядовитые железы",
		"desc": "Источник яда для укуса.",
		"type": "biological", "zone": "head", "hit_weight": 2,
		"hp": 40, "regen": 1.0, "crit": "minor", "decay": 1.5,
		"races": ["snake"]
	},
	{
		"id": "acid_sac", "slot": "acid_sac", "name": "Кислотный мешок",
		"desc": "При повреждении разливает кислоту.",
		"type": "biological", "zone": "stomach", "hit_weight": 8,
		"hp": 80, "regen": 0.5, "crit": "vital", "decay": 1.0,
		"races": ["xenomorph"]
	},
	{
		"id": "breathing_tubes", "slot": "breathing_tubes", "name": "Дыхательные трубки",
		"desc": "Спинные отверстия для газообмена.",
		"type": "biological", "zone": "torso", "hit_weight": 18,
		"hp": 100, "regen": 0.0, "crit": "vital", "decay": 1.5,
		"races": ["xenomorph"]
	}
]


func _run():
	var dir = DirAccess.open("res://resources/itemsdata/")
	if dir and not dir.dir_exists("organs"):
		dir.make_dir("organs")
	
	var created = 0
	var updated = 0
	
	for data in ORGANS:
		var organ_id = data.get("id", "")
		if organ_id == "":
			continue
		
		var path = OUTPUT_DIR + organ_id + ".tres"
		var organ: OrganData
		var existed = ResourceLoader.exists(path)
		
		if existed:
			var loaded = load(path)
			if loaded is OrganData:
				organ = loaded
				updated += 1
			else:
				organ = OrganData.new()
				created += 1
		else:
			organ = OrganData.new()
			created += 1
		
		organ.organ_id = organ_id
		organ.organ_slot = data.get("slot", organ_id)
		organ.display_name = data.get("name", organ_id)
		organ.description = data.get("desc", "")
		organ.organ_type = data.get("type", "biological")
		organ.body_zone = data.get("zone", "torso")
		organ.hit_weight = data.get("hit_weight", 10)
		organ.hp_max = data.get("hp", 100)
		organ.regen_per_hour = data.get("regen", 0.0)
		organ.criticality = data.get("crit", "minor")
		organ.decay_rate_mod = data.get("decay", 1.0)
		
		var races_arr: Array[String] = []
		for r in data.get("races", []):
			races_arr.append(r)
		organ.allowed_races = races_arr
		
		organ.extractable = true
		organ.transplantable = true
		
		# Дебаффы — пока пусто. Заполним, когда будут DebuffData.
		organ.damage_debuffs = []
		organ.zero_debuff_id = ""
		
		# Общие поля
		organ.weight = _calculate_weight(organ_id)
		organ.base_value = _calculate_value(organ_id)
		organ.stackable = false
		organ.max_stack_size = 1
		organ.inventory_width = 1
		organ.inventory_height = 1
		
		var err = ResourceSaver.save(organ, path)
		if err != OK:
			printerr("Ошибка сохранения ", path, ": ", err)
	
	print("[OrganGen] Создано: ", created, ", обновлено: ", updated, ", всего: ", ORGANS.size())


func _calculate_weight(organ_id: String) -> float:
	match organ_id:
		"brain": return 1.4
		"heart", "heart_2": return 0.3
		"lungs_left", "lungs_right": return 0.6
		"liver": return 1.5
		"intestines": return 1.8
		"stomach": return 0.6
		"spleen": return 0.2
		"pancreas": return 0.15
		"kidney_left", "kidney_right": return 0.15
		"spine": return 1.0
		"trachea": return 0.1
		"throat": return 0.1
		"eye_left", "eye_right": return 0.1
		"jaw": return 0.4
		"tongue": return 0.1
		"ears": return 0.05
		"bladder": return 0.2
		"anus": return 0.1
		"genitals": return 0.15
		"tail": return 0.5
		"gills": return 0.2
		"venom_glands": return 0.1
		"acid_sac": return 0.5
		"breathing_tubes": return 0.4
	return 0.3


func _calculate_value(organ_id: String) -> int:
	match organ_id:
		"brain": return 1500
		"heart", "heart_2": return 1200
		"lungs_left", "lungs_right": return 800
		"liver": return 900
		"intestines": return 500
		"stomach": return 400
		"spleen": return 250
		"pancreas": return 350
		"kidney_left", "kidney_right": return 600
		"spine": return 1000
		"trachea": return 250
		"throat": return 300
		"eye_left", "eye_right": return 400
		"jaw": return 150
		"tongue": return 100
		"ears": return 80
		"bladder": return 80
		"anus": return 60
		"genitals": return 150
		"tail": return 100
		"gills": return 500
		"venom_glands": return 400
		"acid_sac": return 700
		"breathing_tubes": return 600
	return 200
