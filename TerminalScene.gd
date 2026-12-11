extends Control

# =============================================================================
# ПЕРВЫЙ ЭТАП: ВВОДНАЯ КОНСОЛЬ (МАТРИЦА, ЗАГРУЗКА)
# =============================================================================

var lines: Array[String] = [
	"[>_] ROOT: /home | AES: AES-256 | UPTIME: xx:xx:xx",
	"$ █",

	"drwxr-xr-x  04 root  staff  128B  Jan 12 12:34 bin",
	"drwxr-xr-x  09 root  staff  1.2K  Jan 12 12:34 etc",
	"drwxr-xr-x  02 root  staff  256B  Jan 12 12:34 dev",
	"drwxr-xr-x  07 root  staff  896B  Jan 12 12:34 var",
	"-rw-r--r--  1 root  staff  2.4K  Jan 12 12:34 readme.md",
	"-rw-------  1 root  staff  512B  Jan 12 12:34 shadow.key",

	"# Панель: Центральный отдел",
	"[ TRAFICUM RETIALE ] : ░░░░░░░░░░░░░░ 0.00 MB/s",
	"[ NODI ACTIVI    ] : 0x7A3F ... 0x9E2B [OFFLINE]",
	"[ LATENTIA       ] : 0 ms",
	"[ PACKETA        ] : 0 / 0",
	"[ STATUS RETIS   ] : IDLE",

	"HEX-DUMP (HORIS)",
	"00 01 02 03 04 05 06 07 08 09 0A 0B 0C 0D 0E 0F | ASCII",
	"3A 2B 7F 88 4C 9A D1 00 F3 1E 22 5B 9C 71 4D 6E | :+.�L��.�.[�qMn",
	"AA FF 00 00 19 2B 4C 8D 7F 8A 22 11 00 00 5D 3A | .. ..L...\"...]:" ,
	"DE AD BE EF 00 11 22 33 FF FF FF 00 00 AA BB CC | ..............",

	"# Панель: Правый отдел",
	"< INDEX PROCESSUUM >",
	"MANDATUM MEMORIAE CPU USORIS PID",
	"1-----------------------root--------2%-----------0.8% init",
	"234------------------daemon----------0%-----------0.1% bash",
	"512----------------------user-------------1%-----------0.04% python",
	"777----------------------watcher----------0%-----------0.0% ???",
	"-------------------------------------------/______/-------------------------------------------",

	"# Мониторинг",
	"__MONITOR__",

	"# Буфер ввода",
	"> awaiting input...",
	"> _",
	"> access granted",

	"------------------------------------------>[ ДАЛЕЕ ]<-------------------------------------------",

	"█▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀█",
	"█ █ TITULUS ASCII █ █ █",
	"█ █ SYSTEM INTERFACE █ █",
	"█▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄▄█"
]

var stage: int = 0
# === СИСТЕМА АНОМАЛИЙ (ПРИОРИТЕТНАЯ) ===
var line_timer: Timer = null
var is_editor_mode := false
var start_pressed: bool = false
var current_block: VBoxContainer = null
# Глитч-строки (используются в среднем и жёстком уровнях)
var system_errors = [
	"[ ERROR ] DISK READ FAILURE @0x01A3",
	"[ ERROR ] WRITE DENIED: DEVICE BUSY",
	"[ FAIL ] SECTOR 3F2C UNREADABLE",
	"[ ERROR ] BAD BLOCK DETECTED",
	"[ FAIL ] IO TIMEOUT",
	"[ ERROR ] FILESYSTEM INCONSISTENT",
	"[ WARN ] JOURNAL RECOVERY STARTED",
	"[ FAIL ] RECOVERY PARTIAL",
	"[ ERROR ] DEVICE /dev/sda LOST",
	"[ ERROR ] BUFFER OVERFLOW (DISK)",
	"[ WARN ] DELAYED WRITE FAILED",
	"[ ERROR ] UNKNOWN FILE HANDLE",
	"[ FAIL ] DISK SYNC FAILED",
	"[ ERROR ] ACCESS OUT OF RANGE",
	"[ WARN ] FRAGMENTATION LEVEL: HIGH",
	"[ ERROR ] CACHE CORRUPTED",
	"[ FAIL ] PARTITION TABLE INVALID",

	"[ ERROR ] CONNECTION TIMEOUT",
	"[ FAIL ] HOST UNREACHABLE",
	"[ ERROR ] PACKET LOSS > 80%",
	"[ WARN ] UNSTABLE LATENCY",
	"[ FAIL ] DNS RESOLUTION FAILED",
	"[ ERROR ] PROTOCOL MISMATCH",
	"[ WARN ] CONNECTION RESET BY PEER",

	"[ ERROR ] NULL POINTER",
	"[ ERROR ] STACK TRACE LOST",
	"[ ERROR ] INVALID PACKET STRUCTURE",
	"[ FAIL ] SOURCE ADDRESS NULL",
	"[ ERROR ] RESPONSE RECEIVED BEFORE REQUEST",
	"[ ERROR ] UNKNOWN FLAG",
	"[ FAIL ] OPERATION ABORTED",
	"[ ERROR ] PERMISSION ERROR",
	"[ ERROR ] DISK READ FAILURE @0x01A3",
	"[ ERROR ] WRITE DENIED: DEVICE BUSY",
	"[ FAIL ] SECTOR 3F2C UNREADABLE",
	"[ ERROR ] BAD BLOCK DETECTED",
	"[ FAIL ] IO TIMEOUT",
	"[ ERROR ] FILESYSTEM INCONSISTENT",
	"[ WARN ] JOURNAL RECOVERY STARTED",
	"[ FAIL ] RECOVERY PARTIAL",
	"[ ERROR ] DEVICE /dev/sda LOST",
	"[ ERROR ] BUFFER OVERFLOW (DISK)",
	"[ ERROR ] CACHE CORRUPTED",
	"[ FAIL ] PARTITION TABLE INVALID",

	"[ ERROR ] CONNECTION TIMEOUT",
	"[ FAIL ] HOST UNREACHABLE",
	"[ ERROR ] PACKET LOSS > 80%",
	"[ WARN ] UNSTABLE LATENCY",
	"[ FAIL ] DNS RESOLUTION FAILED",
	"[ ERROR ] PROTOCOL MISMATCH",

	"[ ERROR ] NULL POINTER",
	"[ ERROR ] STACK TRACE LOST",
	"[ ERROR ] SEGMENTATION FAULT",
	"[ ERROR ] MEMORY LEAK DETECTED",
	"[ FAIL ] HEAP CORRUPTION",

	"[ ERROR ] PROCESS DEADLOCK",
	"[ WARN ] THREAD STARVATION",
	"[ ERROR ] INTERRUPT LOST",
	"[ FAIL ] SCHEDULER FAILURE",

	"[ ERROR ] CLOCK DESYNC",
	"[ WARN ] TIME DRIFT DETECTED",
	"[ ERROR ] INVALID TIMESTAMP"
]
var anomaly_errors = [
	"[ ??? ] NON EST SOLUS",
	"[ ??? ] NON POTEST DESINERE",
	"[ ??? ] QUIS ES TU",
	"[ ??? ] VIDET TE",
	"[ ??? ] AUDIT",
	"[ ??? ] ITERUM INCIPIT",

	"[ ALERT ] ALIQUID RESPONDET",
	"[ ALERT ] OCULI IN TENEBRIS",
	"[ ALERT ] PROCESSUS INCERTUS ACTIVUS",

	"[ WARN ] SYSTEMA OBSERVAT TE",
	"[ WARN ] VOX NON AUTORIZATA",
	"[ WARN ] SOMNIUM INFECTUM",

	"[ ERROR ] USER NON VALIDUS",
	"[ ERROR ] INPUT NON TUUS",
	"[ ERROR ] MEMORIA ALTERATA",
	"[ ERROR ] IDENTITAS DUPLICATA",

	"[ FAIL ] ANIMA NON INVENTA",
	"[ FAIL ] EXITUS NEGATUS",
	"[ ??? ] NON EST SOLUS",
	"[ ??? ] NON POTEST DESINERE",
	"[ ??? ] QUIS ES TU",
	"[ ??? ] VIDET TE",
	"[ ??? ] AUDIT",
	"[ ??? ] ITERUM INCIPIT",
	"[ ??? ] IAM INTRA EST",

	"[ ALERT ] ALIQUID RESPONDET",
	"[ ALERT ] OCULI IN TENEBRIS",
	"[ ALERT ] PROCESSUS INCERTUS ACTIVUS",
	"[ ALERT ] MUTATIO DETECTA",

	"[ WARN ] SYSTEMA OBSERVAT TE",
	"[ WARN ] VOX NON AUTORIZATA",
	"[ WARN ] SOMNIUM INFECTUM",
	"[ WARN ] ACCESSUS INTERNUS",

	"[ ERROR ] USER NON VALIDUS",
	"[ ERROR ] INPUT NON TUUS",
	"[ ERROR ] MEMORIA ALTERATA",
	"[ ERROR ] IDENTITAS DUPLICATA",
	"[ ERROR ] SESSION HIJACKED",

	"[ FAIL ] ANIMA NON INVENTA",
	"[ FAIL ] EXITUS NEGATUS",
	"[ FAIL ] CORPUS VACUUM",

	"[ ??? ] NOMEN TUUM SCIT",
	"[ ??? ] RESPONDET ANTE INPUT",
	"[ ??? ] EXPECTAT"
]
var glitch_lines: Array[String] = [
	"[ ERROR ] DATA ████ CORRUPTA",
	"[ WARN ] MEMORIA NON █████",
	"[ ??? ] IDENTITAS: NUL█ NUL█",
	"[ FAIL ] SECTOR ██A7F NON LEGIBILIS",
	"[ ERROR ] STACK OVERFLOW ████",
	"[ ??? ] ███████████████████",
	"[ WARN ] SIGNAL █ LOST",
	"[ ERROR ] CORE ███ PANIC",
	"[ ??? ] NON EST ████ NON EST",

	"[ WARN ] UNKNOWN NODE RESPONDED",
	"[ WARN ] SIGNAL PATTERN UNKNOWN",
	"[ ??? ] INCOMING SIGNAL: UNDEFINED",
	"[ WARN ] ECHO DETECTED (SELF?)",
	"[ ??? ] NODE 0x0000 ANSWERING",
	"[ ERROR ] PACKET CONTAINS NON-DATA",
	"[ WARN ] SIGNAL DOES NOT TERMINATE",

	"[ WARN ] RETRY...",
	"[ WARN ] DELAY...",
	"[ WARN ] LOW MEMORY",
	"[ WARN ] INVALID RESPONSE",
	"[ WARN ] FALLBACK USED",
	"[ ERROR ] DATA ████ CORRUPTA",
	"[ WARN ] MEMORIA NON █████",
	"[ ??? ] IDENTITAS: NUL█ NUL█",
	"[ FAIL ] SECTOR ██A7F NON LEGIBILIS",
	"[ ERROR ] STACK OVERFLOW ████",
	"[ ??? ] ███████████████████",
	"[ WARN ] SIGNAL █ LOST",
	"[ ERROR ] CORE ███ PANIC",

	"[ WARN ] UNKNOWN NODE RESPONDED",
	"[ ??? ] INCOMING SIGNAL: ███",
	"[ WARN ] ECHO DETECTED (SELF?)",
	"[ ??? ] NODE 0x0000 ███",
	"[ ERROR ] PACKET CONTAINS ███",

	"[ WARN ] RETRY...",
	"[ WARN ] DELAY...",
	"[ WARN ] LOW MEMORY",
	"[ WARN ] INVALID RESPONSE",
	"[ WARN ] FALLBACK USED",

	"█ █ █ █ █ █ █ █ █ █",
	"▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒▒",
	"▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓",
	"▀▄▀▄▀▄▀▄▀▄▀▄▀▄▀▄",

	"[ ERROR ] █ACCESS █DENIED█",
	"[ ??? ] ██████████ TE ███",
	"[ WARN ] █SIGNAL ██████",
	"[ ERROR ] █NULL█ ████ PTR"
]
enum MonitorState {
	NORMAL,
	GLITCH,
	CORRUPTED
}

