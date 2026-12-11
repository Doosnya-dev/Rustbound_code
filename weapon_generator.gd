@tool
extends EditorScript

const OUTPUT_DIR = "res://resources/itemsdata/weapons/"

const BARREL_DEFAULTS = {
	"pistols": 120, "smg": 200, "shotguns": 500, "rifles": 415,
	"marksman": 620, "heavy_weapons": 600, "energy": 450,
	"throwing": 0, "melee": 0, "unarmed": 0, "explosives": 0
}

const RECOIL_DEFAULTS = {
	"pistols": 2.0, "smg": 1.5, "shotguns": 4.0, "rifles": 3.0,
	"marksman": 4.5, "heavy_weapons": 6.0, "energy": 2.0,
	"throwing": 0.0, "melee": 0.0, "unarmed": 0.0, "explosives": 0.0
}

# =============================================================================
# СТАНДАРТНОЕ (XX-XXI)
# =============================================================================
const TABLE_STANDARD = """item_id	display_name	weapon_type	damage_min	damage_max	damage_type	armor_penetration	base_accuracy	base_crit_chance	ap_cost_single	ap_cost_auto	magazine_size	weight	base_value	required_skill_id	required_skill_value	required_strength
colt_m1911a1	Colt M1911A1	pistols	14	18	physical	5	5	5	1	—	7	1.1	200	pistols	25	3
tt_tokarev	ТТ (Тульский Токарева)	pistols	12	16	physical	15	0	5	1	—	8	0.9	150	pistols	20	3
browning_hipower	Browning Hi-Power	pistols	13	17	physical	5	10	5	1	—	13	0.9	250	pistols	30	3
walther_p38	Walther P38	pistols	12	16	physical	5	5	5	1	—	8	0.9	180	pistols	20	3
pm_makarov	Пистолет Макарова (ПМ)	pistols	10	14	physical	0	5	5	1	—	8	0.7	120	pistols	15	2
beretta_92	Beretta 92	pistols	13	17	physical	5	10	5	1	—	15	0.9	220	pistols	25	3
glock_17	Glock 17	pistols	12	16	physical	5	10	5	1	—	17	0.6	300	pistols	20	2
sig_p226	SIG Sauer P226	pistols	13	17	physical	5	15	5	1	—	15	0.9	350	pistols	30	3
hk_usp	HK USP	pistols	13	17	physical	5	10	5	1	—	12	0.9	280	pistols	25	3
fn_fiveseven	FN Five-seveN	pistols	11	15	physical	20	10	5	1	—	20	0.6	400	pistols	35	2
pl_15	ПЛ-15 (Пистолет Лебедева)	pistols	13	17	physical	5	15	5	1	—	14	0.8	350	pistols	30	3
udav_6p72	«Удав» (6П72)	pistols	14	18	physical	25	5	5	1	—	18	1.0	450	pistols	40	4
mp40	MP 40	smg	10	14	physical	0	-5	5	2	3	32	4.0	200	smg	25	3
ppsh41	ППШ-41	smg	11	15	physical	5	-10	5	2	3	71	5.4	250	smg	30	4
m3_greasegun	M3 «Grease Gun»	smg	12	16	physical	5	-5	5	2	3	30	3.7	150	smg	20	3
uzi	Uzi	smg	11	15	physical	5	0	5	2	3	25	3.5	220	smg	25	3
hk_mp5	HK MP5	smg	12	16	physical	5	10	5	2	3	30	2.9	400	smg	35	3
pp19_bizon	ПП-19 «Бизон-2»	smg	11	15	physical	5	0	5	2	3	64	2.7	300	smg	30	3
pp2000	ПП-2000	smg	11	15	physical	5	5	5	2	3	20	1.4	280	smg	25	2
kriss_vector	KRISS Vector	smg	13	17	physical	5	15	5	2	3	25	2.7	500	smg	40	3
izh27	Двустволка ИЖ-27	shotguns	40	55	physical	0	-15	5	2	—	2	3.5	150	shotguns	20	4
remington_870	Remington 870	shotguns	45	60	physical	5	-10	5	2	—	5	3.5	250	shotguns	30	4
mossberg_500	Mossberg 500	shotguns	45	60	physical	5	-10	5	2	—	6	3.3	250	shotguns	30	4
spas12	SPAS-12	shotguns	45	60	physical	5	-5	5	2	3	8	4.4	500	shotguns	40	5
saiga12	Сайга-12	shotguns	45	60	physical	5	-5	5	2	3	8	3.6	400	shotguns	35	4
benelli_m4	Benelli M4 Super 90	shotguns	45	60	physical	5	0	5	2	3	7	3.8	600	shotguns	40	4
keltec_ksg	Kel-Tec KSG	shotguns	45	60	physical	5	-5	5	2	—	14	3.1	550	shotguns	40	4
stg44	Sturmgewehr 44	rifles	20	28	physical	15	-5	5	2	4	30	4.6	600	rifles	40	5
ak47	Автомат Калашникова (АК-47)	rifles	18	26	physical	15	0	5	2	4	30	4.3	500	rifles	40	4
m16	M16	rifles	16	24	physical	10	10	5	2	4	20	3.2	550	rifles	35	3
steyr_aug	Steyr AUG	rifles	16	24	physical	10	15	5	2	4	30	3.6	600	rifles	40	3
m4_carbine	M4 Carbine	rifles	16	24	physical	10	5	5	2	4	30	2.9	600	rifles	35	3
ak12	АК-12	rifles	16	24	physical	10	5	5	2	4	30	3.3	550	rifles	40	4
m7_xm7	M7 (SIG Sauer XM7)	rifles	22	30	physical	25	10	5	2	4	20	4.5	800	rifles	50	5
rm277	RM277	rifles	22	30	physical	25	15	5	2	4	20	3.9	850	rifles	50	5
qbz191	QBZ-191	rifles	18	26	physical	15	5	5	2	4	30	3.5	550	rifles	40	4
svt40	СВТ-40	marksman	32	45	physical	25	5	10	3	—	10	3.9	400	marksman	45	4
sks	СКС	marksman	22	30	physical	15	10	5	2	—	10	3.8	350	marksman	35	4
m14	M14	marksman	35	48	physical	25	15	10	3	5	20	5.2	600	marksman	50	5
svd	СВД	marksman	35	45	physical	30	30	10	3	—	10	4.5	800	marksman	60	5
m110_sass	M110 SASS	marksman	35	48	physical	30	30	10	3	—	20	6.4	1000	marksman	60	5
svch	СВЧ (Чукавина)	marksman	35	45	physical	30	30	10	3	—	10	4.2	900	marksman	60	5
qbu191	QBU-191	marksman	35	48	physical	25	25	10	3	—	20	4.5	800	marksman	55	5
tigr	«Тигр»	marksman	35	45	physical	30	30	10	3	—	5	4.3	700	marksman	55	5
dp27	ДП-27	heavy_weapons	28	40	physical	15	-10	5	3	5	47	11.0	600	heavy_weapons	45	6
m2hb	Браунинг M2HB	heavy_weapons	80	120	physical	50	-20	5	5	—	100	38.0	2000	heavy_weapons	70	8
rpd	РПД	heavy_weapons	20	30	physical	15	-5	5	3	5	100	7.4	700	heavy_weapons	45	5
m60	M60	heavy_weapons	25	35	physical	25	-10	5	3	5	100	10.5	900	heavy_weapons	50	6
rpk	РПК	heavy_weapons	18	28	physical	15	-5	5	3	5	40	5.1	650	heavy_weapons	45	5
m249_saw	FN Minimi / M249 SAW	heavy_weapons	16	26	physical	10	0	5	3	5	200	7.5	1000	heavy_weapons	50	5
lsat_lmg	LSAT LMG	heavy_weapons	16	26	physical	10	5	5	3	5	100	5.0	1200	heavy_weapons	50	4
qjy201	QJY-201	heavy_weapons	25	35	physical	25	-5	5	3	5	100	9.0	900	heavy_weapons	50	6"""

