@tool
extends EditorScript

const OUTPUT_DIR = "res://resources/itemsdata/ammo/"

# =============================================================================
# ФИЗИКА ПО КАЛИБРАМ
# =============================================================================
const CALIBER_PHYSICS = {
	"9x19":      {"v": 350,  "ref": 120,  "bc": 0.14, "frag": 5,  "frag_v": 400},
	"7.62x39":   {"v": 715,  "ref": 415,  "bc": 0.28, "frag": 15, "frag_v": 650},
	"5.56x45":   {"v": 940,  "ref": 508,  "bc": 0.30, "frag": 35, "frag_v": 700},
	"223":       {"v": 990,  "ref": 508,  "bc": 0.28, "frag": 40, "frag_v": 750},
	"7.62x54r":  {"v": 860,  "ref": 620,  "bc": 0.40, "frag": 10, "frag_v": 700},
	"45acp":     {"v": 250,  "ref": 127,  "bc": 0.13, "frag": 10, "frag_v": 300},
	"12g":       {"v": 400,  "ref": 508,  "bc": 0.05, "frag": 0,  "frag_v": 400},
	"10g":       {"v": 380,  "ref": 508,  "bc": 0.05, "frag": 0,  "frag_v": 380},
	"14g":       {"v": 410,  "ref": 508,  "bc": 0.05, "frag": 0,  "frag_v": 400},
	"50bmg":     {"v": 928,  "ref": 1143, "bc": 1.00, "frag": 20, "frag_v": 800},
	"5.45x39":   {"v": 900,  "ref": 415,  "bc": 0.25, "frag": 30, "frag_v": 700},
	"9x18":      {"v": 315,  "ref": 93,   "bc": 0.10, "frag": 5,  "frag_v": 350},
	"7.62x25":   {"v": 500,  "ref": 116,  "bc": 0.15, "frag": 10, "frag_v": 450},
	"5.8x42":    {"v": 930,  "ref": 463,  "bc": 0.30, "frag": 30, "frag_v": 700},
	"5.8x21":    {"v": 500,  "ref": 120,  "bc": 0.12, "frag": 5,  "frag_v": 450},
	"9x39":      {"v": 290,  "ref": 415,  "bc": 0.45, "frag": 5,  "frag_v": 300},
	"6.5x39":    {"v": 800,  "ref": 500,  "bc": 0.40, "frag": 20, "frag_v": 700},
	"6.8x43":    {"v": 830,  "ref": 400,  "bc": 0.35, "frag": 25, "frag_v": 700},
	"6x49":      {"v": 950,  "ref": 500,  "bc": 0.35, "frag": 25, "frag_v": 750},
	"277":       {"v": 900,  "ref": 406,  "bc": 0.40, "frag": 25, "frag_v": 750},
	"408":       {"v": 830,  "ref": 740,  "bc": 0.85, "frag": 15, "frag_v": 700},
	"10.5x60":   {"v": 800,  "ref": 500,  "bc": 0.40, "frag": 20, "frag_v": 700},
	"15x120":    {"v": 700,  "ref": 1000, "bc": 0.90, "frag": 10, "frag_v": 600},
	"rail":      {"v": 2000, "ref": 700,  "bc": 0.50, "frag": 5,  "frag_v": 1500},
	"357":       {"v": 400,  "ref": 152,  "bc": 0.15, "frag": 10, "frag_v": 400},
	"38":        {"v": 250,  "ref": 100,  "bc": 0.10, "frag": 5,  "frag_v": 300},
	"308":       {"v": 840,  "ref": 508,  "bc": 0.40, "frag": 15, "frag_v": 700},
	"3006":      {"v": 850,  "ref": 610,  "bc": 0.40, "frag": 15, "frag_v": 700},
	"57x28":     {"v": 716,  "ref": 263,  "bc": 0.13, "frag": 10, "frag_v": 500},
	"22lr":      {"v": 330,  "ref": 500,  "bc": 0.10, "frag": 0,  "frag_v": 300}
}

