# Guardado local en el teléfono (user://)
const PATH = "user://world.json"

static func read() -> Dictionary:
	if FileAccess.file_exists(PATH):
		var d = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if d is Dictionary:
			return d
	return {"seed": "cubria", "edits": {}}

static func write(d: Dictionary) -> void:
	var f = FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
		f.close()
		DirAccess.rename_absolute(PATH + ".tmp", PATH)
