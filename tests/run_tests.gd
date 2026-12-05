extends SceneTree
## Headless test runner: godot --headless --script res://tests/run_tests.gd


func _initialize() -> void:
	var passed := 0
	var failed := 0
	var dir := DirAccess.open("res://tests")
	var files := Array(dir.get_files()).filter(
		func(f: String) -> bool: return f.begins_with("test_") and f.ends_with(".gd") and f != "test_case.gd")
	files.sort()
	for file in files:
		var script: Script = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			failed += 1
			print("FAIL %s: could not load" % file)
			continue
		for m in script.get_script_method_list():
			var name: String = m["name"]
			if not name.begins_with("test_"):
				continue
			var t = script.new()
			t.call(name)
			if t.failures.is_empty():
				passed += 1
				print("PASS %s.%s" % [file, name])
			else:
				failed += 1
				print("FAIL %s.%s: %s" % [file, name, "; ".join(t.failures)])
	# Extra smoke runs (smoke_main.gd is run on its own by the build).
	for file in Array(dir.get_files()):
		if file.begins_with("smoke_") and file.ends_with(".gd") and file != "smoke_main.gd":
			var out := []
			var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://tests/" + file], out, true)
			var text := "".join(out)
			if code == 0 and text.contains("SMOKE OK") and not text.contains("SCRIPT ERROR"):
				passed += 1
				print("PASS %s" % file)
			else:
				failed += 1
				print("FAIL %s (exit %d)\n%s" % [file, code, text])
	print("%d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 and passed > 0 else 1)