# =============================================================================
# МАССА (г) — индивидуально для каждого патрона
# =============================================================================
const AMMO_MASS = {
	"9x19_fmj_tula": 7.5, "9x19_jhp_vepr": 7.5, "9x19_ap_npz": 6.5,
	"9x19_fmj_federal": 8.0, "9x19_crap_rusty": 6.0, "9x19_crap_lead": 9.0,
	"9x19_crap_plutonium": 10.5,
	"7.62x39_fmj_barnaul": 7.9, "7.62x39_hp_vepr": 8.0, "7.62x39_bp_tula": 6.7,
	"7.62x39_t45_tracer": 7.9, "7.62x39_crap_nail": 5.5, "7.62x39_crap_clay": 8.5,
	"7.62x39_crap_spike": 7.0,
	"5.56x45_m855": 4.0, "5.56x45_m193": 3.6, "5.56x45_mk262": 4.9,
	"5.56x45_m856": 4.0, "5.56x45_crap_edge": 3.5, "5.56x45_crap_rusty": 4.5,
	"5.56x45_crap_plastic": 2.5,
	".223_fmj": 3.6, ".223_hp": 3.5,
	"7.62x54r_lps": 9.6, "7.62x54r_b32": 10.4, "7.62x54r_7n1": 9.8,
	"7.62x54r_t46": 9.6, "7.62x54r_crap_claw": 11.0, "7.62x54r_crap_double": 14.0,
	"7.62x54r_crap_lead": 12.0,
	".45acp_fmj": 14.9, ".45acp_hydra": 14.9, ".45acp_plusp": 13.0,
	".45acp_hardcast": 16.0, ".45acp_crap_nail": 11.0, ".45acp_crap_lead": 15.0,
	"12g_00buck": 3.5, "12g_slug": 28.0, "12g_magnum_buck": 4.0,
	"12g_ap_slug": 32.0, "12g_crap_nails": 1.5, "12g_crap_salt": 2.0,
	"12g_crap_wad": 5.0, "10g_slug": 35.0, "14g_buck": 3.0,
	".50bmg_m33": 42.0, ".50bmg_m8": 40.0, ".50bmg_m903": 23.0,
	".50bmg_mk211": 43.0, ".50bmg_crap_hammer": 55.0, ".50bmg_crap_billet": 60.0,
	".50bmg_crap_crowbar": 80.0,
	"5.45x39_ps": 3.4, "5.45x39_bp": 3.7, "5.45x39_t": 3.4, "5.45x39_7n10": 3.6,
	"5.45x39_crap_needle": 2.8, "5.45x39_crap_clay": 4.2,
	"9x18_pst": 6.1, "9x18_sp7": 6.0, "9x18_bzt": 5.5, "9x18_pt": 6.1,
	"9x18_crap_wasp": 7.0,
	"7.62x25_p": 5.5, "7.62x25_p41": 5.5, "7.62x25_pt": 5.5, "7.62x25_crap_nail": 4.5,
	"5.8x42_dbp87": 4.5, "5.8x42_dbp10": 4.8, "5.8x42_dbp88": 4.5, "5.8x42_crap_edge": 3.8,
	"5.8x21_fmj": 2.5,
	"9x39_fmj": 16.2,
	"6.5x39_fmj_vepr": 7.8, "6.5x39_hpbt": 8.0, "6.5x39_ap": 6.5, "6.5x39_crap_needle": 6.0,
	"6.8x43_fmj": 7.5, "6.8x43_otm": 8.4, "6.8x43_ap": 7.0,
	"6x49_fmj": 6.0, "6x49_ap": 5.0, "6x49_tracer": 6.0,
	".277_m80": 8.7, ".277_ap": 7.5, ".277_hybrid": 8.7,
	".408_fmj": 27.0,
	"10.5x60_torch": 22.0, "10.5x60_duplex": 12.0, "10.5x60_butcher": 26.0,
	"15x120_elefanter": 120.0,
	"rail_12.7_tungsten": 55.0, "rail_12.7_ap": 30.0,
	"rail_7.62_tungsten": 20.0, "rail_7.62_ap": 12.0, "rail_scrap": 40.0,
	".357_fmj": 10.2, ".357_jhp": 10.2, ".38_fmj": 9.5,
	"7.62x51_m80": 9.5, "7.62x51_m118lr": 11.3, ".30-06_m2": 9.7,
	"5.7x28_ss190": 2.0, ".22lr_sv": 2.6
}