# =============================================================================
# ПЕРЕХОДНОЕ (2030-2050) — с расширенными колонками для особых стволов
# =============================================================================
const TABLE_TRANSITION = """item_id	display_name	weapon_type	damage_min	damage_max	damage_type	armor_penetration	base_accuracy	base_crit_chance	ap_cost_single	ap_cost_auto	magazine_size	weight	base_value	required_skill_id	required_skill_value	required_strength	fire_modes	auto_rounds	burst_rounds	ap_cost_burst	force_duplex	compatible_magazines	compatible_ammo_types
grach_m2	«Грач-М2»	pistols	15	20	physical	30	10	5	1	—	18	1.0	550	pistols	45	4
m17a2_pathfinder	M17A2 «Pathfinder»	pistols	14	19	physical	25	15	5	1	—	17	0.8	600	pistols	45	3
qsz2035_jian	QSZ-2035 «Jian»	pistols	13	18	physical	30	10	5	1	—	20	0.7	550	pistols	45	3
revolver_vityaz	Револьвер «Витязь»	pistols	18	24	physical	15	5	10	1	—	6	1.2	700	pistols	40	4
ppk2030_hornet	ППК-2030 «Шершень»	smg	13	17	physical	10	10	5	2	3	30	2.2	450	smg	35	3
mp2040_phantom	MP-2040 «Phantom»	smg	14	18	physical	15	15	5	2	3	30	2.8	650	smg	45	3
qcw2038_ghost	QCW-2038 «Ghost»	smg	13	17	physical	20	10	5	2	3	50	2.5	600	smg	45	3
vepr2045	«Вепрь-2045»	shotguns	50	70	physical	15	-5	5	2	3	10	4.0	700	shotguns	50	5
m1014a1_breacher	M1014A1 «Breacher»	shotguns	50	70	physical	20	0	5	2	3	8	4.2	800	shotguns	50	5
ks2048_dragon	KS-2048 «Dragon»	shotguns	50	70	physical	15	-5	5	2	—	14	3.5	750	shotguns	50	5
ak2040_vepr	АК-2040 «Вепрь»	rifles	20	30	physical	25	10	5	2	4	30	3.5	700	rifles	50	4
m8a2_guardian	M8A2 «Guardian»	rifles	22	32	physical	30	15	5	2	4	30	3.8	900	rifles	55	4
qbz2045_qilin	QBZ-2045 «Qilin»	rifles	22	32	physical	25	15	5	2	4	30	3.5	850	rifles	55	4
a61_kord	А-61 «Корд»	rifles	35	50	physical	30	15	10	5	6	40	4.2	2200	rifles	55	6	auto	5	3	9	true	a61_40rd_mag|a61_60rd_mag	6.5x39_fmj_vepr|6.5x39_hpbt|6.5x39_ap
ar2047_legion	AR-2047 «Legion»	rifles	24	34	physical	35	10	5	2	4	30	4.0	800	rifles	50	5
soyuz2049	«Союз-2049»	rifles	24	34	physical	30	15	5	2	4	30	4.2	850	rifles	55	5
sv2038_taiga	СВ-2038 «Тайга»	marksman	40	55	physical	40	35	10	3	—	10	4.8	1000	marksman	65	5
m110a3_reaper	M110A3 «Reaper»	marksman	42	58	physical	45	40	10	3	—	20	7.0	1200	marksman	70	5
qbu2043_shao	QBU-2043 «Shao»	marksman	40	55	physical	40	35	10	3	—	20	5.0	1100	marksman	65	5
rpk2040_krechet	РПК-2040 «Кречет»	heavy_weapons	22	32	physical	25	0	5	3	5	100	6.0	900	heavy_weapons	55	6
m250_vindicator	M250 «Vindicator»	heavy_weapons	26	38	physical	40	5	5	3	5	100	6.5	1200	heavy_weapons	60	5
qjy2044_feng	QJY-2044 «Feng»	heavy_weapons	28	40	physical	35	0	5	3	5	100	10.0	1100	heavy_weapons	60	6"""

