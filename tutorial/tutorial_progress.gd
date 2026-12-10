class_name TutorialProgress
extends RefCounted
## Which tutorial lessons are finished, saved to user://tutorial.cfg.

const FILE := "user://tutorial.cfg"

static var _done := {}
static var _loaded := false
## Off in the tests, so they never touch the player's saved progress.
static var persist := true


static func is_done(id: String) -> bool:
	_load()
	return _done.has(id)


static func mark_done(id: String) -> void:
	_load()
	if _done.has(id):
		return
	_done[id] = true
	if not persist:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("lessons", "done", PackedStringArray(_done.keys()))
	cfg.save(FILE)


static func done_count() -> int:
	_load()
	return _done.size()


## Index of the first lesson not finished yet (0 when none or all are).
static func next_lesson() -> int:
	var all := Lessons.flat()
	for i in all.size():
		if not is_done(all[i]["id"]):
			return i
	return 0


## Forgets everything in memory (tests; the saved file is untouched).
static func reset() -> void:
	_done.clear()
	_loaded = true


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(FILE) != OK:
		return
	for id in cfg.get_value("lessons", "done", PackedStringArray()):
		_done[str(id)] = true