# =============================================================================
# ТАБЛИЦА
# =============================================================================
const TABLE = """item_id	display_name	special_effect	jam_chance_modifier	is_factory
9x19_fmj_tula	9×19mm FMJ «Тула-Стандарт»	—	0	true
9x19_jhp_vepr	9×19mm JHP «Вепрь-Охотник»	экспансивный	0	true
9x19_ap_npz	9×19mm +P+ «Бронебой»	—	0	true
9x19_fmj_federal	9×19mm FMJ «GI Ball»	—	0	true
9x19_crap_rusty	9×19mm «Жестянка»	—	25	false
9x19_crap_lead	9×19mm «Свинец»	освинцовывание ствола	20	false
9x19_crap_plutonium	9×19mm «Плутоний»	радиация	35	false
7.62x39_fmj_barnaul	7.62×39mm FMJ «Барнаул-Стандарт»	—	0	true
7.62x39_hp_vepr	7.62×39mm HP «Вепрь-Экспанс»	экспансивный	0	true
7.62x39_bp_tula	7.62×39mm БП «Бронебойный»	—	0	true
7.62x39_t45_tracer	7.62×39mm Т-45М «Трассирующий»	трассер	0	true
7.62x39_crap_nail	7.62×39mm «Гвоздь»	износ ствола	30	false
7.62x39_crap_clay	7.62×39mm «Глина»	разрыв гильзы	25	false
7.62x39_crap_spike	7.62×39mm «Шип»	—	20	false
5.56x45_m855	5.56×45mm M855 «Green Tip»	—	0	true
5.56x45_m193	5.56×45mm M193 «Ball»	—	0	true
5.56x45_mk262	5.56×45mm Mk 262 Mod 1	точность	0	true
5.56x45_m856	5.56×45mm M856 «Tracer»	трассер	0	true
5.56x45_crap_edge	5.56×45mm «Грань»	низкая точность	20	false
5.56x45_crap_rusty	5.56×45mm «Ржавый»	—	35	false
5.56x45_crap_plastic	5.56×45mm «Пластик»	—	30	false
.223_fmj	.223 Remington FMJ	—	0	true
.223_hp	.223 Remington HP	экспансивный	0	true
7.62x54r_lps	7.62×54mm R ЛПС	—	0	true
7.62x54r_b32	7.62×54mm R Б-32	зажигательный	0	true
7.62x54r_7n1	7.62×54mm R 7Н1 «Снайперский»	точность	0	true
7.62x54r_t46	7.62×54mm R Т-46	трассер	0	true
7.62x54r_crap_claw	7.62×54mm R «Коготь»	экспансивный	15	false
7.62x54r_crap_double	7.62×54mm R «Дубль»	разрыв гильзы	40	false
7.62x54r_crap_lead	7.62×54mm R «Свинец»	—	20	false
.45acp_fmj	.45 ACP FMJ «GI Ball»	—	0	true
.45acp_hydra	.45 ACP JHP «Hydra-Shok»	экспансивный	0	true
.45acp_plusp	.45 ACP +P «Ranger»	—	0	true
.45acp_hardcast	.45 ACP «Hardcast»	—	0	true
.45acp_crap_nail	.45 ACP «Гвоздь»	износ ствола	25	false
.45acp_crap_lead	.45 ACP «Свинец»	—	20	false
12g_00buck	12 Gauge 00 Buck	дробь	0	true
12g_slug	12 Gauge Slug	одиночная пуля	0	true
12g_magnum_buck	12/76 «Магнум-Картечь»	дробь	0	true
12g_ap_slug	12/76 «Бронебойная пуля»	стальная пуля	0	true
12g_crap_nails	12 Gauge «Гвоздьё»	повреждает ствол	30	false
12g_crap_salt	12 Gauge «Соль»	—	10	false
12g_crap_wad	12 Gauge «Пыж»	часто застревает	40	false
10g_slug	10 Gauge Slug	одиночная пуля	0	true
14g_buck	14 Gauge 00 Buck	дробь	0	true
.50bmg_m33	.50 BMG M33 «Ball»	—	0	true
.50bmg_m8	.50 BMG M8 «API»	зажигательный	0	true
.50bmg_m903	.50 BMG M903 «SLAP»	подкалиберный	0	true
.50bmg_mk211	.50 BMG Mk 211 «Raufoss»	зажигательный	0	true
.50bmg_crap_hammer	.50 BMG «Молот»	риск взрыва	45	false
.50bmg_crap_billet	.50 BMG «Болванка»	низкая точность	25	false
.50bmg_crap_crowbar	.50 BMG «Лом»	разрушает ствол	50	false
5.45x39_ps	5.45×39mm ПС	—	0	true
5.45x39_bp	5.45×39mm БП	—	0	true
5.45x39_t	5.45×39mm Т	трассер	0	true
5.45x39_7n10	5.45×39mm 7Н10	—	0	true
5.45x39_crap_needle	5.45×39mm «Игла»	—	20	false
5.45x39_crap_clay	5.45×39mm «Глина»	разрыв гильзы	25	false
9x18_pst	9×18mm Пст	—	0	true
9x18_sp7	9×18mm СП-7	экспансивный	0	true
9x18_bzt	9×18mm БЖТ	—	0	true
9x18_pt	9×18mm ПТ	трассер	0	true
9x18_crap_wasp	9×18mm «Оса»	—	20	false
7.62x25_p	7.62×25mm П	—	0	true
7.62x25_p41	7.62×25mm П-41	—	0	true
7.62x25_pt	7.62×25mm ПТ	трассер	0	true
7.62x25_crap_nail	7.62×25mm «Гвоздь»	износ ствола	25	false
5.8x42_dbp87	5.8×42mm DBP87	—	0	true
5.8x42_dbp10	5.8×42mm DBP10	—	0	true
5.8x42_dbp88	5.8×42mm DBP88	трассер	0	true
5.8x42_crap_edge	5.8×42mm «Грань»	низкая точность	20	false
5.8x21_fmj	5.8×21mm FMJ	—	0	true
9x39_fmj	9×39mm FMJ «Тула-Тяжёлый»	—	0	true
6.5x39_fmj_vepr	6.5×39mm FMJ «Вепрь-Стандарт»	—	0	true
6.5x39_hpbt	6.5×39mm HPBT «Точность»	точность	0	true
6.5x39_ap	6.5×39mm AP	—	0	true
6.5x39_crap_needle	6.5×39mm «Игла»	—	20	false
6.8x43_fmj	6.8×43mm FMJ	—	0	true
6.8x43_otm	6.8×43mm OTM «Match»	точность	0	true
6.8x43_ap	6.8×43mm AP «Tungsten»	—	0	true
6x49_fmj	6×49mm FMJ «Uni-Standard»	—	0	true
6x49_ap	6×49mm AP «Uni-Brone»	—	0	true
6x49_tracer	6×49mm «Uni-Track»	трассер	0	true
.277_m80	.277 Fury M80 «Ball»	—	0	true
.277_ap	.277 Fury AP «Tungsten»	—	0	true
.277_hybrid	.277 Fury «Hybrid»	—	0	true
.408_fmj	.408 CheyTac FMJ	—	0	true
10.5x60_torch	10.5×60 «Факел»	зажигательный	0	true
10.5x60_duplex	10.5×60-Д «Дуплекс»	двойной удар	0	true
10.5x60_butcher	10.5×60-М «Мясник»	экспансивный	0	true
15x120_elefanter	15×120 «Elefanter» FMJ	—	0	true
rail_12.7_tungsten	12.7mm Rail Slug (Tungsten)	—	0	true
rail_12.7_ap	12.7mm Rail APDS	подкалиберный	0	true
rail_7.62_tungsten	7.62mm Rail Slug (Tungsten)	—	0	true
rail_7.62_ap	7.62mm Rail APDS	подкалиберный	0	true
rail_scrap	Railgun Scrap Slug	износ ствола	20	false
.357_fmj	.357 Magnum FMJ	—	0	true
.357_jhp	.357 Magnum JHP	экспансивный	0	true
.38_fmj	.38 Special FMJ	—	0	true
7.62x51_m80	7.62×51mm M80 «Ball»	—	0	true
7.62x51_m118lr	7.62×51mm M118LR	точность	0	true
.30-06_m2	.30-06 M2 «Ball»	—	0	true
5.7x28_ss190	5.7×28mm SS190	—	0	true
.22lr_sv	.22 LR «Standard Velocity»	—	0	true"""


