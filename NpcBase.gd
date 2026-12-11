extends StaticBody2D
class_name NpcBase
signal clicked(npc: NpcBase)
signal died

@export var npc_data: NpcData
@export var immortal: bool = false

var current_hp: int
var grid_position: Vector2i
var is_dead: bool = false
var loot_items: Array[ItemData] = []
var loot_generated: bool = false
var _npc_dict: Dictionary = {}

# --- ТОРГОВЛЯ ---
var trade_inventory: InventoryState = InventoryState.new()

# --- MindSystem ---
var _mind_evaluated: bool = false
var _mind_check_timer: Timer = null

# --- ФИЗИОЛОГИЯ ---
var blood_volume_current: float = 5.0
var blood_volume_max: float = 5.0
var heart_rate: int = 70
var heart_rate_rest: int = 70
var blood_pressure_systolic: int = 120
var blood_pressure_diastolic: int = 80
var spo2: int = 98
var pain: int = 0
var stress_physiological: int = 0
var stress_psychological: int = 0
var temperature_body: float = 36.6
var breathing_rate: int = 16
var consciousness_level: int = 3
var accuracy_modifier: int = 0
var speed_modifier: float = 1.0
var panic_chance: float = 0.0
var endurance_current: int = 100
var recovery_rate: float = 1.0

# --- ТЕЛО ---
var height_cm: int = 175
var body_weight_kg: float = 75.0
var weight_stage: int = 3
var calories_stored: int = 0

var organs: CharacterOrgans = CharacterOrgans.new()
var wounds: Array[WoundData] = []

# --- ЭКИПИРОВКА (упрощённая, по зонам) ---
var equipped: Dictionary = {
	"head":             {1: null, 2: null, 3: null, 4: null},
	"torso":            {1: null, 2: null, 3: null, 4: null},
	"tail":             {1: null, 2: null, 3: null, 4: null},
	"left_shoulder":    {1: null, 2: null, 3: null, 4: null},
	"left_forearm":     {1: null, 2: null, 3: null, 4: null},
	"left_hand":        {1: null, 2: null, 3: null, 4: null},
	"right_shoulder":   {1: null, 2: null, 3: null, 4: null},
	"right_forearm":    {1: null, 2: null, 3: null, 4: null},
	"right_hand":       {1: null, 2: null, 3: null, 4: null},
	"left_thigh":       {1: null, 2: null, 3: null, 4: null},
	"left_shin":        {1: null, 2: null, 3: null, 4: null},
	"left_foot":        {1: null, 2: null, 3: null, 4: null},
	"right_thigh":      {1: null, 2: null, 3: null, 4: null},
	"right_shin":       {1: null, 2: null, 3: null, 4: null},
	"right_foot":       {1: null, 2: null, 3: null, 4: null}
}

# --- РАСА ---
var current_race: RaceData = null

func _ready():
	if has_meta("npc_dict"):
		_npc_dict = get_meta("npc_dict")
	var sprite_node = get_node_or_null("Sprite2D")
	if not sprite_node:
		sprite_node = get_node_or_null("Sprite")
	
	if npc_data:
		current_hp = npc_data.max_hp
		var tex = null
		if npc_data.sprite_frames:
			tex = npc_data.sprite_frames.get_frame_texture("default", 0)
		elif npc_data.sprite:
			tex = npc_data.sprite
		
		if tex and sprite_node:
			sprite_node.texture = tex
	else:
		current_hp = 40
	
	if sprite_node and not sprite_node.texture:
		var placeholder = GradientTexture2D.new()
		placeholder.width = 64
		placeholder.height = 64
		placeholder.fill = Color.RED
		placeholder.fill_to = Vector2(0,0)
		sprite_node.texture = placeholder
	
	if not has_node("CollisionShape2D"):
		var shape = CollisionShape2D.new()
		shape.shape = RectangleShape2D.new()
		shape.shape.size = Vector2(32, 32)
		add_child(shape)
	
	# Регистрация в RelationManager
	var rel_mgr = get_node_or_null("/root/RelationManager")
	if rel_mgr and npc_data:
		var player_state = PlayerManager.get_my_state()
		if player_state:
			var base = rel_mgr._calculate_base_opinion(npc_data, player_state.tags)
			rel_mgr._create_relation_record(name, base)

	# MultiplayerSynchronizer
	if not has_node("MultiplayerSynchronizer"):
		var sync = MultiplayerSynchronizer.new()
		sync.name = "MultiplayerSynchronizer"
		add_child(sync)
		sync.set("replicated_properties", [{"name": "position"}])
		sync.replication_interval = 0.1
	
	# Инициализация физиологии и тела
	_init_physiology()
	_init_body()
	
	# Торговый инвентарь
	_init_trade_inventory()
	
	# MindSystem таймер
	_mind_check_timer = Timer.new()
	_mind_check_timer.wait_time = 1.0
	_mind_check_timer.timeout.connect(_on_mind_check_tick)
	add_child(_mind_check_timer)
	_mind_check_timer.start()