# =============================================================================
# ЭНЕРГЕТИЧЕСКОЕ
# =============================================================================
const TABLE_ENERGY = """item_id	display_name	weapon_type	damage_min	damage_max	damage_type	armor_penetration	base_accuracy	base_crit_chance	ap_cost_single	ap_cost_auto	magazine_size	weight	base_value	required_skill_id	required_skill_value	required_strength
m2052_helios	M-2052 «Helios»	energy	28	38	energy	20	15	5	2	3	50	4.0	1500	energy	50	3
aep7_spark	AEP-7 «Spark»	energy	20	28	energy	10	10	5	1	—	7	1.5	800	energy	40	2
xls70_sunbeam	XLS-70 «Sunbeam»	energy	35	50	energy	30	5	5	3	5	200	12.0	3000	energy	60	6
lk4_svetoch	ЛК-4 «Светоч»	energy	25	35	energy	20	15	5	2	3	40	3.5	1200	energy	50	3
zharptitsa_pp2054	«Жар-Птица» ПП-2054	energy	35	50	plasma	40	5	5	2	—	2	2.8	1800	energy	55	4
apv2065_samum	АПВ-2065 «Самум»	energy	40	60	plasma	50	10	5	2	4	30	5.5	2500	energy	60	5
pv2068_vikhr	ПВ-2068 «Вихрь»	energy	45	65	plasma	55	20	5	3	—	10	4.8	2800	energy	65	5
pk2070_shkval	ПК-2070 «Шквал»	energy	40	60	plasma	50	10	5	2	3	6	3.5	2200	energy	60	4
ptp2074_grad	ПТП-2074 «Град»	energy	60	90	plasma	70	0	5	4	—	200	14.0	4000	energy	70	7
po2078_geenna	ПО-2078 «Геенна»	energy	50	80	plasma	60	-10	5	3	—	50	6.0	3500	energy	65	5
tsar_m	Револьвер «Царь-М»	energy	60	85	electric	70	10	10	2	—	6	2.5	5000	energy	70	5
rv2069_strela	РВ-2069 «Стрела»	energy	70	100	electric	80	30	10	3	—	10	5.0	4500	energy	75	5
rt2074_molot	РТ-2074 «Молот»	energy	90	130	electric	90	20	10	4	—	5	9.0	6000	energy	80	6
rsh2081_uragan	РШ-2081 «Ураган»	energy	65	95	electric	75	15	10	3	5	30	7.0	5500	energy	75	6
bars_m	«Барс-М»	energy	80	120	plasma	100	25	15	3	—	12	6.5	10000	energy	90	6
skif_b	«Скиф-Б»	pistols	14	18	physical	10	15	5	1	—	15	0.8	800	pistols	40	3"""

