extends RefCounted


static func migrate(source: String, destination: String) -> String:
	var input := FileAccess.open(source, FileAccess.READ)
	if input == null:
		return "READ_ERROR"

	var json := JSON.new()
	if json.parse(input.get_as_text()) != OK:
		return "INVALID_JSON"
	input.close()

	if not json.data is Dictionary:
		return "INVALID_SAVE"
	var save: Dictionary = json.data
	var version: Variant = save.get("version")
	if not _is_integer_in_range(version, 1):
		return "INVALID_SAVE"
	if version > 2:
		return "FUTURE_VERSION"
	if version != 1:
		return "UNSUPPORTED_VERSION"

	var level: Variant = save.get("level")
	var xp: Variant = save.get("xp")
	if not _is_integer_in_range(level, 1) or not _is_integer_in_range(xp, 0):
		return "INVALID_SAVE"

	var v2 := {"version": 2, "progress": {"level": int(level), "xp": int(xp)}}
	if FileAccess.file_exists(destination):
		return "DESTINATION_EXISTS"

	var contents := JSON.stringify(v2, "  ") + "\n"
	var staged := destination + ".tmp"
	var output := FileAccess.open(staged, FileAccess.WRITE)
	if output == null:
		return "WRITE_ERROR"
	var stored := output.store_string(contents)
	output.close()

	# 결과 파일을 공개하기 전에 임시 파일을 다시 읽어 확인한다.
	if not stored or FileAccess.get_file_as_bytes(staged) != contents.to_utf8_buffer():
		DirAccess.remove_absolute(staged)
		return "WRITE_ERROR"
	if DirAccess.rename_absolute(staged, destination) != OK:
		DirAccess.remove_absolute(staged)
		return "WRITE_ERROR"
	return "OK"


static func _is_integer_in_range(value: Variant, minimum: int) -> bool:
	if not (value is float or value is int):
		return false
	return value >= minimum and value <= 2147483647 and value == floor(value)
