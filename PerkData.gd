extends Resource
class_name PerkData

# =============================================================================
# === ТИП И ОСНОВНЫЕ ПАРАМЕТРЫ ===
# =============================================================================
@export var is_trait: bool = false                     # Является ли чертой (выбирается при создании персонажа)
@export var exclusive_group: String = ""               # Группа взаимоисключения (например, "pair_1" для парных черт)
@export var max_ranks: int = 1                         # Максимальное количество рангов перка

# =============================================================================
# === ОСНОВНАЯ ИНФОРМАЦИЯ ===
# =============================================================================
@export var perk_id: String = ""                       # Уникальный строковый идентификатор перка/черты
@export var display_name: String = ""                  # Отображаемое имя в интерфейсе
@export_multiline var description: String = ""         # Краткое описание сути перка/черты

# =============================================================================
# === ТРЕБОВАНИЯ (SPECIAL) ===
# =============================================================================
@export var required_level: int = 0                    # Минимальный уровень персонажа
@export var required_strength: int = 0                 # Требуемая Сила (SPECIAL)
@export var required_dexterity: int = 0                # Требуемая Ловкость (SPECIAL)
@export var required_endurance: int = 0                # Требуемая Выносливость (SPECIAL)
@export var required_perception: int = 0               # Требуемое Восприятие (SPECIAL)
@export var required_charisma: int = 0                 # Требуемая Харизма (SPECIAL)
@export var required_intelligence: int = 0             # Требуемый Интеллект (SPECIAL)
@export var required_wisdom: int = 0                   # Требуемая Мудрость (SPECIAL)
@export var required_luck: int = 0                     # Требуемая Удача (SPECIAL)
@export_multiline var special_requirement: String = "" # Особое текстовое условие (например, "Должен быть каннибалом")

# =============================================================================
# === ТРЕБОВАНИЯ (НАВЫКИ) ===
# =============================================================================
@export var required_persuasion: int = 0               # Требуемый навык Убеждения (%)
@export var required_intimidation: int = 0             # Требуемый навык Устрашения (%)
@export var required_unarmed: int = 0                  # Требуемый навык Боя без оружия (%)
@export var required_melee: int = 0                    # Требуемый навык Холодного оружия (%)
@export var required_small_guns: int = 0               # Требуемый навык Лёгкого оружия (%)
@export var required_big_guns: int = 0                 # Требуемый навык Тяжёлого оружия (%)
@export var required_energy: int = 0                   # Требуемый навык Энергетического оружия (%)
@export var required_stealth: int = 0                  # Требуемый навык Скрытности (%)
@export var required_lockpick: int = 0                 # Требуемый навык Взлома (%)
@export var required_medicine: int = 0                 # Требуемый навык Медицины (%)
@export var required_repair: int = 0                   # Требуемый навык Ремонта (%)
@export var required_survival: int = 0                 # Требуемый навык Выживания (%)
@export var required_barter: int = 0                   # Требуемый навык Бартера (%)
@export var required_sexuality: int = 0                # Требуемый навык Сексуальности (%)
@export var required_explosives: int = 0               # Требуемый навык Взрывчатки (%)
@export var required_piloting: int = 0                 # Требуемый навык Пилотирования (%)
@export var required_wasteland_lore: int = 0           # Требуемый навык Знания Пустоши (%)
@export var required_leadership: int = 0               # Требуемый навык Лидерства (%)

# =============================================================================
# === БОНУСЫ К SPECIAL (ПЛОСКИЕ) ===
# =============================================================================
@export var strength_bonus: int = 0                    # +N к Силе
@export var dexterity_bonus: int = 0                   # +N к Ловкости
@export var endurance_bonus: int = 0                   # +N к Выносливости
@export var charisma_bonus: int = 0                    # +N к Харизме
@export var intelligence_bonus: int = 0                # +N к Интеллекту
@export var wisdom_bonus: int = 0                      # +N к Мудрости
@export var luck_bonus: int = 0                        # +N к Удаче

