extends MarginContainer

const Migration = preload("res://migrate_save.gd")
const EXPECTED_V2 := {"version": 2, "progress": {"level": 7, "xp": 420}}
const EXISTING_V2 := "{\"version\": 2, \"progress\": {\"level\": 99, \"xp\": 9000}}\n"
const FAILURE_CASES := [
	["잘린 JSON", "truncated.json", "INVALID_JSON"],
	["잘못된 JSON", "malformed.json", "INVALID_JSON"],
	["미래 버전 3", "save-v3.json", "FUTURE_VERSION"],
]

@onready var run_button: Button = %Run
@onready var status: Label = %Status
@onready var output: RichTextLabel = %Output

var run_count := 0


func _ready() -> void:
	run_button.pressed.connect(_run)
	if "--verify" in OS.get_cmdline_user_args():
		var first_passed := _run()
		var second_passed := _run()
		get_tree().quit(0 if first_passed and second_passed else 1)


func _run() -> bool:
	run_count += 1
	run_button.text = "다시 검사"
	var temporary := DirAccess.create_temp("godot-save-compatibility", true)
	if temporary == null:
		status.text = "임시 폴더를 만들 수 없습니다."
		output.text = ""
		printerr(status.text)
		return false

	var folder := temporary.get_current_dir()
	var blocks: Array[String] = []
	var passed := _check_success(folder, blocks)
	for test in FAILURE_CASES:
		if _check_failure(folder, test, blocks):
			passed += 1

	status.text = "%d회차 · %d/4 통과" % [run_count, passed]
	output.text = "\n\n".join(blocks) + "\n\n이번 실행의 임시 폴더\n" + folder
	output.scroll_to_line(0)
	print("%s\n%s" % [status.text, output.text])
	return passed == 4


func _check_success(folder: String, blocks: Array[String]) -> int:
	var source := "res://fixtures/save-v1.json"
	var before := FileAccess.get_file_as_bytes(source)
	var destination := folder.path_join("converted-v2.json")
	var result := Migration.migrate(source, destination)
	var saved := _read_input(destination)
	var intact := _bytes_match(source, before)
	var saved_data: Variant = JSON.parse_string(saved)
	var expected_json := JSON.stringify(EXPECTED_V2)
	var passed: bool = result == "OK" and saved_data == JSON.parse_string(expected_json) and intact

	blocks.append("\n".join([
		"[%s] 정상 v1 변환" % _pass_label(passed),
		"입력  save-v1.json   " + _display_json(before),
		"기대  OK · %s · 원본 바이트 일치" % expected_json,
		"실제  %s · %s · 원본 바이트 %s" % [
			result, _display_json(saved.to_utf8_buffer()), _match_label(intact)],
	]))
	return 1 if passed else 0


func _check_failure(folder: String, test: Array, blocks: Array[String]) -> bool:
	var title: String = test[0]
	var name: String = test[1]
	var expected: String = test[2]
	var source := "res://fixtures".path_join(name)
	var before := FileAccess.get_file_as_bytes(source)
	var stem := name.get_basename()
	var empty_path := folder.path_join(stem + "-new-v2.json")
	var existing_path := folder.path_join(stem + "-existing-v2.json")
	var first_result := Migration.migrate(source, empty_path)
	var no_output := not FileAccess.file_exists(empty_path)
	var intact := _bytes_match(source, before)

	var second_result := "SETUP_ERROR"
	var seed := FileAccess.open(existing_path, FileAccess.WRITE)
	if seed != null:
		var stored := seed.store_string(EXISTING_V2)
		seed.close()
		if stored and _bytes_match(existing_path, EXISTING_V2.to_utf8_buffer()):
			second_result = Migration.migrate(source, existing_path)

	intact = _bytes_match(source, before) and intact
	var existing_intact := _bytes_match(existing_path, EXISTING_V2.to_utf8_buffer())
	var passed := first_result == expected and second_result == expected
	passed = passed and intact and no_output and existing_intact
	blocks.append("\n".join([
		"[%s] %s" % [_pass_label(passed), title],
		"입력  %s   %s" % [name, _display_json(before)],
		"기대  %s (두 번) · 원본 일치 · v2 미생성 · 기존 v2 일치" % expected,
		"실제  %s / %s · 원본 %s · v2 %s · 기존 v2 %s" % [
			first_result, second_result, _match_label(intact),
			"미생성" if no_output else "생성됨", _match_label(existing_intact)],
	]))
	return passed


func _bytes_match(path: String, before: PackedByteArray) -> bool:
	return not before.is_empty() and FileAccess.get_file_as_bytes(path) == before


func _read_input(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	return FileAccess.get_file_as_string(path)


func _display_json(bytes: PackedByteArray) -> String:
	if bytes.is_empty():
		return "(없음)"
	var lines := bytes.get_string_from_utf8().split("\n", false)
	for index in lines.size():
		lines[index] = lines[index].strip_edges()
	return "".join(lines)


func _pass_label(passed: bool) -> String:
	return "통과" if passed else "실패"


func _match_label(matches: bool) -> String:
	return "일치" if matches else "불일치"