var monitor_state: int = MonitorState.NORMAL
var monitor_time: float = 0.0
var monitor_timer: Timer = null

var cpu_label: Label = null
var ram_label: Label = null
var io_label: Label = null
var thread_label: Label = null

# Порча отдельных символов в строке (усиленная версия)
func corrupt_text(line: String) -> String:
	var chars = ["█", "#", "%", "@", "▒", "▓", "▌", "▀"]
	var result := ""
	for c in line:
		if randf() < 0.08:   # подняли шанс с 0.05 до 0.08
			result += chars[randi() % chars.size()]
		else:
			result += c
	# Иногда добавляем «битый» хвост
	if randf() < 0.12:
		result += " █ERR"
	return result

# Главная функция обработки строк с приоритетными уровнями хаоса
func apply_system_corruption(lines_pack: Array[String]) -> Array[String]:
	var result: Array[String] = []
	
	for line in lines_pack:
		# 🔒 Железная защита маркера
		if line == "__MONITOR__":
			result.append(line)
		continue
		var roll = randf()
		# 💀 ЖЁСТКИЙ ГЛИТЧ (блок)
		if roll < 0.01:
			result.append(glitch_lines.pick_random())
		
		# 👁 АНОМАЛИЯ (редко, но сильно)
		elif roll < 0.03:
			result.append(anomaly_errors.pick_random())
		
		# 💥 СИСТЕМНАЯ ОШИБКА
		elif roll < 0.08:
			result.append(system_errors.pick_random())
		
		# ⚠️ ВИЗУАЛЬНЫЙ ГЛИТЧ
		elif roll < 0.15:
			result.append(glitch_lines.pick_random())
		
		# 🧪 ПОРЧА СТРОКИ
		elif roll < 0.25:
			result.append(corrupt_text(line))
		
		# ✅ НОРМА
		else:
			result.append(line)

	return result
var current_idx: int = 0
var load_duration: float = 2.0

@onready var console_output: VBoxContainer = $ScreenMask/Screen/UILayer/ConsoleOutput
@onready var loading_bar_control: Control = $ScreenMask/Screen/UILayer/LoadingBar
@onready var loading_label: Label = $ScreenMask/Screen/UILayer/LoadingBar/LoadingLabel
@onready var loading_progress: ProgressBar = $ScreenMask/Screen/UILayer/LoadingBar/LoadingProgress
@onready var prompt_control: Control = $ScreenMask/Screen/UILayer/Prompt
@onready var prompt_label: Label = $ScreenMask/Screen/UILayer/Prompt/PromptLabel
@onready var connect_output = $ScreenMask/Screen/UILayer/ConnectScreen

# Данные персонажа (будут перенесены в PlayerData)
var character := {
	name = "UNKNOWN",
	age = 25,
	gender = "male",
	trans_op = false,
	trans_op_type = "",
	orientation = "hetero",
	race = null,
	attributes = {
		"strength": 8, "dexterity": 8, "endurance": 8, "perception": 8,
		"charisma": 8, "intelligence": 8, "wisdom": 8, "luck": 8
	},
	skills = {},
	remaining_attr_points = 80,
	remaining_skill_points = 20,
	traits = [],
	tag_skills = [],             # выбранные ключевые навыки (максимум 3)
	invested_skills = {}         # вложенные очки навыков
}

# Словари для UI-элементов
var attr_value_labels := {}
var skill_buttons := {}   # skill_id -> кнопка со значением (для обновления текста)
var resist_labels := {}
var trans_opt: OptionButton
var tag_label: Label      # для отображения "Выбрано: X/3"

# Загруженные данные
var race_list: Array[RaceData] = []
var trait_list: Array[PerkData] = []
var skill_data_cache: Dictionary = {}  # skill_id -> SkillData
var skill_warning_issued: Dictionary = {}  # для предотвращения спама предупреждений

# =============================================================================
# ГОТОВНОСТЬ
# =============================================================================

func _ready() -> void:
	console_output.size_flags_vertical = Control.SIZE_EXPAND_FILL
	console_output.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	$ScreenMask/Screen/UILayer/ConsoleScreen.visible = true
	$ScreenMask/Screen/UILayer/ConnectScreen.visible = false
	$ScreenMask/Screen/UILayer/EditorScreen.visible = false
	$ScreenMask.visible = false
	print("READY HIT")
	print("console_output =", console_output)
	print("loading_bar =", loading_bar_control)
	print("prompt =", prompt_control)
	loading_bar_control.visible = false
	prompt_control.visible = false
	console_output.visible = false
	
	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = Color(0.0, 0.9, 0.65)
	loading_progress.add_theme_stylebox_override("fill", fill_style)
	_start_loading_phase()