# =============================================================================
# === БОНУСЫ К НАВЫКАМ (ПЛОСКИЕ, В ПРОЦЕНТАХ) ===
# =============================================================================
@export var persuasion_bonus: int = 0                  # +N% к Убеждению
@export var intimidation_bonus: int = 0                # +N% к Устрашению
@export var unarmed_bonus: int = 0                     # +N% к Бою без оружия
@export var melee_bonus: int = 0                       # +N% к Холодному оружию
@export var small_guns_bonus: int = 0                  # +N% к Лёгкому оружию
@export var big_guns_bonus: int = 0                    # +N% к Тяжёлому оружию
@export var energy_bonus: int = 0                      # +N% к Энергетическому оружию
@export var stealth_bonus: int = 0                     # +N% к Скрытности
@export var lockpick_bonus: int = 0                    # +N% к Взлому
@export var medicine_bonus: int = 0                    # +N% к Медицине
@export var repair_bonus: int = 0                      # +N% к Ремонту
@export var survival_bonus: int = 0                    # +N% к Выживанию
@export var barter_bonus: int = 0                      # +N% к Бартеру
@export var sexuality_bonus: int = 0                   # +N% к Сексуальности
@export var explosives_bonus: int = 0                  # +N% к Взрывчатке
@export var piloting_bonus: int = 0                    # +N% к Пилотированию
@export var wasteland_lore_bonus: int = 0              # +N% к Знанию Пустоши
@export var leadership_bonus: int = 0                  # +N% к Лидерству

# =============================================================================
# === ПРОЦЕНТНЫЕ МОДИФИКАТОРЫ ===
# =============================================================================
@export var explosion_resistance_percent: int = 0      # +% к сопротивлению урону от взрывов
@export var dodge_chance_percent: int = 0              # +% к шансу уклонения от атак
@export var carry_weight_percent: int = 0              # +% к максимальному переносимому весу
@export var melee_damage_percent: int = 0              # +% к урону в ближнем бою
@export var healing_received_percent: int = 0          # +% к эффективности получаемого лечения
@export var price_modifier_percent: int = 0            # +% к ценам покупки (отрицательное = скидка)
@export var exp_gain_percent: int = 0                  # +% к получаемому опыту
@export var crit_chance_percent: int = 0               # +% к шансу критического удара в бою
@export var crit_damage_percent: int = 0               # +% к урону критических атак
@export var fire_damage_taken_percent: int = 0         # +% к получаемому урону от огня
@export var radiation_resistance_percent: int = 0      # +% к сопротивлению радиации
@export var all_skills_percent: int = 0                # +% ко всем навыкам одновременно
@export var weapon_spread_percent: int = 0             # Изменение разброса оружия (положительное = хуже точность)
@export var normal_food_heal_percent: int = 0          # +% к лечению обычной едой
@export var energy_resistance_percent: int = 0         # +% к сопротивлению энергетическому оружию

# =============================================================================
# === БОНУСЫ К ОЧКАМ ДЕЙСТВИЙ (ОД/AP) ===
# =============================================================================
@export var action_points_bonus: int = 0               # +N к максимальным ОД за ход
@export var action_points_if_still_bonus: int = 0      # +N ОД, если персонаж не двигался в прошлом ходу
@export var action_points_on_hit: int = 0              # +N ОД на следующий ход после получения урона

# =============================================================================
# === ФЛАГИ (ГАЛОЧКИ) ===
# =============================================================================
@export var no_heavy_weapon_penalty: bool = false      # Убирает штраф точности при использовании тяжёлого оружия
@export var cannot_wear_above_light_armor: bool = false # Запрещает носить среднюю и тяжёлую броню
@export var knockback_immunity: bool = false           # Иммунитет к отбрасыванию
@export var stun_immunity: bool = false                # Иммунитет к оглушению
@export var cannot_use_cover: bool = false             # Запрещает использовать укрытия
@export var cannot_use_simple_melee: bool = false      # Запрещает использовать простое холодное оружие
@export var cannot_read_books: bool = false            # Не позволяет читать книги навыков
@export var quest_log_as_icons: bool = false           # Журнал квестов отображается пиктограммами вместо текста
@export var double_skillbook_exp: bool = false         # Удваивает опыт от прочтения книг навыков
@export var can_read_holodisks_secrets: bool = false   # Позволяет читать секретные данные на голодисках
@export var porn_studio_discount: bool = false         # Даёт скидку в порностудии
@export var chance_to_stun_on_terminal: bool = false   # Шанс оглушить врага при взломе терминала
@export var cannot_discard_magazine: bool = false      # Запрещает выбрасывать магазины (механика перезарядки)
@export var nightmare_sleep_penalty: bool = false      # Сон вызывает кошмары (штраф после пробуждения)
@export var cannot_use_drugs: bool = false             # Запрещает использовать любые наркотики
@export var casino_win_then_banned: bool = false       # После нескольких выигрышей в казино вас выгоняют
@export var blood_screen_on_crit: bool = false         # При критическом ранении экран заливает кровью
@export var self_explode_on_death: bool = false        # Персонаж взрывается при смерти
@export var fake_healthbar: bool = false               # Полоска здоровья отображается неверно (обман)
@export var herbivore_double_heal: bool = false        # Растительная пища лечит вдвое больше
@export var meat_causes_poison: bool = false           # Любое мясо вызывает отравление
@export var cannot_refuse_trade: bool = false          # Нельзя отказаться от предложенной сделки
@export var companion_double_fee: bool = false         # Компаньоны требуют двойную плату
@export var reaction_always_zero: bool = false         # Реакция NPC всегда нейтральная
@export var persuasion_fail_chance_percent: int = 0    # Дополнительный шанс провала проверок убеждения (%)
@export var immune_to_seduction: bool = false          # Иммунитет к попыткам соблазнения
@export var cannot_flee_combat: bool = false           # Запрещает убегать из боя
@export var cannot_force_doors: bool = false           # Запрещает выбивать запертые двери
@export var cannot_use_light_guns: bool = false        # Запрещает использовать лёгкое огнестрельное оружие

