extends Node
# class_name убран, потому что скрипт является синглтоном

var _items: Dictionary = {}

func _ready():
	scan_all()

# ------------------------------------------------------------
# СКАНИРОВАНИЕ ВСЕХ ПАПОК
# ------------------------------------------------------------
func scan_all():
	_items.clear()
	_scan_directory("res://resources/itemsdata/weapons/")
	_scan_directory("res://resources/itemsdata/armors/")
	_scan_directory("res://resources/itemsdata/consumables/")
	_scan_directory("res://resources/itemsdata/ammo/")
	_scan_directory("res://resources/itemsdata/junk/")
	# Если появятся новые папки, просто добавь их сюда
	print("[ItemDatabase] Загружено предметов: ", _items.size())

# ------------------------------------------------------------
# СКАНИРОВАНИЕ ОДНОЙ ПАПКИ
# ------------------------------------------------------------
func _scan_directory(path: String):
	var dir = DirAccess.open(path)
	if not dir:
		print("[ItemDatabase] Папка не найдена: ", path)
		return
	
	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.ends_with(".tres"):
			var full_path = path + file_name
			var item = load(full_path)
			if item and item is ItemData:
				# Ключ: "weapons/mp_5" (имя файла без расширения + подпапка)
				var key = path.replace("res://resources/itemsdata/", "") + file_name.get_basename()
				_items[key] = item
				# print("[ItemDatabase] Загружен: ", key)   # отладка, потом уберём
		file_name = dir.get_next()
	dir.list_dir_end()

# ------------------------------------------------------------
# ПОЛУЧЕНИЕ ОРИГИНАЛЬНОГО РЕСУРСА ПО ID
# ------------------------------------------------------------
func get_item(item_id: String) -> ItemData:
	return _items.get(item_id, null)