# =============================================================================
# ПРИМИТИВНОЕ
# =============================================================================
const TABLE_PRIMITIVE = """item_id	display_name	weapon_type	damage_min	damage_max	damage_type	armor_penetration	base_accuracy	base_crit_chance	ap_cost_single	ap_cost_auto	magazine_size	weight	base_value	required_skill_id	required_skill_value	required_strength
crowbar	Монтировка	melee	8	12	physical	5	0	5	2	—	0	2.0	30	melee	0	3
shiv	Заточка	melee	6	10	physical	10	5	10	1	—	0	0.5	20	melee	0	2
baseball_bat	Бейсбольная бита	melee	10	16	physical	0	-5	5	2	—	0	1.5	40	melee	10	3
lead_pipe	Свинцовая труба	melee	9	14	physical	5	-5	5	2	—	0	2.5	35	melee	5	3
machete	Мачете	melee	12	18	physical	5	0	10	2	—	0	1.2	50	melee	15	3
spear	Копьё	melee	10	16	physical	15	0	10	2	—	0	2.0	40	melee	10	4
flail	Кистень	melee	12	20	physical	10	-10	10	2	—	0	2.5	60	melee	20	4
spiked_club	Дубина с шипами	melee	14	22	physical	10	-10	5	3	—	0	3.0	50	melee	15	5
sawn_off_shotgun	Обрез	shotguns	40	60	physical	5	-20	5	2	—	2	2.5	100	shotguns	20	3
zip_gun	Самопал («Поджигай»)	pistols	10	14	physical	0	-15	5	1	—	1	0.8	30	pistols	10	2
air_rifle	Пневматическая винтовка	rifles	6	10	physical	0	5	5	2	—	1	2.5	80	rifles	10	2
pipe_shotgun	Дробовик из труб	shotguns	45	65	physical	5	-15	5	2	—	4	3.5	120	shotguns	25	4
bow	Лук	throwing	12	18	physical	5	5	10	2	—	1	1.0	50	throwing	15	3
crossbow	Арбалет	throwing	18	26	physical	15	10	10	2	—	1	2.5	150	throwing	25	3
throwing_knife	Метательный нож	throwing	8	12	physical	10	10	10	1	—	0	0.3	15	throwing	10	2
molotov	Коктейль Молотова	throwing	20	30	fire	0	0	5	2	—	0	0.5	25	throwing	10	2
dynamite_bundle	Связка динамита	explosives	50	80	explosive	30	-10	5	3	—	0	2.0	100	explosives	20	3
can_grenade	Граната из банки	explosives	30	50	explosive	10	-10	5	2	—	0	0.8	40	explosives	15	2
rock	Камень	throwing	4	8	physical	0	-5	5	1	—	0	0.5	1	throwing	0	1
nail_gun	Гвоздемёт	pistols	6	10	physical	5	-5	5	1	—	10	1.5	60	pistols	15	2
musket	Мушкет	rifles	25	35	physical	20	-10	10	3	—	1	4.0	150	rifles	20	4
matchlock_pistol	Пистоль «Фитильный»	pistols	12	18	physical	10	-15	10	2	—	1	1.2	80	pistols	15	3
break_action	Ружьё «Переломка»	shotguns	40	60	physical	10	-5	5	2	—	1	3.0	120	shotguns	20	4
fn_p90	FN P90	smg	13	17	physical	15	10	5	2	3	50	2.6	700	smg	40	3
luger_p08	Luger P08	pistols	11	15	physical	5	15	5	1	—	8	0.9	250	pistols	25	2
mac10	MAC-10	smg	10	14	physical	5	-10	5	2	4	32	3.2	200	smg	25	3
mp7	HK MP7	smg	12	16	physical	20	10	5	2	3	40	1.9	650	smg	40	2
tec9	TEC-9	smg	12	16	physical	5	-5	5	2	3	32	1.8	120	smg	20	2
thompson_m1a1	Thompson M1A1	smg	13	17	physical	10	5	5	2	4	30	4.8	350	smg	35	4
awp_l96	AWP (L96)	marksman	75	95	physical	50	40	10	4	—	5	6.5	2500	marksman	75	6
armsel_striker	Armsel Striker	shotguns	45	60	physical	10	-5	5	2	—	12	4.2	400	shotguns	35	4
ump45	HK UMP45	smg	14	18	physical	15	10	5	2	3	25	2.5	550	smg	40	3"""