func _run():
	var dir = DirAccess.open("res://resources/itemsdata/")
	if dir and not dir.dir_exists("ammo"):
		dir.make_dir("ammo")
	
	var rows = _parse_tsv(TABLE)
	var created = 0
	var updated = 0
	var errors = 0
	
	for row in rows:
		var item_id = row.get("item_id", "")
		if item_id == "":
			continue
		
		var path = OUTPUT_DIR + item_id + ".tres"
		var ammo: AmmoData
		var existed = ResourceLoader.exists(path)
		
		if existed:
			var loaded = load(path)
			if loaded is AmmoData:
				ammo = loaded
				updated += 1
			else:
				ammo = AmmoData.new()
				created += 1
		else:
			ammo = AmmoData.new()
			created += 1
		
		ammo.item_id = item_id
		ammo.display_name = row.get("display_name", item_id)
		ammo.caliber = _infer_caliber(row.get("display_name", ""))
		ammo.ammo_type = _infer_ammo_type(ammo.caliber)
		ammo.jam_chance_modifier = _parse_int(row.get("jam_chance_modifier", "0"), 0)
		ammo.is_factory = _parse_bool(row.get("is_factory", "true"), true)
		
		var phys = CALIBER_PHYSICS.get(ammo.caliber, CALIBER_PHYSICS["7.62x39"])
		ammo.muzzle_velocity = phys.v
		ammo.reference_barrel_mm = phys.ref
		ammo.ballistic_coefficient = phys.bc
		ammo.fragmentation_base = phys.frag
		ammo.fragmentation_speed_threshold = phys.frag_v
		
		if AMMO_MASS.has(item_id):
			ammo.mass_grams = AMMO_MASS[item_id]
		else:
			printerr("Нет массы для патрона: ", item_id)
			errors += 1
		
		ammo.core_material = "lead"
		ammo.core_multiplier = 1.0
		ammo.bullet_shape = "spitzer"
		ammo.bullet_type = "fmj"
		ammo.bleed_modifier = 1.0
		ammo.is_tracer = false
		ammo.is_incendiary = false
		ammo.is_explosive = false
		ammo.is_armor_piercing = false
		ammo.accuracy_bonus = 0
		ammo.radiation_from_inventory = 0
		ammo.durability_damage_modifier = 1.0
		ammo.elemental_damage_type = ""
		ammo.elemental_damage_value = 0
		
		_apply_special_effect(ammo, row.get("special_effect", ""))
		_apply_ammo_type_from_name(ammo, item_id, row.get("display_name", ""))
		
		# Описание
		ammo.description = _generate_description(ammo)
		
		ammo.stackable = true
		ammo.max_stack_size = 100
		ammo.inventory_width = 1
		ammo.inventory_height = 1
		ammo.weight = ammo.mass_grams / 100.0
		ammo.base_value = max(1, int(ammo.mass_grams * 2))
		
		var err = ResourceSaver.save(ammo, path)
		if err != OK:
			printerr("Ошибка сохранения ", path, ": ", err)
			errors += 1
	
	print("[AmmoGen] Создано: ", created, ", обновлено: ", updated, ", всего: ", rows.size(), ", ошибок: ", errors)