func _start_boot_phase() -> void:
	var boot_timer := Timer.new()
	boot_timer.wait_time = 12.0
	boot_timer.one_shot = true
	boot_timer.timeout.connect(_on_matrix_finished)
	add_child(boot_timer)
	boot_timer.start()

func _on_matrix_finished() -> void:
	loading_bar_control.visible = true
	_start_loading_phase()

func _start_loading_phase() -> void:
	print("LOADING START")

	loading_bar_control.visible = true
	loading_progress.value = 0

	var t := 0.0

	while t < load_duration:
		await get_tree().process_frame
		t += get_process_delta_time()

		var percent = (t / load_duration) * 100.0
		loading_progress.value = percent
		loading_label.text = "Загрузка системы... %d%%" % int(percent)

	print("LOADING FINISHED")

	_on_load_finished()

func _update_loading_progress(load_timer: Timer) -> void:
	if load_timer == null or load_timer.is_stopped():
		return
	var elapsed: float = load_duration - load_timer.time_left
	var percent: float = (elapsed / load_duration) * 100.0
	loading_progress.value = percent
	loading_label.text = "Загрузка системы... %d%%" % int(percent)

func _on_load_finished() -> void:
	loading_bar_control.visible = false
	prompt_control.visible = true
	_start_blinking_prompt()

func _start_blinking_prompt() -> void:
	console_output.visible = true
	$ScreenMask.visible = true
	$ScreenMask/Screen.visible = true
	$ScreenMask/Screen/UILayer.visible = true
	console_output.visible = true
	var blink_timer := Timer.new()
	blink_timer.wait_time = 0.5
	blink_timer.timeout.connect(_toggle_prompt)
	add_child(blink_timer)
	blink_timer.start()
	
	await get_tree().create_timer(2.0).timeout
	blink_timer.queue_free()
	prompt_control.visible = false
	console_output.visible = true
	
	stage = 0
	current_idx = 0
	
	_start_console_output()

func _toggle_prompt() -> void:
	prompt_label.visible = not prompt_label.visible

# =============================================================================
# ВВОДНАЯ КОНСОЛЬ (ВЫВОД СТРОК)
# =============================================================================

func _start_console_output() -> void:
	current_block = VBoxContainer.new()
	console_output.add_child(current_block)
	if line_timer:
		line_timer.stop()
		line_timer.queue_free()
	line_timer = Timer.new()
	line_timer.wait_time = 0.15
	line_timer.timeout.connect(_add_line)
	add_child(line_timer)
	line_timer.start()

func _add_line() -> void:
	print("IDX:", current_idx, " SIZE:", lines.size())
	if stage == 0:
		if current_idx >= lines.size():
			print("END OF LINES")
			line_timer.stop()
			return   # ✅ ТОЛЬКО ТУТ

		var line_text = lines[current_idx]

		if line_text == "__MONITOR__":
			print("MONITOR SPAWN (stage 0)")
			_create_monitor_block()
			current_idx += 1
			return   # ✅ ТОЛЬКО ТУТ

		if randf() < 0.15:
			line_text = corrupt_text(line_text)

		if line_text.contains("[ ДАЛЕЕ ]"):
			_add_clickable_line()
		else:
			var label := Label.new()
			label.text = line_text
			label.add_theme_font_size_override("font_size", 14)
			label.add_theme_color_override("font_color", Color(0.0, 0.9, 0.65))
			current_block.add_child(label)

		current_idx += 1


	elif stage == 2:
		if current_idx >= lines.size():
			line_timer.stop()
			return

		var line_text = lines[current_idx]

		if line_text == "__MONITOR__":
			print("MONITOR SPAWN (stage 2)")
			_create_monitor_block()
			current_idx += 1
			return

		var label := Label.new()
		label.text = line_text
		label.add_theme_font_size_override("font_size", 14)
		label.add_theme_color_override("font_color", Color(0.0, 0.9, 0.65))
		current_block.add_child(label)

		current_idx += 1

func _add_clickable_line() -> void:
	var hbox := HBoxContainer.new()
	
	var left_label := Label.new()
	left_label.text = "------------------------------------------>"
	left_label.add_theme_font_size_override("font_size", 14)
	left_label.add_theme_color_override("font_color", Color(0.0, 0.9, 0.65))
	hbox.add_child(left_label)
	
	var button := Button.new()
	button.text = "[ ДАЛЕЕ ]"
	button.flat = true
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color(0.0, 0.9, 0.65))
	button.add_theme_color_override("font_hover_color", Color.YELLOW)
	button.pressed.connect(_on_start_editor)
	hbox.add_child(button)
	
	var right_label := Label.new()
	right_label.text = "<-------------------------------------------"
	right_label.add_theme_font_size_override("font_size", 14)
	right_label.add_theme_color_override("font_color", Color(0.0, 0.9, 0.65))
	hbox.add_child(right_label)
	
	console_output.add_child(hbox)

	is_editor_mode = true
func _on_start_editor() -> void:
	start_pressed = true

	# стопим всё старое
	if monitor_timer:
		monitor_timer.stop()

	if line_timer:
		line_timer.stop()

	# чистим экран
	for c in console_output.get_children():
		c.queue_free()

	# запускаем НОВЫЙ коннект и ЖДЁМ ЕГО
	await _run_connection_sequence()

	# 💀 ВЫРУБАЕМ СТАРЫЙ ЭКРАН
	$ScreenMask/Screen/UILayer/ConsoleScreen.visible = false

	# 💀 ОСТАНАВЛИВАЕМ ВСЕ ТАЙМЕРЫ КОНСОЛИ
	if line_timer:
		line_timer.stop()
	if monitor_timer:
		monitor_timer.stop()

	# ✅ ВКЛЮЧАЕМ КОННЕКТ
	$ScreenMask/Screen/UILayer/ConnectScreen.visible = true

	current_idx = 0

	await _run_connection_sequence()
	
	# Задаём псевдологи (загрузочные строки)
	lines = [
	"[ BOOT ] >> INIT SYSTEMA",
	"[ OK ] MEMORIA PRIMARIA DETECTA",
	"[ OK ] PROCESSUS KERNELIS LOADED",
	"[ OK ] BUS DATA STABILIS",

	"[ INIT ] SUBSYSTEMA: VISORIUM",
	"[ OK ] MODULUS GRAPHICUS ACTIVUS",
	"[ OK ] CANALES OUTPUT SYNCHRONI",

	"[ INIT ] RETIA INTERNA",
	"[ OK ] NODI PRIMARII ONLINE",
	"[ OK ] TRAFICUM: STABILIS",

	"[ INIT ] MODULUS SECURITATIS",
	"[ OK ] AES-256 ENCRYPTIO ACTIVA",
	"[ OK ] FIREWALL: ACTIVUS",

	"[ LOAD ] INTERFICIES TERMINALIS",
	"[ OK ] FONTES MONOSPACE LOADED",
	"[ OK ] BUFFER TEXTUS INITIALISATUS",

	"[ CHECK ] INTEGRITAS SYSTEMATIS",
	"[ OK ] FILESYSTEMA: PURUM",
	"[ OK ] PERMISSIO: VALIDAE",

	"[ OK ] CONFIG LOADED",
	"[ OK ] MEMORY CHECK PASSED",
	"[ OK ] DEVICE /dev/input0 READY",
	"[ OK ] DEVICE /dev/display0 READY",
	"[ OK ] LOOPBACK ONLINE",
	"[ OK ] DNS RESOLVER READY",

	"[ OK ] /root MOUNTED",
	"[ OK ] /home MOUNTED",
	"[ OK ] /tmp MOUNTED",

	"[ OK ] SSH DAEMON STARTED",
	"[ OK ] LOGGER SERVICE ACTIVE",
	"[ OK ] CRON INITIALIZED",

	"[ OK ] MODULE net.core",
	"[ OK ] MODULE fs.driver",
	"[ OK ] MODULE io.buffer",

	"[ OK ] CLOCK SYNCHRONIZED",
		"[ BOOT ] >> INIT SYSTEMA",
	"[ OK ] MEMORIA PRIMARIA DETECTA",
	"[ OK ] PROCESSUS KERNELIS LOADED",
	"[ OK ] BUS DATA STABILIS",
	"[ INFO ] CPU MICROCODE VERIFIED",
	"[ INFO ] CACHE L1/L2/L3 INITIALIZED",

	"[ INIT ] SUBSYSTEMA: VISORIUM",
	"[ OK ] MODULUS GRAPHICUS ACTIVUS",
	"[ OK ] CANALES OUTPUT SYNCHRONI",
	"[ INFO ] FRAMEBUFFER READY",

	"[ INIT ] RETIA INTERNA",
	"[ OK ] NODI PRIMARII ONLINE",
	"[ OK ] TRAFICUM: STABILIS",
	"[ INFO ] ROUTING TABLE LOADED",
	"[ INFO ] INTERFACE eth0 ACTIVE",

	"[ INIT ] MODULUS SECURITATIS",
	"[ OK ] AES-256 ENCRYPTIO ACTIVA",
	"[ OK ] FIREWALL: ACTIVUS",
	"[ INFO ] KEYSTORE VERIFIED",

	"[ LOAD ] INTERFICIES TERMINALIS",
	"[ OK ] FONTES MONOSPACE LOADED",
	"[ OK ] BUFFER TEXTUS INITIALISATUS",
	"[ INFO ] INPUT HANDLER READY",

	"[ CHECK ] INTEGRITAS SYSTEMATIS",
	"[ OK ] FILESYSTEMA: PURUM",
	"[ OK ] PERMISSIO: VALIDAE",
	"[ INFO ] CHECKSUM TABLE LOADED",

	"[ INFO ] DEVICE /dev/audio0 READY",
	"[ INFO ] DEVICE /dev/tty0 READY",
	"[ INFO ] DEVICE /dev/null ACTIVE",

	"[ OK ] CLOCK SYNCHRONIZED",
	"[ INFO ] TIMEZONE: UTC+0",
	"[ INFO ] NTP SYNC COMPLETE",
	
		"__MONITOR__"   # <-- вместо статических строк мониторинга
	
	]
	current_idx = 0
	stage = 2   # новый stage, чтобы отличать от первого ввода
	
	# Запускаем вывод строк
	_start_console_output()
	#_build_character_sheet()
	#_update_trans_options(character.gender)