func _init_physiology():
	blood_volume_max = 5.0
	blood_volume_current = blood_volume_max
	heart_rate_rest = 70
	heart_rate = heart_rate_rest
	blood_pressure_systolic = 120
	blood_pressure_diastolic = 80
	spo2 = 98
	pain = 0
	temperature_body = 36.6
	breathing_rate = 16
	recalc_derived_physiology()

func _init_body():
	# Из npc_dict если есть
	if _npc_dict.has("height_cm"):
		height_cm = int(_npc_dict["height_cm"])
	if _npc_dict.has("body_weight_kg"):
		body_weight_kg = float(_npc_dict["body_weight_kg"])
	
	# Раса NPC — если задана в npc_data
	if npc_data and npc_data.get("race_id") != null and npc_data.race_id != "":
		var race_res = load("res://resources/races/" + npc_data.race_id + ".tres")
		if race_res is RaceData:
			current_race = race_res
	
func _init_organs():
	organs = CharacterOrgans.new()
	if not npc_data:
		return
	
	var race_id = npc_data.race_id if "race_id" in npc_data else ""
	
	var dir = DirAccess.open("res://resources/itemsdata/organs/")
	if not dir:
		return
	
	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".tres"):
			var organ_data = load("res://resources/itemsdata/organs/" + file_name) as OrganData
			if organ_data:
				var allowed = organ_data.allowed_races.is_empty()
				if not allowed and race_id != "" and race_id in organ_data.allowed_races:
					allowed = true
				if allowed:
					organs.install_organ(organ_data.organ_slot, organ_data, true)
		file_name = dir.get_next()
	dir.list_dir_end()
	
	_init_body()
	_init_organs()
	update_weight_stage()

func update_weight_stage():
	if not current_race or current_race.weight_ideal_kg <= 0:
		weight_stage = 3
		return
	var ratio = body_weight_kg / current_race.weight_ideal_kg
	if ratio < 0.55:
		weight_stage = 0
	elif ratio < 0.70:
		weight_stage = 1
	elif ratio < 0.85:
		weight_stage = 2
	elif ratio < 1.15:
		weight_stage = 3
	elif ratio < 1.30:
		weight_stage = 4
	elif ratio < 1.50:
		weight_stage = 5
	elif ratio < 1.75:
		weight_stage = 6
	else:
		weight_stage = 7

func recalc_derived_physiology():
	var max_hp_ref = current_hp
	if npc_data:
		max_hp_ref = npc_data.max_hp
	
	if current_hp <= 0:
		consciousness_level = 0
	elif current_hp <= max_hp_ref * 0.15 or blood_volume_current <= blood_volume_max * 0.5:
		consciousness_level = 1
	elif current_hp <= max_hp_ref * 0.3 or pain >= 70:
		consciousness_level = 2
	else:
		consciousness_level = 3
	
	accuracy_modifier = 0
	if pain >= 30:
		accuracy_modifier -= int((pain - 30) * 0.3)
	if stress_physiological >= 50:
		accuracy_modifier -= int((stress_physiological - 50) * 0.4)
	if spo2 < 95:
		accuracy_modifier -= (95 - spo2) * 2
	if consciousness_level == 1:
		accuracy_modifier -= 30
	elif consciousness_level == 2:
		accuracy_modifier -= 15
	
	speed_modifier = 1.0
	if pain >= 50:
		speed_modifier -= (pain - 50) * 0.005
	if blood_volume_current < blood_volume_max * 0.7:
		var loss = 1.0 - (blood_volume_current / blood_volume_max)
		speed_modifier -= loss * 0.5
	speed_modifier = clamp(speed_modifier, 0.2, 1.0)
	
	panic_chance = 0.0
	panic_chance += stress_physiological / 500.0
	panic_chance += stress_psychological / 400.0
	panic_chance += pain / 400.0
	panic_chance = clamp(panic_chance, 0.0, 0.9)

func _init_trade_inventory():
	if not npc_data:
		return
	
	for item_id in npc_data.trade_item_pool:
		var path = "res://resources/itemsdata/" + item_id + ".tres"
		var item = load(path)
		if not item:
			continue
		var dup = item.duplicate()
		dup.instance_id = str(Time.get_unix_time_from_system()) + "_" + str(randi())
		if dup.stackable and dup.stack_count <= 0:
			dup.stack_count = 1
		trade_inventory.add_item(dup)
	
	if npc_data.base_caps > 0:
		var caps = load("res://resources/itemsdata/currency/gurts.tres")
		if caps:
			caps = caps.duplicate()
			caps.instance_id = str(Time.get_unix_time_from_system()) + "_" + str(randi())
			caps.stack_count = npc_data.base_caps
			trade_inventory.add_item(caps)