func _run():
	var dir = DirAccess.open("res://resources/itemsdata/")
	if dir and not dir.dir_exists("weapons"):
		dir.make_dir("weapons")
	
	var all_rows = []
	all_rows.append_array(_parse_tsv(TABLE_STANDARD))
	all_rows.append_array(_parse_tsv(TABLE_TRANSITION))
	all_rows.append_array(_parse_tsv(TABLE_ENERGY))
	all_rows.append_array(_parse_tsv(TABLE_PRIMITIVE))
	
	var created = 0
	var updated = 0
	var errors = 0
	
	for row in all_rows:
		var item_id = row.get("item_id", "")
		if item_id == "":
			continue
		
		var path = OUTPUT_DIR + item_id + ".tres"
		var weapon: WeaponData
		var existed = ResourceLoader.exists(path)
		
		if existed:
			var loaded = load(path)
			if loaded is WeaponData:
				weapon = loaded
				updated += 1
			else:
				weapon = WeaponData.new()
				created += 1
		else:
			weapon = WeaponData.new()
			created += 1
		
		weapon.item_id = item_id
		weapon.display_name = row.get("display_name", item_id)
		weapon.weapon_type = row.get("weapon_type", "rifles")
		weapon.damage_min = _parse_int(row.get("damage_min", "1"), 1)
		weapon.damage_max = _parse_int(row.get("damage_max", "1"), 1)
		weapon.damage_type = row.get("damage_type", "physical")
		weapon.weapon_accuracy = _parse_int(row.get("base_accuracy", "0"), 0)
		weapon.base_crit_chance = _parse_int(row.get("base_crit_chance", "5"), 5)
		weapon.ap_cost_single = _parse_int(row.get("ap_cost_single", "1"), 1)
		
		var wtype = weapon.weapon_type
		
		# --- РЕЖИМЫ СТРЕЛЬБЫ ---
		var fire_modes_str = row.get("fire_modes", "")
		if fire_modes_str != "":
			# Прямо из таблицы
			var modes_arr: Array[String] = []
			for m in fire_modes_str.split(",", false):
				modes_arr.append(m.strip_edges())
			weapon.fire_modes = modes_arr
		else:
			# По ap_cost_auto
			var ap_auto_str = row.get("ap_cost_auto", "—")
			if ap_auto_str == "—" or ap_auto_str == "":
				weapon.ap_cost_auto = 0
				var m: Array[String] = ["semi"]
				weapon.fire_modes = m
			else:
				weapon.ap_cost_auto = _parse_int(ap_auto_str, 4)
				var m: Array[String] = ["semi", "auto"]
				weapon.fire_modes = m
		
		weapon.ap_cost_burst = _parse_int(row.get("ap_cost_burst", "2"), 2)
		weapon.auto_rounds = _parse_int(row.get("auto_rounds", "5"), 5)
		weapon.burst_rounds = _parse_int(row.get("burst_rounds", "3"), 3)
		weapon.force_duplex = _parse_bool(row.get("force_duplex", "false"), false)
		
		weapon.magazine_size = _parse_int(row.get("magazine_size", "0"), 0)
		weapon.weight = _parse_float(row.get("weight", "1.0"), 1.0)
		weapon.base_value = _parse_int(row.get("base_value", "100"), 100)
		weapon.required_skill_id = row.get("required_skill_id", "")
		weapon.required_skill_value = _parse_int(row.get("required_skill_value", "0"), 0)
		weapon.required_strength = _parse_int(row.get("required_strength", "0"), 0)
		
		# --- КАЛИБР ---
		weapon.barrel_length_mm = BARREL_DEFAULTS.get(wtype, 400)
		weapon.has_rifling = true
		weapon.current_barrel_wear = 100
		weapon.barrel_wear_min = 15
		
		weapon.recoil = RECOIL_DEFAULTS.get(wtype, 3.0)
		weapon.max_recoil_penalty = 40.0
		
		weapon.is_modular = false
		weapon.base_root_type = ""
		var empty_slots: Array[String] = []
		weapon.attachment_slots = empty_slots
		weapon.installed_mods = {}
		
		weapon.base_caliber = _infer_caliber_for_weapon(item_id)
		var empty_sup: Array[String] = []
		weapon.supported_calibers = empty_sup
		
		# --- МАГАЗИНЫ ---
		var mags_str = row.get("compatible_magazines", "")
		if mags_str != "":
			var mags_arr: Array[String] = []
			for m in mags_str.split("|", false):
				mags_arr.append(m.strip_edges())
			weapon.compatible_magazines = mags_arr
		else:
			var empty_mags: Array[String] = []
			weapon.compatible_magazines = empty_mags
		
		# --- СОВМЕСТИМЫЕ ПАТРОНЫ ---
		var ammos_str = row.get("compatible_ammo_types", "")
		if ammos_str != "":
			var ammos_arr: Array[String] = []
			for a in ammos_str.split("|", false):
				ammos_arr.append(a.strip_edges())
			weapon.compatible_ammo_types = ammos_arr
		
		weapon.base_sound_level = 100
		weapon.stackable = false
		weapon.max_stack_size = 1
		weapon.inventory_width = 2
		weapon.inventory_height = 1
		weapon.two_handed = wtype in ["smg", "shotguns", "rifles", "marksman", "heavy_weapons"]
		
		if weapon.crit_multiplier == 0.0:
			weapon.crit_multiplier = 2.0
		if weapon.reload_ap_cost == 0:
			weapon.reload_ap_cost = 2
		if weapon.max_durability == 0:
			weapon.max_durability = 100
		if weapon.durability_loss_per_shot == 0.0:
			weapon.durability_loss_per_shot = 1.0
		if weapon.min_rank_to_fire == 0:
			weapon.min_rank_to_fire = 1
		
		var err = ResourceSaver.save(weapon, path)
		if err != OK:
			printerr("Ошибка сохранения ", path, ": ", err)
			errors += 1
	
	print("[WeaponGen] Создано: ", created, ", обновлено: ", updated, ", всего: ", all_rows.size(), ", ошибок: ", errors)