# =============================================================================
# ПОСТРОЕНИЕ РЕДАКТОРА ПЕРСОНАЖА (АДАПТИРОВАНО ПОД RUSTBOUND)
# =============================================================================

func _build_character_sheet() -> void:
	_load_races()
	_load_traits()
	_load_skills()
	
	console_output.add_theme_font_size_override("font_size", 14)
	console_output.add_theme_color_override("font_color", Color(0.0, 0.9, 0.65))
	
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	console_output.add_child(scroll)
	
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	
	# ----- PERSONALIA -----
	var top_panel := _create_bordered_box("PERSONALIA")
	content.add_child(top_panel)
	
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 10)
	top_panel.add_child(grid)
	
	# Имя
	grid.add_child(_create_label("NAME:"))
	var name_edit := LineEdit.new()
	name_edit.text = character.name
	name_edit.add_theme_font_size_override("font_size", 14)
	name_edit.add_theme_color_override("font_color", Color(0.0, 0.9, 0.65))
	name_edit.add_theme_stylebox_override("normal", _create_line_edit_style())
	name_edit.text_changed.connect(_on_name_changed)
	grid.add_child(name_edit)
	
	# Возраст
	grid.add_child(_create_label("AGE:"))
	var age_spin := _create_spin_box(character.age, 16, 65)
	age_spin.value_changed.connect(_on_age_changed)
	grid.add_child(age_spin)
	
	# Пол
	grid.add_child(_create_label("GENDER:"))
	var gender_opt := OptionButton.new()
	gender_opt.add_item("MALE")
	gender_opt.add_item("FEMALE")
	gender_opt.select(0 if character.gender == "male" else 1)
	gender_opt.item_selected.connect(_on_gender_selected.bind(gender_opt))
	grid.add_child(gender_opt)
	
	var trans_check := CheckBox.new()
	trans_check.text = "TRANS-OP"
	trans_check.button_pressed = character.trans_op
	grid.add_child(trans_check)
	
	trans_opt = OptionButton.new()
	trans_opt.add_item("Trans Masc (Partial)")
	trans_opt.add_item("Trans Fem (Partial)")
	trans_opt.add_item("Trans Masc (Full)")
	trans_opt.add_item("Trans Fem (Full)")
	trans_opt.visible = character.trans_op
	trans_opt.item_selected.connect(_on_trans_type_selected.bind(trans_opt))
	grid.add_child(trans_opt)
	
	trans_check.toggled.connect(_on_trans_toggled.bind(trans_opt))
	
	# Ориентация
	grid.add_child(_create_label("ORIENTATION:"))
	var orient_opt := OptionButton.new()
	orient_opt.add_item("Hetero")
	orient_opt.add_item("Homo")
	orient_opt.add_item("Asexual")
	orient_opt.select(["hetero", "homo", "asexual"].find(character.orientation))
	orient_opt.item_selected.connect(_on_orientation_selected.bind(orient_opt))
	grid.add_child(orient_opt)
	
	# Раса
	grid.add_child(_create_label("RACE:"))
	var race_opt := OptionButton.new()
	for race in race_list:
		race_opt.add_item(race.race_name)
	race_opt.item_selected.connect(_on_race_selected.bind(race_opt))
	grid.add_child(race_opt)
	
	# ----- SPECIAL -----
	var attr_panel := _create_bordered_box("SPECIAL (REMAINING: %d)" % character.remaining_attr_points)
	attr_panel.name = "AttrPanel"
	content.add_child(attr_panel)
	
	var attr_grid := GridContainer.new()
	attr_grid.columns = 2
	attr_grid.add_theme_constant_override("h_separation", 20)
	attr_panel.add_child(attr_grid)
	
	var attr_keys = ["strength", "dexterity", "endurance", "perception", "charisma", "intelligence", "wisdom", "luck"]
	var attr_full = ["Strength", "Dexterity", "Endurance", "Perception", "Charisma", "Intelligence", "Wisdom", "Luck"]
	
	for i in attr_keys.size():
		var attr = attr_keys[i]
		var full = attr_full[i]
		var val = character.attributes[attr]
		
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		
		var btn_minus := Button.new()
		btn_minus.text = "<"
		btn_minus.flat = true
		btn_minus.custom_minimum_size = Vector2(30, 0)
		btn_minus.pressed.connect(_on_attr_change.bind(attr, -1))
		row.add_child(btn_minus)
		
		var name_label := _create_label("%d) %s" % [i+1, full])
		row.add_child(name_label)
		
		var val_label := _create_label(str(val))
		val_label.name = "ValLabel" + attr
		attr_value_labels[attr] = val_label
		row.add_child(val_label)
		
		var btn_plus := Button.new()
		btn_plus.text = ">"
		btn_plus.flat = true
		btn_plus.custom_minimum_size = Vector2(30, 0)
		btn_plus.pressed.connect(_on_attr_change.bind(attr, 1))
		row.add_child(btn_plus)
		
		attr_grid.add_child(row)
	
	_update_attr_points_display()
	
	# ----- TRAITS -----
	var traits_panel := _create_bordered_box("TRAITS (SELECT 2)")
	content.add_child(traits_panel)
	
	var traits_hbox := HBoxContainer.new()
	traits_panel.add_child(traits_hbox)
	
	var traits_label := Label.new()
	traits_label.text = "Выбрано: 0/2"
	traits_hbox.add_child(traits_label)
	
	var traits_button := Button.new()
	traits_button.text = "[ВЫБРАТЬ]"
	traits_button.flat = true
	traits_button.pressed.connect(_on_select_traits.bind(traits_label))
	traits_hbox.add_child(traits_button)
	
	# ----- TAG SKILLS (выбор 3 ключевых навыков) -----
	var tag_panel := _create_bordered_box("TAG SKILLS (SELECT 3)")
	content.add_child(tag_panel)
	
	var tag_hbox := HBoxContainer.new()
	tag_panel.add_child(tag_hbox)
	
	tag_label = Label.new()
	tag_label.text = "Выбрано: 0/3"
	tag_hbox.add_child(tag_label)
	
	var tag_button := Button.new()
	tag_button.text = "[ВЫБРАТЬ]"
	tag_button.flat = true
	tag_button.pressed.connect(_on_select_tag_skills)
	tag_hbox.add_child(tag_button)
	
	# ----- SKILLS -----
	var skill_panel := _create_bordered_box("SKILLS (AVAILABLE: %d)" % character.remaining_skill_points)
	skill_panel.name = "SkillPanel"
	content.add_child(skill_panel)
	
	var skill_grid := GridContainer.new()
	skill_grid.columns = 4
	skill_grid.add_theme_constant_override("h_separation", 10)
	skill_grid.add_theme_constant_override("v_separation", 4)
	skill_panel.add_child(skill_grid)
	
	var skill_list = skill_data_cache.keys()
	skill_list.sort()
	
	for skill_id in skill_list:
		if not character.invested_skills.has(skill_id):
			character.invested_skills[skill_id] = 0
		
		var skill_res = skill_data_cache.get(skill_id)
		if not skill_res is SkillData:
			printerr("Пропуск навыка ", skill_id, " – неверный тип в кэше: ", typeof(skill_res))
			continue
		
		var base = _calc_skill_base(skill_id)
		var display_val = base + character.invested_skills[skill_id]
		if skill_id in character.tag_skills:
			display_val = int(base * 1.2) + character.invested_skills[skill_id] * 2
		character.skills[skill_id] = display_val
		
		var skill_name_label = _create_label(skill_res.display_name)
		skill_grid.add_child(skill_name_label)
		
		var hbox := HBoxContainer.new()
		
		var btn_minus := Button.new()
		btn_minus.text = "–"
		btn_minus.flat = true
		btn_minus.pressed.connect(_on_skill_decrease.bind(skill_id))
		hbox.add_child(btn_minus)
		
		var btn_value := Button.new()
		btn_value.text = str(display_val)
		btn_value.flat = true
		btn_value.tooltip_text = skill_res.description   # оставляем как fallback
		btn_value.pressed.connect(_on_skill_increase.bind(skill_id))
		skill_buttons[skill_id] = btn_value
		hbox.add_child(btn_value)
		
		var btn_plus := Button.new()
		btn_plus.text = "+"
		btn_plus.flat = true
		btn_plus.pressed.connect(_on_skill_increase.bind(skill_id))
		hbox.add_child(btn_plus)
		
		skill_grid.add_child(hbox)
	
	# ----- RESISTANCES -----
	var res_panel := _create_bordered_box("RESISTANCES")
	res_panel.name = "ResistPanel"
	content.add_child(res_panel)
	var res_hbox := HBoxContainer.new()
	res_hbox.add_theme_constant_override("separation", 10)
	res_panel.add_child(res_hbox)
	
	_update_resists()
	var resist_names = ["HP", "AP", "Radiation", "Toxin", "Heat", "Cold", "ArmorClass", "Reaction", "LightStep", "CritChance", "TurnOrder"]
	for i in resist_names.size():
		var res = resist_names[i]
		var lbl := _create_label("%s: %d" % [res, character.resists[res]])
		resist_labels[res] = lbl
		res_hbox.add_child(lbl)
		if i < resist_names.size() - 1:
			var sep := _create_label("|")
			sep.modulate = Color.GREEN.darkened(0.5)
			res_hbox.add_child(sep)
	
	# ----- CONFIRM BUTTON -----
	var confirm_btn := Button.new()
	confirm_btn.text = "[ CONFIRM & CONTINUE ]"
	confirm_btn.flat = true
	confirm_btn.add_theme_font_size_override("font_size", 16)
	confirm_btn.pressed.connect(_on_confirm_character)
	content.add_child(confirm_btn)