func _on_mind_check_tick():
	if not npc_data:
		return
	
	var main = get_tree().current_scene
	if not main:
		return
	if not "player_grid_pos" in main:
		return
	
	var player_grid: Vector2i = main.player_grid_pos
	var dist = HexGridHelper.hex_distance(grid_position, player_grid)
	
	if dist <= npc_data.mind_check_radius:
		if not _mind_evaluated:
			_mind_evaluated = true
		var rel_mgr = get_node_or_null("/root/RelationManager")
		if rel_mgr:
			rel_mgr.ensure_updated(name)

# =============================================================================
# ЗАЩИТА ЗОН
# =============================================================================
func get_zone_pc(zone: String) -> int:
	var total_pc: int = 0
	if current_race and current_race.natural_pc.has(zone):
		total_pc += current_race.natural_pc[zone]
	for layer in range(4, 0, -1):
		var item = equipped.get(zone, {}).get(layer, null)
		if item is ArmorData:
			total_pc += item.get_zone_pc(zone)
	return total_pc

func get_zone_dr(zone: String, damage_type: String) -> float:
	var resists: Array = []
	if current_race and current_race.natural_dr.has(zone):
		var nat = current_race.natural_dr[zone].get(damage_type, 0)
		if nat > 0:
			resists.append(nat / 100.0)
	for layer in range(4, 0, -1):
		var item = equipped.get(zone, {}).get(layer, null)
		if item is ArmorData:
			var dr_val = item.get_zone_dr(zone, damage_type)
			if dr_val > 0:
				resists.append(dr_val / 100.0)
	return Formulas.calculate_diminishing_resist(resists)

func get_facing() -> int:
	return 0

# =============================================================================
# УРОН
# =============================================================================
func apply_ranged_damage(damage: int, _body_part: String, is_crit: bool, _crit_level: int) -> void:
	if is_dead:
		return
	current_hp -= damage
	
	var endurance = _get_npc_endurance()
	var end_factor = clamp(1.0 - (endurance - 10) * 0.02, 0.5, 1.5)
	
	var pain_gain = int(damage * 0.3 * end_factor)
	if is_crit:
		pain_gain = int(pain_gain * 1.5)
	if pain > 50:
		pain_gain = int(pain_gain * 0.5)
	pain = min(100, pain + pain_gain)
	
	var stress_gain = int(damage * 0.2)
	stress_physiological = min(100, stress_physiological + stress_gain)
	
	var blood_loss = damage * 0.005
	if is_crit:
		blood_loss *= 1.5
	blood_volume_current = max(0.0, blood_volume_current - blood_loss)
	
	var hr_spike = int(damage * 0.5)
	if is_crit:
		hr_spike = int(hr_spike * 1.5)
	hr_spike = min(hr_spike, 40)
	heart_rate = min(200, heart_rate + hr_spike)
	
	var bp_spike = int(damage * 0.3)
	bp_spike = min(bp_spike, 25)
	blood_pressure_systolic = min(200, blood_pressure_systolic + bp_spike)
	blood_pressure_diastolic = min(130, blood_pressure_diastolic + int(bp_spike * 0.6))
	
	breathing_rate = min(35, breathing_rate + int(damage * 0.2))
	
	recalc_derived_physiology()
	
	if CombatManager.damage_debug_enabled:
		print("[NPC] %s получил %d урона (crit=%s). END-фактор: %.2f. HP: %d/%d, боль: %d, ЧСС: %d" % [
			name, damage, is_crit, end_factor, current_hp, npc_data.max_hp if npc_data else 0, pain, heart_rate
		])
	
	if current_hp <= 0:
		current_hp = 0
		die()

func apply_damage(amount: int, damage_type: String = "physical") -> void:
	if is_dead:
		return
	current_hp -= amount
	pain = min(100, pain + int(amount * 0.3))
	blood_volume_current = max(0.0, blood_volume_current - amount * 0.005)
	recalc_derived_physiology()
	if CombatManager.damage_debug_enabled:
		print("NPC получил ", amount, " урона (", damage_type, "). Осталось HP: ", current_hp)
	if current_hp <= 0:
		current_hp = 0
		die()

func take_damage(amount: int, _type: String = "physical"):
	if immortal and current_hp <= 1:
		current_hp = 1
		return
	current_hp -= amount
	pain = min(100, pain + int(amount * 0.3))
	blood_volume_current = max(0.0, blood_volume_current - amount * 0.005)
	recalc_derived_physiology()
	if current_hp <= 0:
		current_hp = 0
		die()