func _generate_description(ammo: AmmoData) -> String:
	var parts: Array[String] = []
	
	match ammo.ammo_type:
		"pistol": parts.append("Пистолетный патрон калибра " + ammo.caliber + ".")
		"rifle": parts.append("Винтовочный патрон калибра " + ammo.caliber + ".")
		"shotgun": parts.append("Патрон для гладкоствольного оружия " + ammo.caliber + ".")
		"energy": parts.append("Особый боеприпас калибра " + ammo.caliber + ".")
	
	match ammo.bullet_type:
		"fmj": parts.append("Полнооболочечная пуля. Стандартные характеристики пробития.")
		"ap": parts.append("Бронебойный сердечник из " + ammo.core_material + ". Пробивает класс выше стандартного.")
		"apds": parts.append("Подкалиберная пуля с отделяющимся поддоном. Очень высокая пробиваемость.")
		"hp": parts.append("Экспансивная пуля. Рвёт мягкие ткани, слабее по броне.")
		"sp": parts.append("Полуоболочечная экспансивная пуля.")
		"tracer": parts.append("Трассирующая пуля. Облегчает прицеливание.")
		"duplex": parts.append("Дуплексный патрон. Две пули за выстрел.")
		"pellet": parts.append("Дробовой заряд. Множество мелких поражающих элементов.")
		"slug": parts.append("Тяжёлая одиночная пуля для гладкоствола.")
	
	if ammo.fragmentation_base >= 40:
		parts.append("Сильно фрагментируется в тканях.")
	elif ammo.fragmentation_base >= 20:
		parts.append("Склонен к фрагментации.")
	elif ammo.fragmentation_base == 0:
		parts.append("Не фрагментируется.")
	
	if ammo.bleed_modifier >= 1.5:
		parts.append("Вызывает сильное кровотечение.")
	
	if ammo.jam_chance_modifier > 0:
		parts.append("Склонен к заклиниванию.")
	
	if ammo.durability_damage_modifier > 1.2:
		parts.append("Ускоряет износ ствола.")
	
	if ammo.is_tracer:
		parts.append("Трассирующий.")
	
	if ammo.is_incendiary:
		parts.append("Зажигательный.")
	
	return " ".join(parts)