# =============================================================================
# CALLBACKS ДЛЯ ЭЛЕМЕНТОВ PERSONALIA
# =============================================================================

func _on_name_changed(new_text: String) -> void:
	character.name = new_text

func _on_age_changed(value: float) -> void:
	character.age = int(value)

func _on_gender_selected(idx: int, _opt: OptionButton) -> void:
	character.gender = "male" if idx == 0 else "female"
	_update_trans_options(character.gender)

func _on_trans_type_selected(idx: int, opt: OptionButton) -> void:
	character.trans_op_type = opt.get_item_text(idx)

func _on_trans_toggled(checked: bool, trans_opt: OptionButton) -> void:
	character.trans_op = checked
	trans_opt.visible = checked

func _on_orientation_selected(idx: int, _opt: OptionButton) -> void:
	var vals = ["hetero", "homo", "asexual"]
	character.orientation = vals[idx]

func _on_race_selected(idx: int, _opt: OptionButton) -> void:
	character.race = race_list[idx]
	_update_resists()
	_recalculate_skill_bases()

# =============================================================================
# ЛОГИКА АТРИБУТОВ, НАВЫКОВ, РЕЗИСТОВ
# =============================================================================

func _on_attr_change(attr: String, delta: int) -> void:
	var new_val = character.attributes[attr] + delta
	if new_val < 8 or new_val > 50:
		return
	if delta > 0 and character.remaining_attr_points <= 0:
		return
	if delta > 0:
		character.remaining_attr_points -= 1
	elif delta < 0:
		character.remaining_attr_points += 1
	
	character.attributes[attr] = new_val
	attr_value_labels[attr].text = str(new_val)
	_update_attr_points_display()
	_update_resists()
	_recalculate_skill_bases()

func _update_attr_points_display() -> void:
	var panel = find_child("AttrPanel", true, false)
	if panel:
		var label = panel.get_child(0)
		label.text = "┌─ SPECIAL (REMAINING: %d) " % character.remaining_attr_points + "─".repeat(30) + "┐"

func _update_skill_points_display() -> void:
	var panel = find_child("SkillPanel", true, false)
	if panel:
		var label = panel.get_child(0)
		label.text = "┌─ SKILLS (AVAILABLE: %d) " % character.remaining_skill_points + "─".repeat(30) + "┐"

func _on_skill_increase(skill_id: String) -> void:
	if character.remaining_skill_points <= 0:
		return
	
	var gain: int = 2 if skill_id in character.tag_skills else 1
	character.invested_skills[skill_id] = character.invested_skills.get(skill_id, 0) + gain
	character.remaining_skill_points -= 1
	
	_update_skill_display(skill_id)
	_update_skill_points_display()

func _on_skill_decrease(skill_id: String) -> void:
	var current_invested: int = character.invested_skills.get(skill_id, 0)
	if current_invested <= 0:
		return
	
	var loss: int = 2 if skill_id in character.tag_skills else 1
	loss = min(loss, current_invested)
	character.invested_skills[skill_id] = current_invested - loss
	character.remaining_skill_points += 1
	
	_update_skill_display(skill_id)
	_update_skill_points_display()

func _update_skill_display(skill_id: String) -> void:
	var base = _calc_skill_base(skill_id)
	var spent = character.invested_skills.get(skill_id, 0)
	var total = base + spent
	if skill_id in character.tag_skills:
		total = int(base * 1.2) + spent * 2
	character.skills[skill_id] = total
	if skill_buttons.has(skill_id):
		skill_buttons[skill_id].text = str(total)

func _update_resists() -> void:
	var s = character.attributes["strength"]
	var d = character.attributes["dexterity"]
	var e = character.attributes["endurance"]
	var p = character.attributes["perception"]
	var c = character.attributes["charisma"]
	var i = character.attributes["intelligence"]
	var w = character.attributes["wisdom"]
	var l = character.attributes["luck"]
	
	var race: RaceData = character.race
	
	var hp = Formulas.max_hp(s, e, 1)
	var ap = Formulas.action_points(d)
	
	var rad_res = Formulas.radiation_resistance(e)
	var tox_res = Formulas.toxin_resistance(e)
	var heat_res = Formulas.heat_resistance_base(e)
	var cold_res = Formulas.cold_resistance_base(e)
	var ac = int(Formulas.armor_class(s, e))
	var reaction = Formulas.reaction(p)
	var light_step = Formulas.light_step(d, 0.0)
	var crit = int(Formulas.crit_chance(l))
	var turn = Formulas.turn_order(p)
	
	if race:
		rad_res += race.radiation_resistance
		tox_res += race.toxin_resistance
		heat_res += race.heat_resistance
		cold_res += race.cold_resistance
		reaction += race.reaction_bonus
		light_step += race.light_step_bonus
	
	rad_res = min(95, rad_res)
	tox_res = min(95, tox_res)
	heat_res = min(95, heat_res)
	cold_res = min(95, cold_res)
	
	character.resists = {
		"HP": hp,
		"AP": ap,
		"Radiation": rad_res,
		"Toxin": tox_res,
		"Heat": heat_res,
		"Cold": cold_res,
		"ArmorClass": ac,
		"Reaction": reaction,
		"LightStep": light_step,
		"CritChance": crit,
		"TurnOrder": turn
	}
	
	for res in character.resists:
		if resist_labels.has(res):
			resist_labels[res].text = "%s: %d" % [res, character.resists[res]]

