@tool
extends EditorScript

# Запуск: File → Run в редакторе Godot (при открытом этом файле)

const OUTPUT_DIR = "res://resources/itemsdata/junk/"

func _run():
	var base_data = [
		# ---- МЕТАЛЛЫ ----
		{"id":"scrap_metal", "name":"Металлолом", "desc":"Ржавые куски железа. Основа любого крафта.", "value":2, "weight":0.5, "region":{"military":2.0,"industrial":3.0}, "scrap":{}},
		{"id":"steel_plate", "name":"Стальной лист", "desc":"Кусок обработанной стали. Прочный и полезный.", "value":8, "weight":1.2, "region":{"industrial":3.0,"military":2.0}, "scrap":{"scrap_metal":3}},
		{"id":"aluminum_ingot", "name":"Алюминиевый слиток", "desc":"Лёгкий металл. Ценится за малый вес.", "value":12, "weight":0.8, "region":{"industrial":3.0,"trade_fed":2.0}, "scrap":{"scrap_metal":2}},
		{"id":"copper_wire", "name":"Медный провод", "desc":"Очищенная медь. Нужна для электроники.", "value":15, "weight":0.2, "region":{"industrial":3.0,"trade_fed":2.0}, "scrap":{}},
		{"id":"lead_plate", "name":"Свинцовая пластина", "desc":"Тяжёлый металл. Хорош для радиационной защиты.", "value":10, "weight":2.0, "region":{"military":3.0,"industrial":2.0}, "scrap":{"scrap_metal":2}},
		{"id":"titanium_alloy", "name":"Титановый сплав", "desc":"Дорогой и редкий. Используется в элитной броне.", "value":60, "weight":0.6, "region":{"military":4.0,"enclave":3.0}, "scrap":{}},
		{"id":"brass_casing", "name":"Латунные гильзы", "desc":"Стреляные гильзы. Можно переплавить.", "value":3, "weight":0.1, "region":{"military":2.0,"raiders":3.0}, "scrap":{"scrap_metal":1}},
		{"id":"iron_ore", "name":"Железная руда", "desc":"Сырьё для выплавки стали. Требует обработки.", "value":4, "weight":1.5, "region":{"industrial":3.0}, "scrap":{}},
		{"id":"gold_contact", "name":"Золотые контакты", "desc":"Микроскопические пластины золота из старой электроники.", "value":25, "weight":0.05, "region":{"trade_fed":3.0}, "scrap":{}},
		{"id":"silver_solder", "name":"Серебряный припой", "desc":"Дорогой припой для пайки чипов.", "value":18, "weight":0.1, "region":{"industrial":2.0,"trade_fed":3.0}, "scrap":{}},
		
		# ---- ХИМИЯ ----
		{"id":"acid_vial", "name":"Кислота", "desc":"Разъедает металл. Используется в крафте и как оружие.", "value":20, "weight":0.2, "region":{"scientists":3.0,"industrial":2.0}, "scrap":{}},
		{"id":"sulfur_powder", "name":"Серный порошок", "desc":"Жёлтая пыль. Компонент пороха.", "value":6, "weight":0.3, "region":{"industrial":2.0}, "scrap":{}},
		{"id":"saltpeter", "name":"Селитра", "desc":"Белый кристаллический порошок. Взрывчатый компонент.", "value":8, "weight":0.3, "region":{"industrial":2.0}, "scrap":{}},
		{"id":"charcoal", "name":"Уголь", "desc":"Древесный уголь. Горит долго и жарко.", "value":3, "weight":0.4, "region":{"raiders":2.0}, "scrap":{}},
		{"id":"oil_canister", "name":"Масло", "desc":"Смазка для механизмов и топливо.", "value":10, "weight":1.0, "region":{"industrial":3.0}, "scrap":{}},
		{"id":"alcohol_bottle", "name":"Спирт", "desc":"Технический спирт. Обеззараживает, горит.", "value":12, "weight":0.5, "region":{"trade_fed":3.0,"raiders":2.0}, "scrap":{}},
		{"id":"lye", "name":"Щёлочь", "desc":"Едкое вещество. В мыловарении и крафте.", "value":5, "weight":0.3, "region":{"industrial":2.0}, "scrap":{}},
		{"id":"mercury_vial", "name":"Ртуть", "desc":"Жидкий металл. Опасен, но ценен.", "value":30, "weight":0.4, "region":{"scientists":3.0}, "scrap":{}},
		{"id":"phosphorus", "name":"Фосфор", "desc":"Светится в темноте. Компонент зажигательных смесей.", "value":15, "weight":0.2, "region":{"military":3.0}, "scrap":{}},
		{"id":"gunpowder_pouch", "name":"Порох", "desc":"Готовая смесь. Основа боеприпасов.", "value":25, "weight":0.4, "region":{"military":3.0,"raiders":3.0}, "scrap":{}},
		
		# ---- ЭЛЕКТРОНИКА ----
		{"id":"circuit_board", "name":"Плата", "desc":"Повреждённая электронная плата. Источник деталей.", "value":15, "weight":0.3, "region":{"military":3.0,"scientists":3.0}, "scrap":{"copper_wire":2,"microchip":1}},
		{"id":"capacitor", "name":"Конденсатор", "desc":"Копит заряд. В оружии и устройствах.", "value":8, "weight":0.1, "region":{"industrial":2.0,"scientists":2.0}, "scrap":{}},
		{"id":"resistor", "name":"Резистор", "desc":"Мелкая деталь. Нужна для точных схем.", "value":4, "weight":0.05, "region":{"industrial":2.0}, "scrap":{}},
		{"id":"microchip", "name":"Микрочип", "desc":"Довоенная электроника. Редкость.", "value":45, "weight":0.05, "region":{"enclave":4.0,"scientists":4.0,"ai_echo":4.0}, "scrap":{}},
		{"id":"battery_cell", "name":"Батарея", "desc":"Перезаряжаемая ячейка. Питание для устройств.", "value":20, "weight":0.4, "region":{"industrial":3.0,"trade_fed":2.0}, "scrap":{}},
		{"id":"fuse", "name":"Предохранитель", "desc":"Защита от перегрузок. Хрупкий.", "value":6, "weight":0.05, "region":{"industrial":2.0}, "scrap":{}},
		{"id":"copper_coil", "name":"Медная катушка", "desc":"Обмотка двигателя или генератора.", "value":22, "weight":0.3, "region":{"industrial":3.0}, "scrap":{"copper_wire":3}},
		{"id":"vacuum_tube", "name":"Электронная лампа", "desc":"Довоенный усилитель. Ценность для ретро-техники.", "value":35, "weight":0.1, "region":{"enclave":3.0,"scientists":2.0}, "scrap":{}},
		
		# ---- ТКАНИ И КОЖА ----
		{"id":"cloth_scraps", "name":"Тряпки", "desc":"Обрывки ткани. Бинты, обмотки, фильтры.", "value":2, "weight":0.1, "region":{"raiders":2.0,"trade_fed":2.0}, "scrap":{}},
		{"id":"leather_hide", "name":"Кожа", "desc":"Обработанная кожа. Основа лёгкой брони.", "value":10, "weight":0.5, "region":{"raiders":3.0,"ash_clans":2.0}, "scrap":{}},
		{"id":"raw_hide", "name":"Сырая шкура", "desc":"Необработанная шкура. Требует выделки.", "value":5, "weight":1.0, "region":{"ash_clans":3.0,"mutants_feral":2.0}, "scrap":{"leather_hide":1}},
		{"id":"rope_coil", "name":"Верёвка", "desc":"Прочная верёвка. Хороша для ловушек.", "value":7, "weight":0.6, "region":{"raiders":2.0,"trade_fed":2.0}, "scrap":{}},
		{"id":"fiber_bundle", "name":"Волокно", "desc":"Растительные волокна. Можно сплести в ткань.", "value":4, "weight":0.2, "region":{"ash_clans":3.0}, "scrap":{}},
		{"id":"synthetic_fabric", "name":"Синтетическая ткань", "desc":"Прочный довоенный материал. Лёгкий и крепкий.", "value":18, "weight":0.3, "region":{"enclave":3.0,"trade_fed":2.0}, "scrap":{}},
		
		# ---- ОРГАНИКА ----
		{"id":"bone_shard", "name":"Кость", "desc":"Обломок кости. Оружие, инструменты, ритуалы.", "value":3, "weight":0.3, "region":{"ash_clans":3.0,"mutants_feral":3.0}, "scrap":{}},
		{"id":"herb_bundle", "name":"Травы", "desc":"Собранные дикие травы. Лекарства или яды.", "value":6, "weight":0.1, "region":{"ash_clans":3.0}, "scrap":{}},
		{"id":"root_vegetable", "name":"Коренья", "desc":"Съедобные или ядовитые корни. Требуют проверки.", "value":4, "weight":0.3, "region":{"ash_clans":2.0}, "scrap":{}},
		{"id":"animal_fat", "name":"Животный жир", "desc":"Топливо, смазка, основа для мыла.", "value":5, "weight":0.5, "region":{"mutants_feral":2.0,"raiders":2.0}, "scrap":{}},
		{"id":"blood_pack", "name":"Пакет крови", "desc":"Довоенный медицинский пакет. Спасает жизнь.", "value":40, "weight":0.3, "region":{"enclave":4.0,"trade_fed":2.0}, "scrap":{}},
		{"id":"venom_gland", "name":"Ядовитая железа", "desc":"Железа мутанта. Источник токсинов.", "value":25, "weight":0.2, "region":{"mutants_feral":4.0}, "scrap":{}},
		
		# ---- ПРОЧЕЕ ----
		{"id":"wood_plank", "name":"Доска", "desc":"Обработанное дерево. Стройматериал и топливо.", "value":3, "weight":1.0, "region":{"ash_clans":3.0}, "scrap":{}},
		{"id":"plastic_chunk", "name":"Пластик", "desc":"Кусок прочного пластика. Лёгкий, гибкий.", "value":5, "weight":0.2, "region":{"industrial":2.0,"trade_fed":2.0}, "scrap":{}},
		{"id":"rubber_scrap", "name":"Резина", "desc":"Эластичный материал. Уплотнители, колёса.", "value":6, "weight":0.3, "region":{"industrial":3.0}, "scrap":{}},
		{"id":"glass_shard", "name":"Стекло", "desc":"Осколки стекла. Хрупкое, но острое.", "value":2, "weight":0.2, "region":{"trade_fed":2.0}, "scrap":{}},
		{"id":"duct_tape", "name":"Скотч", "desc":"Универсальный ремонт. Спасает всё.", "value":12, "weight":0.1, "region":{"trade_fed":3.0,"enclave":2.0}, "scrap":{}},
		{"id":"glue_tube", "name":"Клей", "desc":"Промышленный клей. Для точных работ.", "value":8, "weight":0.1, "region":{"industrial":2.0,"trade_fed":2.0}, "scrap":{}},
		{"id":"ceramic_plate", "name":"Керамика", "desc":"Твёрдый и жаропрочный материал.", "value":14, "weight":0.4, "region":{"scientists":2.0,"industrial":2.0}, "scrap":{}},
		{"id":"asbestos_fiber", "name":"Асбест", "desc":"Огнеупорное волокно. Опасно для здоровья.", "value":9, "weight":0.3, "region":{"industrial":3.0}, "scrap":{}},
		{"id":"kevlar_scrap", "name":"Кевлар", "desc":"Довоенная бронеткань. Основа продвинутой брони.", "value":35, "weight":0.2, "region":{"military":3.0,"enclave":3.0}, "scrap":{}},
		{"id":"carbon_fiber", "name":"Углеволокно", "desc":"Сверхлёгкий и прочный материал. Редкость.", "value":50, "weight":0.1, "region":{"enclave":4.0,"ai_echo":3.0}, "scrap":{}}
	]
	
	var dir = DirAccess.open(OUTPUT_DIR)
	if not dir:
		dir = DirAccess.make_dir_recursive_absolute(OUTPUT_DIR)
	
	var created = 0
	for data in base_data:
		var junk = JunkData.new()
		junk.item_id = data.id
		junk.display_name = data.name
		junk.description = data.desc
		junk.base_value = data.value
		junk.weight = data.weight
		junk.stackable = true
		junk.max_stack_size = 50 if data.value < 20 else 20
		junk.inventory_width = 1
		junk.inventory_height = 1
		junk.junk_type = "functional"
		junk.can_be_scrapped = true
		junk.scrap_materials = data.scrap if data.scrap else {}
		junk.region_tags = data.region if data.region else {}
		junk.tags.clear()
		junk.tags.append("junk")
		junk.tags.append("resource")
		
		var path = OUTPUT_DIR + data.id + ".tres"
		var err = ResourceSaver.save(junk, path)
		if err == OK:
			created += 1
		else:
			printerr("Ошибка сохранения: ", path, " err=", err)
	
	print("[JunkGenerator] Создано ", created, " файлов в ", OUTPUT_DIR)