func _apply_ammo_type_from_name(ammo: AmmoData, item_id: String, display_name: String):
	var id = item_id.to_lower()
	var dn = display_name.to_lower()
	
	if "_ap_" in id or id.ends_with("_ap") or "бронебой" in dn or "б-32" in dn or "7н" in dn or "bp_" in id or "_bp" in id:
		ammo.bullet_type = "ap"
		ammo.core_material = "steel"
		ammo.core_multiplier = 1.8
		ammo.is_armor_piercing = true
		ammo.fragmentation_base = max(0, ammo.fragmentation_base - 15)
	
	if "подкалиберный" in dn or "slap" in dn:
		ammo.bullet_type = "apds"
		ammo.core_material = "tungsten"
		ammo.core_multiplier = 2.2
		ammo.is_armor_piercing = true
		ammo.fragmentation_base = 0
	
	if "_hp" in id or "_jhp" in id or "hydra" in id or "экспансивный" in dn:
		ammo.bullet_type = "hp"
		ammo.bullet_shape = "hollow_point"
		ammo.core_multiplier = 0.7
		ammo.fragmentation_base = min(95, ammo.fragmentation_base + 40)
		ammo.bleed_modifier = 2.0
	
	if "трассер" in dn or "_tracer" in id or "t45" in id or "t46" in id:
		ammo.is_tracer = true
		ammo.bullet_type = "tracer"
		ammo.accuracy_bonus = 5
		ammo.core_multiplier = 0.95
	
	if "дуплекс" in dn or "duplex" in id:
		ammo.bullet_type = "duplex"
		ammo.core_multiplier = 0.6
		ammo.fragmentation_base = 20
	
	if "дробь" in dn or "buck" in id:
		ammo.bullet_type = "pellet"
		ammo.bleed_modifier = 1.5
	if "slug" in id or "пуля" in dn:
		ammo.bullet_type = "slug"
		ammo.bleed_modifier = 1.8
		ammo.core_multiplier = 1.2
	
	if "crap" in id or "гвозд" in dn or "свинец" in dn:
		ammo.core_multiplier *= 0.7
		ammo.ballistic_coefficient *= 0.7
	
	if "зажигательный" in dn:
		ammo.is_incendiary = true
		ammo.elemental_damage_type = "fire"
		ammo.elemental_damage_value = 5
	
	if "радиация" in dn or "plutonium" in id:
		ammo.radiation_from_inventory = 5
		ammo.elemental_damage_type = "radiation"
		ammo.elemental_damage_value = 3
	
	if "разрыв гильзы" in dn:
		ammo.jam_chance_modifier = max(ammo.jam_chance_modifier, 30)
	if "риск взрыва" in dn:
		ammo.jam_chance_modifier = max(ammo.jam_chance_modifier, 40)
	if "износ ствола" in dn or "освинцовывание" in dn:
		ammo.durability_damage_modifier = 1.5
	if "разрушает ствол" in dn or "повреждает ствол" in dn:
		ammo.durability_damage_modifier = 2.5
	if "часто застревает" in dn:
		ammo.jam_chance_modifier = max(ammo.jam_chance_modifier, 40)
	if "низкая точность" in dn:
		ammo.accuracy_bonus = -15
	if "точность" in dn and ammo.accuracy_bonus == 0:
		ammo.accuracy_bonus = 10
	if "двойной удар" in dn:
		ammo.bullet_type = "duplex"