# =============================================================================
# === СПЕЦИАЛЬНЫЕ МНОЖИТЕЛИ ===
# =============================================================================
@export var armor_repair_cost_multiplier: float = 1.0  # Множитель стоимости починки брони
@export var companion_fee_multiplier: float = 1.0      # Множитель платы компаньонам
@export var crit_success_chance_percent: int = 0       # +% к шансу критического успеха (навыки/проверки)
@export var weapon_jam_chance_percent: int = 0         # +% к шансу заклинивания оружия
@export var cannibal_heal_percent: int = 0             # Процент HP, восстанавливаемый при поедании трупов
@export var auto_lose_money_percent: int = 0           # % крышек, теряемых автоматически каждые 24ч
@export var explosives_damage_percent: int = 0         # +% к урону от взрывчатки
@export var explosives_jam_chance_percent: int = 0     # +% к шансу осечки взрывчатки
@export var heal_on_kill_percent: int = 0              # % HP, восстанавливаемый при убийстве врага

# =============================================================================
# === ОПИСАНИЯ РАНГОВ (ДЛЯ МНОГОРАНГОВЫХ ПЕРКОВ) ===
# =============================================================================
@export_multiline var rank_1_description: String = ""  # Описание эффектов 1-го ранга
@export_multiline var rank_2_description: String = ""  # Описание эффектов 2-го ранга
@export_multiline var rank_3_description: String = ""  # Описание эффектов 3-го ранга
@export_multiline var rank_4_description: String = ""  # Описание эффектов 4-го ранга
@export_multiline var rank_5_description: String = ""  # Описание эффектов 5-го ранга

# =============================================================================
# === НОВЫЕ ПОЛЯ (ПО ЗАМЕЧАНИЯМ) ===
# =============================================================================
@export var enemy_stumble_chance_first_turns: int = 0  # % шанс споткнуться врагам в первые 2 хода боя
@export var extra_ammo_in_trash: bool = false          # В мусорных контейнерах больше патронов
@export var fast_travel_ambush_chance_percent: int = 0 # % шанс попасть в засаду при быстром путешествии
@export var enemies_explode_on_kill_chance_percent: int = 0 # % шанс взрыва врага при смерти
@export var strange_meat_strength_bonus: int = 0       # Временный бонус к Силе от поедания "Странного мяса"
@export var plant_food_no_radiation: bool = false      # Растительная еда не увеличивает радиацию
@export var max_money_cap: int = 0                     # Максимальное количество крышек в инвентаре (0 = без лимита)
@export var damage_percent_with_nearby: int = 0        # +% урона при наличии рядом существ (врагов/союзников)
@export var nearby_threshold: int = 3                  # Сколько существ нужно для срабатывания бонуса выше
@export var accuracy_penalty_percent: int = 0          # Штраф к точности (%)
@export var stray_shot_chance_percent: int = 0         # Шанс, что пуля при промахе попадёт в случайную цель
@export var ricochet_chance_percent: int = 0           # Шанс рикошета в другую враждебную цель