# =============================================================================
# ВЫБОР ЧЕРТ И TAG SKILLS
# =============================================================================

func _on_select_traits(label: Label) -> void:
	var popup := PopupPanel.new()
	popup.transparent = false
	popup.exclusive = true
	popup.size = Vector2(400, 500)
	add_child(popup)
	
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	popup.add_child(scroll)
	
	var vbox := VBoxContainer.new()
	scroll.add_child(vbox)
	
	var checkboxes: Array[CheckBox] = []
	for t in trait_list:
		var cb := CheckBox.new()
		cb.text = t.display_name
		cb.button_pressed = (t.perk_id in character.traits)
		vbox.add_child(cb)
		checkboxes.append(cb)
	
	var ok_btn := Button.new()
	ok_btn.text = "OK"
	ok_btn.pressed.connect(_on_traits_ok.bind(popup, checkboxes, label))
	vbox.add_child(ok_btn)
	
	popup.popup_centered()

func _on_traits_ok(popup: PopupPanel, checkboxes: Array, label: Label) -> void:
	var selected = []
	for i in checkboxes.size():
		if checkboxes[i].button_pressed:
			selected.append(trait_list[i].perk_id)
	if selected.size() <= 2:
		character.traits = selected
		label.text = "Выбрано: %d/2" % selected.size()
	popup.queue_free()

func _on_select_tag_skills() -> void:
	var popup := PopupPanel.new()
	popup.transparent = false
	popup.exclusive = true
	popup.size = Vector2(400, 500)
	add_child(popup)
	
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	popup.add_child(scroll)
	
	var vbox := VBoxContainer.new()
	scroll.add_child(vbox)
	
	var checkboxes: Array[CheckBox] = []
	var skill_ids := skill_data_cache.keys()
	skill_ids.sort()
	
	for skill_id in skill_ids:
		var cb := CheckBox.new()
		cb.text = skill_data_cache[skill_id].display_name
		cb.button_pressed = (skill_id in character.tag_skills)
		cb.set_meta("skill_id", skill_id)
		vbox.add_child(cb)
		checkboxes.append(cb)
	
	var ok_btn := Button.new()
	ok_btn.text = "OK"
	ok_btn.pressed.connect(_on_tag_skills_ok.bind(popup, checkboxes))
	vbox.add_child(ok_btn)
	
	popup.popup_centered()

func _on_tag_skills_ok(popup: PopupPanel, checkboxes: Array) -> void:
	var selected := []
	for cb in checkboxes:
		if cb.button_pressed:
			selected.append(cb.get_meta("skill_id"))
	
	if selected.size() <= 3:
		character.tag_skills = selected
		tag_label.text = "Выбрано: %d/3" % selected.size()
		_recalculate_skill_bases()
	popup.queue_free()

# =============================================================================
# ЗАГРУЗКА ДАННЫХ
# =============================================================================

func _load_races() -> void:
	var dir = DirAccess.open("res://resources/races/")
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		while file_name != "":
			if not dir.current_is_dir() and file_name.ends_with(".tres"):
				var race = load("res://resources/races/" + file_name)
				if race is RaceData:
					race_list.append(race)
			file_name = dir.get_next()
		dir.list_dir_end()

func _load_traits() -> void:
	var dir = DirAccess.open("res://resources/traits/")
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		while file_name != "":
			if not dir.current_is_dir() and file_name.ends_with(".tres"):
				var t = load("res://resources/traits/" + file_name)
				if t is PerkData and t.is_trait:
					trait_list.append(t)
			file_name = dir.get_next()
		dir.list_dir_end()

func _load_skills() -> void:
	var exclude_ids = ["sexuality", "barter", "persuasion"]  # можно менять
	var dir = DirAccess.open("res://resources/skills/")
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		while file_name != "":
			if not dir.current_is_dir() and file_name.ends_with(".tres"):
				var skill_res = load("res://resources/skills/" + file_name)
				if skill_res is SkillData:
					if not skill_res.skill_id in exclude_ids:
						skill_data_cache[skill_res.skill_id] = skill_res
				else:
					printerr("Файл ", file_name, " не является SkillData! Тип: ", typeof(skill_res), ", значение: ", skill_res)
			file_name = dir.get_next()
		dir.list_dir_end()

# =============================================================================
# СОХРАНЕНИЕ
# =============================================================================

func _on_confirm_character() -> void:
	var state = PlayerManager.get_my_state()
	if not state:
		printerr("PlayerState not found!")
		return
	
	state.base_strength = character.attributes["strength"]
	state.base_dexterity = character.attributes["dexterity"]
	state.base_endurance = character.attributes["endurance"]
	state.base_perception = character.attributes["perception"]
	state.base_charisma = character.attributes["charisma"]
	state.base_intelligence = character.attributes["intelligence"]
	state.base_wisdom = character.attributes["wisdom"]
	state.base_luck = character.attributes["luck"]
	
	state.age = character.age
	state.gender = character.gender
	state.trans_status = character.trans_op_type
	state.orientation = character.orientation
	state.current_race = character.race
	
	state.traits.clear()
	for tid in character.traits:
		for tr in trait_list:
			if tr.perk_id == tid:
				state.traits.append(tr)
				break
	
	state.tag_skills = character.tag_skills.duplicate()
	
	for skill_id in character.invested_skills:
		state.skill_points_spent[skill_id] = character.invested_skills[skill_id]
	
	state.recalculate_all_stats()
	state.update_tags()  # <-- ТЕПЕРЬ ТОЧНО ВЫЗЫВАЕТСЯ
	
	if monitor_timer:
		monitor_timer.stop()
	if line_timer:
		line_timer.stop()
	
	get_tree().change_scene_to_file("res://scenes/MainGame.tscn")

# =============================================================================
# ВСПОМОГАТЕЛЬНЫЕ UI-ФУНКЦИИ
# =============================================================================

func _create_label(text: String) -> Label:
	var lbl := Label.new()
	lbl.text = text

	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(0.0, 0.9, 0.65))

	# 🔥 ВАЖНО
	lbl.modulate = Color(0.0, 0.9, 0.65) # зелёный
	lbl.self_modulate = Color(1, 1, 1, 1)

	return lbl

func _create_bordered_box(title: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var top_line := Label.new()
	top_line.text = "┌─ " + title + " " + "─".repeat(40) + "┐"
	top_line.add_theme_font_size_override("font_size", 14)
	top_line.add_theme_color_override("font_color", Color(0.0, 0.9, 0.65))
	box.add_child(top_line)
	return box

func _create_line_edit_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.8)
	style.border_width_left = 1
	style.border_width_right = 1
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.border_color = Color.GREEN
	return style

func _create_spin_box(init_val: int, min_val: int, max_val: int) -> SpinBox:
	var sb := SpinBox.new()
	sb.min_value = min_val
	sb.max_value = max_val
	sb.value = init_val
	sb.add_theme_font_size_override("font_size", 14)
	sb.add_theme_color_override("font_color", Color(0.0, 0.9, 0.65))
	return sb

func _recalculate_skill_bases() -> void:
	for skill_id in skill_data_cache.keys():
		_update_skill_display(skill_id)
	_update_skill_points_display()

func _update_trans_options(gender: String) -> void:
	trans_opt.clear()
	if gender == "male":
		trans_opt.add_item("Trans Fem (Partial)")
		trans_opt.add_item("Trans Fem (Full)")
	else:
		trans_opt.add_item("Trans Masc (Partial)")
		trans_opt.add_item("Trans Masc (Full)")