func _infer_caliber_for_weapon(item_id: String) -> String:
	match item_id:
		"pm_makarov", "udav_6p72": return "9x18"
		"tt_tokarev": return "7.62x25"
		"fn_fiveseven", "fn_p90": return "5.7x28"
		"colt_m1911a1", "browning_hipower", "beretta_92", "glock_17", "sig_p226", "hk_usp", "ump45", "luger_p08": return "9x19"
		"ak47", "ak12", "rpd", "rpk", "ak2040_vepr", "rpk2040_krechet", "dp27": return "7.62x39"
		"m16", "m4_carbine", "steyr_aug", "m249_saw", "lsat_lmg", "qbz191", "m7_xm7", "rm277", "m8a2_guardian", "qbz2045_qilin": return "5.56x45"
		"svd", "m110_sass", "svch", "qbu191", "tigr", "svt40", "sks", "m14", "sv2038_taiga", "m110a3_reaper", "qbu2043_shao": return "7.62x54r"
		"m2hb": return "50bmg"
		"awp_l96": return "308"
		"izh27", "remington_870", "mossberg_500", "spas12", "saiga12", "benelli_m4", "keltec_ksg", "sawn_off_shotgun", "vepr2045", "m1014a1_breacher", "ks2048_dragon", "pipe_shotgun", "break_action": return "12g"
		"grach_m2", "m17a2_pathfinder": return "9x19"
		"qsz2035_jian": return "5.8x21"
		"soyuz2049": return "5.45x39"
		"a61_kord": return "6.5x39"
		"ar2047_legion": return "277"
		"ppk2030_hornet", "mp2040_phantom", "qcw2038_ghost", "mp40", "ppsh41", "m3_greasegun", "uzi", "hk_mp5", "pp19_bizon", "pp2000", "kriss_vector", "mac10", "mp7", "tec9", "thompson_m1a1": return "9x19"
		"revolver_vityaz": return "357"
		"skif_b": return "9x19"
	return ""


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


func _parse_int(s: String, def: int) -> int:
	return int(_parse_float(s, float(def)))


func _parse_float(s: String, def: float) -> float:
	var stripped = s.strip_edges()
	if stripped == "" or stripped == "—":
		return def
	var result = ""
	var started = false
	for c in stripped:
		if (c >= "0" and c <= "9") or c == "." or c == "-" or c == "+":
			if c == "+" and not started:
				continue
			result += c
			started = true
		elif started:
			break
	if result == "":
		return def
	return result.to_float()


func _parse_bool(s: String, def: bool) -> bool:
	var v = s.strip_edges().to_lower()
	if v == "true":
		return true
	if v == "false":
		return false
	return def