# =============================================================================
# === ДОПОЛНИТЕЛЬНЫЕ ПОЛЯ ДЛЯ ПЕРКОВ ===
# =============================================================================
@export var ignore_armor_percent: int = 0              # % игнорирования брони цели (Точный удар)
@export var disarm_chance_percent: int = 0             # % шанс обезоружить противника в ближнем бою
@export var fire_damage_percent: int = 0               # +% к наносимому урону огнём (Пироман)
@export var bonus_skill_points_per_level: int = 0      # +N дополнительных очков навыков при получении уровня
@export var cannibal_npc_penalty: bool = false         # NPC чуют запах каннибала и хуже относятся
@export var no_meat_products: bool = false             # Запрещает употреблять любые мясные продукты
@export var no_critical_damage: bool = false           # Полностью отключает критический урон
@export var self_hit_chance_percent: int = 0           # % шанс попасть себе в руку при выстреле (Прямые ноги)
@export var self_hit_debuff_accuracy: int = 0          # Штраф к точности после попадания в свою руку
@export var self_hit_debuff_duration: int = 0          # Длительность штрафа после попадания в свою руку (ходов)
@export var self_hit_damage_percent: int = 0           # % от макс. HP, теряемый при попадании в свою руку
@export var buy_price_modifier_percent: int = 0        # % бонуса к цене покупки (отрицательный процент = меньше цена)
@export var sell_price_modifier_percent: int = 0       # % бонуса к цене продажи (больше процент больше цена при продаже)

# =============================================================================
# === ПОЛЯ, ДОБАВЛЕННЫЕ ДЛЯ КОНКРЕТНЫХ ПЕРКОВ ===
# =============================================================================
@export var trap_trigger_chance_percent: int = 0       # +% к шансу срабатывания ловушки (Крепкий)

# --- Живучий ---
@export var max_hp_bonus_flat: int = 0                 # +N к максимальному запасу здоровья

# --- Берсерк ---
@export var strength_bonus_conditional: int = 0        # +N Силы при выполнении условия (HP ниже порога)
@export var cannot_use_stimpaks: bool = false          # Запрещает использовать стимуляторы (Берсерк)
@export var hp_threshold_percent: int = 0              # Порог HP (%), при котором активируются эффекты
@export var heal_on_crit: int = 0                      # +N HP, восстанавливаемых при критическом ударе (Садист)

# --- Снайпер ---
@export var distance_threshold: int = 0                # Дистанция в клетках для срабатывания бонуса/штрафа

# --- Доктор / лечение ---
@export var stimpak_heal_percent: int = 0              # +% к эффективности стимуляторов

# --- Бегун ---
@export var action_points_bonus_light_armor: int = 0   # +N ОД за ход, если надет лёгкий доспех

# --- Энергетический вампир ---
@export var heal_on_sex_percent: int = 0               # % HP, восстанавливаемый после секса
@export var special_bonus_on_sex: int = 0              # +N ко всем SPECIAL после секса (временно)

# --- Псионник / Хаск-приятель и т.п. ---
@export var psychic_powers: bool = false               # Даёт доступ к псионическим способностям
@export var husks_non_hostile: bool = false           # хаски не агрессивны к персонажу
@export var can_tame_husks: bool = false               # Возможность приручать хасков и собак
@export var max_pets: int = 0                          # Максимальное количество питомцев
@export var immune_to_mutations: bool = false          # Иммунитет к мутациям

# =============================================================================
# === ФИНАЛЬНЫЕ ДОПОЛНЕНИЯ ДЛЯ ПАРНЫХ ТРЕЙТОВ ===
# =============================================================================
@export var world_map_speed_percent: int = 0           # +% к скорости передвижения по глобальной карте
@export var knows_secret_magazine_location: bool = false  # Отмечает на карте место с секретным коллекционным журналом
@export var knockback_on_high_damage: bool = false     # Отбрасывает при получении >20% HP урона (Пушинка)
@export var eye_shot_instakill_chance_percent: int = 0   # Шанс мгновенного убийства при ударе в глаза (Вонючий кулак)
@export var extra_target_chance_1_percent: int = 0       # Шанс поразить 1 дополнительную ближайшую цель (Мышиный выстрел)
@export var extra_target_chance_2_percent: int = 0       # Шанс поразить 2 дополнительные ближайшие цели (Мышиный выстрел)
@export var kill_all_enemies_chance_percent: int = 0     # Шанс убить всех врагов на поле боя (Мышиный выстрел)
@export var duo_attack_ignore_armor_chance_percent: int = 0  # Шанс игнорирования брони (Бессмертное дуо)
@export var duo_attack_crit_damage_percent: int = 0      # % критического урона (Бессмертное дуо)
@export var duo_attack_crit_chance_percent: int = 0      # Шанс мега-крита (Бессмертное дуо)
@export var requires_revolver: bool = false               # Требуется оружие с тегом "револьвер"