func die():
	var body = preload("res://scenes/LootableBody.tscn").instantiate()
	var loot_inv = InventoryState.new()
	
	var ammo = load("res://resources/itemsdata/ammo/6.5x39_ap.tres")
	if not ammo:
		ammo = load("res://resources/itemsdata/ammo/762x39_fmj_barnaul.tres")
	if ammo:
		ammo = ammo.duplicate()
		ammo.instance_id = str(randi()) + "_" + str(Time.get_unix_time_from_system())
		ammo.stack_count = 10
		loot_inv.add_item(ammo)
	
	# Перенос экипировки и торгового инвентаря в труп
	for zone in equipped.keys():
		for layer in equipped[zone].keys():
			var it = equipped[zone][layer]
			if it:
				loot_inv.add_item(it)
				equipped[zone][layer] = null
	
	for item in trade_inventory.items:
		if item:
			loot_inv.add_item(item)
	trade_inventory.items.clear()
	
	var img = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color.GREEN)
	var tex = ImageTexture.create_from_image(img)
	
	if body.has_method("setup"):
		body.setup(loot_inv, tex)
	else:
		body.container_inventory = loot_inv
	
	get_parent().add_child(body)
	body.global_position = global_position
	died.emit()
	body.add_to_group("lootable_bodies")
	queue_free()

func _on_input_event(_viewport, event, _shape_idx):
	if event is InputEventMouseButton and event.is_pressed() and event.button_index == MOUSE_BUTTON_LEFT:
		if is_dead:
			emit_signal("clicked", self)

func _generate_loot():
	if not npc_data or not npc_data.loot_table:
		return
	var generated = npc_data.loot_table.generate()
	for item in generated:
		loot_items.append(item)
	loot_generated = true

func clear_loot():
	loot_items.clear()
	loot_generated = false

# =============================================================================
# СЕТЕВАЯ СИНХРОНИЗАЦИЯ
# =============================================================================

@rpc("authority", "call_local", "reliable")
func sync_npc_hp(new_hp: int):
	current_hp = new_hp
	if current_hp <= 0 and not is_dead:
		die()

@rpc("authority", "call_local", "reliable")
func sync_npc_position(new_pos: Vector2):
	position = new_pos
	var main = get_tree().current_scene
	if main and main.has_node("HexMapLayer"):
		var hex_map = main.get_node("HexMapLayer")
		grid_position = hex_map.local_to_map(new_pos)

@rpc("authority", "call_local", "reliable")
func sync_npc_dead():
	die()

@rpc("authority", "call_local", "reliable")
func sync_npc_state(new_hp: int, new_pos: Vector2, is_dead_state: bool):
	current_hp = new_hp
	position = new_pos
	if is_dead_state and not is_dead:
		die()
	elif not is_dead_state and is_dead:
		is_dead = false

func update_npc_networked(new_hp: int, new_pos: Vector2):
	if multiplayer.is_server():
		sync_npc_hp.rpc(new_hp)
		sync_npc_position.rpc(new_pos)
	else:
		rpc_id(1, "_request_npc_update", new_hp, new_pos)

@rpc("any_peer", "call_local", "reliable")
func _request_npc_update(new_hp: int, new_pos: Vector2):
	if not multiplayer.is_server():
		return
	sync_npc_hp.rpc(new_hp)
	sync_npc_position.rpc(new_pos)

func _get_npc_endurance() -> int:
	var base_val = 10
	if npc_data:
		if "endurance" in _npc_dict:
			base_val = int(_npc_dict["endurance"])
		elif "attributes" in _npc_dict:
			var attrs = _npc_dict["attributes"]
			if attrs is Dictionary and attrs.has("endurance"):
				base_val = int(attrs["endurance"])
	
	if organs:
		var lung_l = organs.get_organ_hp_ratio("lungs_left")
		var lung_r = organs.get_organ_hp_ratio("lungs_right")
		if lung_l <= 0.0 or lung_r <= 0.0:
			base_val = int(base_val * 0.8)
		if lung_l <= 0.0 and lung_r <= 0.0:
			base_val = 1
			
	return base_val

func get_endurance() -> int:
	return _get_npc_endurance()

func get_organs() -> CharacterOrgans:
	return organs

func add_wound(wound: WoundData):
	wounds.append(wound)

func remove_wound(wound: WoundData):
	wounds.erase(wound)

func get_total_bleed_rate() -> float:
	var total = 0.0
	for w in wounds:
		if not w.is_bandaged:
			total += w.bleed_rate
	return total