func _apply_special_effect(ammo: AmmoData, effect: String):
	var e = effect.to_lower()
	if e == "" or e == "—":
		return
	if "радиация" in e:
		ammo.radiation_from_inventory = 5
		ammo.elemental_damage_type = "radiation"
		ammo.elemental_damage_value = 3


func _parse_tsv(tsv: String) -> Array:
	var lines = tsv.split("\n")
	var result = []
	if lines.size() < 2:
		return result
	var headers = lines[0].split("\t")
	for i in range(1, lines.size()):
		var line = lines[i].strip_edges()
		if line == "":
			continue
		var values = line.split("\t")
		var row = {}
		for j in range(min(headers.size(), values.size())):
			row[headers[j].strip_edges()] = values[j].strip_edges()
		result.append(row)
	return result


func _infer_caliber(display_name: String) -> String:
	var d = display_name
	if "9×19" in d or "9x19" in d: return "9x19"
	if "7.62×39" in d: return "7.62x39"
	if "5.56×45" in d: return "5.56x45"
	if ".223" in d: return "223"
	if "7.62×54" in d: return "7.62x54r"
	if ".45 ACP" in d: return "45acp"
	if "12 Gauge" in d or "12/76" in d: return "12g"
	if "10 Gauge" in d: return "10g"
	if "14 Gauge" in d: return "14g"
	if ".50 BMG" in d: return "50bmg"
	if "5.45×39" in d: return "5.45x39"
	if "9×18" in d: return "9x18"
	if "7.62×25" in d: return "7.62x25"
	if "5.8×42" in d: return "5.8x42"
	if "5.8×21" in d: return "5.8x21"
	if "9×39" in d: return "9x39"
	if "6.5×39" in d: return "6.5x39"
	if "6.8×43" in d: return "6.8x43"
	if "6×49" in d: return "6x49"
	if ".277" in d: return "277"
	if ".408" in d: return "408"
	if "10.5×60" in d: return "10.5x60"
	if "15×120" in d: return "15x120"
	if "Rail" in d: return "rail"
	if ".357" in d: return "357"
	if ".38" in d: return "38"
	if "7.62×51" in d: return "308"
	if ".30-06" in d: return "3006"
	if "5.7×28" in d: return "57x28"
	if ".22 LR" in d: return "22lr"
	return ""


func _infer_ammo_type(caliber: String) -> String:
	if caliber in ["12g", "10g", "14g"]:
		return "shotgun"
	if caliber in ["rail"]:
		return "energy"
	if caliber in ["9x19", "45acp", "9x18", "7.62x25", "57x28", "5.8x21", "357", "38", "22lr"]:
		return "pistol"
	return "rifle"


func _parse_int(s: String, def: int) -> int:
	var v = s.strip_edges()
	if v == "":
		return def
	return int(v.to_float())


func _parse_bool(s: String, def: bool) -> bool:
	var v = s.strip_edges().to_lower()
	if v == "true":
		return true
	if v == "false":
		return false
	return def