func _calc_skill_base(skill_id: String) -> int:
	var skill_data = skill_data_cache.get(skill_id)
	
	if typeof(skill_data) != TYPE_OBJECT or not (skill_data is SkillData):
		printerr("Invalid skill data for id: ", skill_id, " (type: ", typeof(skill_data), ")")
		return 0
	
	var primary_attr: String = skill_data.primary_attribute
	var secondary_attr: String = skill_data.secondary_attribute
	var attr_corrections = {
		"endurance": "endurance",
		"agility": "dexterity",
		"strenght": "strength",
		"charism": "charisma"
	}
	if primary_attr in attr_corrections:
		var warn_key = skill_id + "_primary_" + primary_attr
		if not skill_warning_issued.has(warn_key):
			printerr("⚠️ Исправлена опечатка в primary_attribute навыка ", skill_id, ": ", primary_attr, " → ", attr_corrections[primary_attr])
			skill_warning_issued[warn_key] = true
		primary_attr = attr_corrections[primary_attr]
	if secondary_attr in attr_corrections:
		var warn_key = skill_id + "_secondary_" + secondary_attr
		if not skill_warning_issued.has(warn_key):
			printerr("⚠️ Исправлена опечатка в secondary_attribute навыка ", skill_id, ": ", secondary_attr, " → ", attr_corrections[secondary_attr])
			skill_warning_issued[warn_key] = true
		secondary_attr = attr_corrections[secondary_attr]
	if not character.attributes.has(primary_attr):
		printerr("❌ Неизвестный primary_attribute '", primary_attr, "' в навыке ", skill_id)
		return 0
	if not character.attributes.has(secondary_attr):
		printerr("❌ Неизвестный secondary_attribute '", secondary_attr, "' в навыке ", skill_id)
		return 0
	var primary = character.attributes[primary_attr]
	var secondary = character.attributes[secondary_attr]
	return int((primary + secondary) * skill_data.multiplier)

func _apply_race_bonuses() -> Dictionary:
	var bonuses := {
		"Radiation": 0,
		"Toxin": 0,
		"Heat": 0,
		"Cold": 0,
		"Reaction": 0,
		"CritChance": 0,
		"LightStep": 0,
		"ArmorClass": 0,
		"TurnOrder": 0
	}
	if character.race == null:
		return bonuses
	
	var r: RaceData = character.race
	bonuses["Radiation"] = r.radiation_resistance
	bonuses["Toxin"] = r.toxin_resistance
	bonuses["Heat"] = r.heat_resistance
	bonuses["Cold"] = r.cold_resistance
	bonuses["Reaction"] = r.reaction_bonus
	bonuses["LightStep"] = r.light_step_bonus
	bonuses["ArmorClass"] = 0
	bonuses["TurnOrder"] = 0
	return bonuses

func _get_attribute_description(attr: String) -> String:
	match attr:
		"strength":
			return "Сила (ST): увеличивает переносимый вес, урон в ближнем бою и класс брони."
		"dexterity":
			return "Ловкость (DE): даёт очки действия (AP), улучшает скрытность и лёгкий шаг."
		"endurance":
			return "Выносливость (EN): повышает здоровье, сопротивления ядам и радиации, регенерацию."
		"perception":
			return "Восприятие (PE): влияет на точность, инициативу и шанс уклонения."
		"charisma":
			return "Харизма (CH): определяет лимит компаньонов и успех в убеждении."
		"intelligence":
			return "Интеллект (IN): даёт больше очков навыков при повышении уровня."
		"wisdom":
			return "Мудрость (WO): увеличивает множитель получаемого опыта."
		"luck":
			return "Удача (LK): повышает шанс критического удара и влияет на случайные события."
		_:
			return ""

func _get_resist_description(res: String) -> String:
	match res:
		"Radiation": return "Сопротивление радиации. Уменьшает получаемую дозу облучения (мкЗв)."
		"Toxin": return "Сопротивление ядам и токсинам. Снижает урон и длительность отравлений."
		"Heat": return "Устойчивость к жаре. Защищает от теплового удара и снижает расход воды."
		"Cold": return "Устойчивость к холоду. Защищает от обморожения и снижает расход калорий."
		"ArmorClass": return "Класс брони (AC). Базовая защита, зависит от Силы и Выносливости."
		"Reaction": return "Реакция (инициатива). Определяет очерёдность хода в бою."
		"LightStep": return "Лёгкий шаг. Снижает шанс быть обнаруженным при скрытном перемещении."
		"CritChance": return "Шанс нанести критический удар. Зависит от Удачи."
		"TurnOrder": return "Очерёдность хода. Влияет на скорость действий в пошаговом режиме."
		"HP": return "Очки здоровья. Когда упадут до нуля — персонаж погибает."
		"AP": return "Очки действия. Расходуются на передвижение, стрельбу и другие действия в бою."
		_:
			return ""

# Создаёт видимые Label'ы и запускает таймер
# === ДИНАМИЧЕСКИЙ МОНИТОРИНГ ===

func _create_monitor_block() -> void:
	var spacer := Label.new()
	spacer.text = ""
	spacer.add_theme_font_size_override("font_size", 14)
	console_output.add_child(spacer)

	var labels = []
	var texts = [
		"[ CPU LOAD ] : ...",
		"[ RAM USUS ] : ...",
		"[ IO WAIT  ] : ...",
		"[ THREADS  ] : ..."
	]

	for t in texts:
		var lbl := Label.new()
		lbl.text = t
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(0.0, 0.9, 0.65))
		console_output.add_child(lbl)
		labels.append(lbl)

	cpu_label = labels[0]
	ram_label = labels[1]
	io_label = labels[2]
	thread_label = labels[3]

	_start_monitor_updates()

func _start_monitor_updates() -> void:
	print("MONITOR STARTED")

	monitor_state = MonitorState.NORMAL
	monitor_time = 0.0

	if monitor_timer:
		monitor_timer.queue_free()

	monitor_timer = Timer.new()
	monitor_timer.wait_time = 0.3
	monitor_timer.timeout.connect(_update_monitor)
	add_child(monitor_timer)
	monitor_timer.start()

func _update_monitor() -> void:
	if is_editor_mode:
		return
	print("monitor_time: ", monitor_time, " | state: ", monitor_state)
	monitor_time += monitor_timer.wait_time
	match monitor_state:
		MonitorState.NORMAL:
			_update_normal()
			if monitor_time >= 6.0:
				_enter_glitch_phase()
		MonitorState.GLITCH:
			_update_glitch()
			if monitor_time >= 10.0:
				_enter_corrupted_phase()
		MonitorState.CORRUPTED:
			pass

func _update_normal() -> void:
	if cpu_label == null:
		print("CPU LABEL NULL")
		return

	cpu_label.text = "[ CPU LOAD ] : %d%%" % (randi() % 40)
	ram_label.text = "[ RAM USUS ] : %d%%" % (randi() % 100)
	io_label.text = "[ IO WAIT  ] : %.2f%%" % (randf() * 2.0)
	thread_label.text = "[ THREADS  ] : %d" % (randi() % 80)

func _enter_glitch_phase() -> void:
	monitor_state = MonitorState.GLITCH
	for lbl in [cpu_label, ram_label, io_label, thread_label]:
		if lbl and is_instance_valid(lbl):
			lbl.add_theme_color_override("font_color", Color(1, 0.1, 0.1))

func _update_glitch() -> void:
	cpu_label.text = corrupt_text("[ CPU LOAD ] : %d%%" % (randi() % 200))
	ram_label.text = corrupt_text("[ RAM USUS ] : %d%%" % (randi() % 500))
	io_label.text = corrupt_text("[ IO WAIT  ] : %.2f%%" % (randf() * 50.0))
	thread_label.text = corrupt_text("[ THREADS  ] : %d" % (randi() % 999))
	if randf() < 0.2: cpu_label.text = ""
	if randf() < 0.2: ram_label.text = ""
	if randf() < 0.2: io_label.text = ""
	if randf() < 0.2: thread_label.text = ""

