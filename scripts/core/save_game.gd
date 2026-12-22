class_name SaveGame
extends RefCounted
## Reads and writes the save file as JSON.

const PATH := "user://save.json"
const VERSION := 8
const BACKUP := ".bak"


static func save(path: String, data: Dictionary) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	var text := JSON.stringify(data)
	var wrote := f.store_string(text) and f.get_position() >= text.length()
	f.close()
	if not wrote:
		return false   # a full phone, say: the last good save stays as it was
	var real := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(real, real + BACKUP)
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), real) == OK


## The save, or the one before it when the newest is missing or damaged. {} means there is no world yet.
static func load(path: String) -> Dictionary:
	var data := read(path)
	if not data.is_empty():
		return data
	return read(path + BACKUP)


static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text := FileAccess.get_file_as_string(path)
	var json := JSON.new()
	if json.parse(text) != OK:
		return {}
	return json.data if json.data is Dictionary else {}


static func delete(path: String) -> void:
	for p in [path, path + BACKUP]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
