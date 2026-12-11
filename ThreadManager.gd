extends Node

# Сигнал, который вызывается, когда задача завершена
signal task_completed(task_id: int, result)

var _task_results: Dictionary = {}  # id -> результат
var _task_counter: int = 0          # Для генерации уникальных id

# =============================================================================
# ПУБЛИЧНЫЕ МЕТОДЫ
# =============================================================================

# Выполняет функцию в фоновом потоке.
# task_callable: Callable, который нужно выполнить
# возвращает task_id, по которому можно отследить результат через сигнал task_completed
func run_task(task_callable: Callable) -> int:
	var task_id = _task_counter
	_task_counter += 1
	_task_results[task_id] = null
	
	# WorkerThreadPool.add_task() принимает Callable и возвращает id задачи
	var worker_id = WorkerThreadPool.add_task(_worker_func.bind(task_callable, task_id))
	
	# Пока worker_id нам не нужен для отслеживания, используем сигнал.
	# Godot сам сообщит, когда задача завершится.
	return task_id

# Возвращает результат задачи, если он уже есть. Иначе возвращает null.
# Это неблокирующий вызов.
func get_result(task_id: int):
	if _task_results.has(task_id):
		return _task_results[task_id]
	return null

# Проверяет, завершена ли задача
func is_task_completed(task_id: int) -> bool:
	return _task_results.get(task_id) != null or not _task_results.has(task_id)

# =============================================================================
# ВНУТРЕННЯЯ ЛОГИКА
# =============================================================================

# Эта функция выполняется в фоновом потоке
func _worker_func(task_callable: Callable, task_id: int) -> void:
	# Выполняем переданную функцию
	var result = task_callable.call()
	
	# Возвращаем результат в основной поток через call_deferred
	_store_result.call_deferred(task_id, result)

# Сохраняем результат и вызываем сигнал (уже в основном потоке)
func _store_result(task_id: int, result) -> void:
	_task_results[task_id] = result
	task_completed.emit(task_id, result)
	
	# Опционально: удалить старые результаты, если боишься утечек памяти
	# Но для простоты пока оставим.