func _enter_corrupted_phase() -> void:
	if is_editor_mode:
		return
	monitor_state = MonitorState.CORRUPTED
	monitor_timer.stop()

	# ⬛ 1. ЧЁРНЫЙ ЭКРАН (перед коннектом)
	_clear_console()
	await get_tree().create_timer(1.0).timeout
	if is_editor_mode:
		return

	# 📡 2. ДОЛГИЙ КОННЕКТ
	await _run_connection_sequence()
	await get_tree().create_timer(1.0).timeout

# пауза чтобы игрок УСПЕЛ прочитать
	await get_tree().create_timer(2.5).timeout

	_clear_console()

	# ⬛ 3. ЧЁРНЫЙ ЭКРАН (после коннекта — ВАЖНО)
	_clear_console()
	await get_tree().create_timer(1.2).timeout

	# ☠️ 4. КОРРАПТ
	await _spawn_corrupted_console()

func _type_line(label: Label, text: String, speed := 0.02) -> void:
	label.text = ""

	for i in text.length():
		label.text += text[i]

		# 👉 пауза на пробелах (как будто думает)
		if text[i] == " ":
			await get_tree().create_timer(speed * 2).timeout
		else:
			await get_tree().create_timer(speed).timeout

		# 👉 редкие "ошибки печати"
		if randf() < 0.03:
			label.text += "_"
			await get_tree().create_timer(0.05).timeout
			label.text = label.text.substr(0, label.text.length() - 1)

func _spawn_corrupted_console() -> void:
	var corrupted_lines = [
		corrupt_text("[ SYSTEM ] REINITIALIZING..."),
		corrupt_text("[ MEMORY ] ███ REALLOCATED"),
		corrupt_text("[ ERROR ] IDENTITY LOST"),
		corrupt_text("[ ??? ] YOU ARE STILL HERE"),
		"",
		"█ █ █ █ █ █ █ █ █ █ █",
		"",
		corrupt_text("$ █")
	]

	for line in corrupted_lines:
		var lbl := Label.new()
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(1, 0.1, 0.1))
		console_output.add_child(lbl)

		var speed = 0.02  # по дефолту быстро (система)

	# 👉 если это "кто-то пишет"
		if line.begins_with(">"):
			speed = 0.06

	# 👉 если есть многоточие (напряжение)
		if line.contains("..."):
			speed = 0.08

		await _type_line(lbl, line, speed)
		await get_tree().create_timer(0.1).timeout
func _run_connection_sequence() -> void:
	var lines = [
	# --- нормальный старт ---
	{ "text": "[ NET ] interface: eth0", "type": "system" },
	{ "text": "[ NET ] link detected", "type": "system" },
	{ "text": "", "type": "system" },

	{ "text": "[ DHCP ] request sent", "type": "system" },
	{ "text": "[ DHCP ] lease assigned: 10.13.37.66", "type": "system" },
	{ "text": "", "type": "system" },

	{ "text": "[ DNS ] resolving host...", "type": "system" },
	{ "text": "[ DNS ] response received", "type": "system" },
	{ "text": "[ DNS ] host: ???", "type": "warning" },
	{ "text": "", "type": "system" },

	# --- TCP ---
	{ "text": "[ TCP ] initiating handshake", "type": "system" },
	{ "text": "[ TCP ] SYN →", "type": "system" },
	{ "text": "[ TCP ] SYN-ACK ←", "type": "system" },
	{ "text": "[ TCP ] ACK →", "type": "system" },
	{ "text": "", "type": "system" },

	{ "text": "[ TCP ] handshake...", "type": "system" },
	{ "text": "[ TCP ] handshake...", "type": "system" },
	{ "text": "[ TCP ] handshake...", "type": "system" },
	{ "text": "", "type": "system" },

	# --- integrity ломается ---
	{ "text": "[ CHECK ] integrity", "type": "system" },
	{ "text": "[ CHECK ] integrity", "type": "system" },
	{ "text": "[ CHECK ] integrity", "type": "system" },
	{ "text": "[ ERROR ] integrity", "type": "warning" },
	{ "text": "", "type": "system" },

	# --- пинг начинает врать ---
	{ "text": "[ PING ] 12 ms", "type": "system" },
	{ "text": "[ PING ] 13 ms", "type": "system" },
	{ "text": "[ PING ] 12 ms", "type": "system" },
	{ "text": "[ PING ] 999 ms", "type": "warning" },
	{ "text": "[ PING ] timeout", "type": "warning" },
	{ "text": "[ PING ] 12 ms", "type": "warning" }, # ← уже подозрительно
	{ "text": "", "type": "system" },

	# --- пакеты ломаются ---
	{ "text": "[ PACKET ] sent: 33", "type": "system" },
	{ "text": "[ PACKET ] received: 31", "type": "warning" },
	{ "text": "[ PACKET ] received: 33", "type": "warning" },
	{ "text": "", "type": "system" },

	# --- потоки едут ---
	{ "text": "[ THREAD ] id: 42", "type": "system" },
	{ "text": "[ THREAD ] id: 43", "type": "system" },
	{ "text": "[ THREAD ] id: 43", "type": "warning" },
	{ "text": "[ THREAD ] id: 999", "type": "warning" },
	{ "text": "", "type": "system" },

	# --- данные ломаются ---
	{ "text": "[ DATA ] length: 128 bytes", "type": "system" },
	{ "text": "[ DATA ] length: 256 bytes", "type": "system" },
	{ "text": "[ DATA ] length: -1 bytes", "type": "warning" },
	{ "text": "", "type": "system" },

	# 💀 тут начинается жесть
	{ "text": "[ TCP ] session established", "type": "system" },
	{ "text": "[ TCP ] remote endpoint: UNKNOWN", "type": "warning" },
	{ "text": "", "type": "system" },

	{ "text": "[ WAIT ] ...", "type": "system" },
	{ "text": "[ WAIT ] timeout", "type": "warning" },
	{ "text": "", "type": "system" },

	# --- TLS уже подозрительный ---
	{ "text": "[ TLS ] negotiation started", "type": "system" },
	{ "text": "[ TLS ] certificate missing", "type": "warning" },
	{ "text": "[ TLS ] fallback accepted", "type": "warning" },
	{ "text": "", "type": "system" },

	# --- авторизация ломается ---
	{ "text": "[ AUTH ] sending credentials", "type": "system" },
	{ "text": "[ AUTH ] no credentials found", "type": "warning" },
	{ "text": "[ AUTH ] accepted", "type": "warning" },
	{ "text": "", "type": "system" },

	# 👁 тут уже НЕ система
	{ "text": corrupt_text("[ ROUTE ] path unresolved"), "type": "corrupt" },
	{ "text": corrupt_text("[ TRACE ] origin mismatch"), "type": "corrupt" },
	{ "text": "", "type": "system" },

	{ "text": "[ SESSION ] already active", "type": "warning" },
	{ "text": "[ SESSION ] already active", "type": "warning" },
	{ "text": "", "type": "system" },

	# 💀 ВОТ ЗДЕСЬ ВАЖНО — "кто-то пишет"
	{ "text": "> _", "type": "intruder" },
	{ "text": "> who are you", "type": "intruder" },
	{ "text": "", "type": "system" },

	# финал
	{ "text": corrupt_text("[ STATUS ] session persists"), "type": "corrupt" },
	{ "text": corrupt_text("[ STATUS ] daemon unavailable"), "type": "corrupt" },
	
	{ "text": "[ WAIT ] ...", "type": "system" },
	{ "text": "[ WAIT ] timeout", "type": "warning" },
	{ "text": "", "type": "system" },
	
	{ "text": "[ PING ] 12 ms", "type": "system" },
	{ "text": "[ PING ] 13 ms", "type": "system" },
	{ "text": "[ PING ] 12 ms", "type": "system" },
	{ "text": "[ PING ] 999 ms", "type": "warning" },
	{ "text": "[ PING ] timeout", "type": "warning" },
	{ "text": "[ PING ] 12 ms", "type": "warning" }, # ← уже подозрительно
	{ "text": "", "type": "system" },
]

	for line in lines:
		var text = line["text"]

		var lbl := Label.new()
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(1, 0.1, 0.1))
		console_output.add_child(lbl)

		var speed = 0.02

		if text.contains("WARNING") or text.contains("ERROR"):
			speed = 0.04

		await _type_line(lbl, text, speed)
		await get_tree().create_timer(0.12).timeout

func _clear_console() -> void:
	for child in console_output.get_children():
		child.queue_free()
