extends SceneTree
## Uruchamia wszystkie testy: godot --headless --fixed-fps 60 --path . -s tests/run_tests.gd
## Wybrane pliki: ... -s tests/run_tests.gd -- test_rider.gd. Wszystkie naraz: tests/run_all.sh
## Test nie przechodzi także wtedy, gdy silnik zgłosi w jego trakcie błąd.


class ErrorCatcher:
	extends Logger
	var errors: Array[String] = []

	func _log_error(
		_function: String,
		file: String,
		line: int,
		code: String,
		rationale: String,
		_editor_notify: bool,
		error_type: int,
		_backtraces: Array[ScriptBacktrace]
	) -> void:
		if error_type != ERROR_TYPE_WARNING:
			errors.append("%s:%d %s %s" % [file, line, code, rationale])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var catcher := ErrorCatcher.new()
	OS.add_logger(catcher)
	var passed := 0
	var failed := 0
	var chosen := OS.get_cmdline_user_args()
	for file in DirAccess.get_files_at("res://tests"):
		if not chosen.is_empty() and file not in chosen:
			continue
		if not (file.begins_with("test_") and file.ends_with(".gd")) or file == "test_case.gd":
			continue
		var script: GDScript = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			failed += 1
			print("BŁĄD  %s: nie da się wczytać" % file)
			continue
		for method in script.get_script_method_list():
			var test_name: String = method["name"]
			if not test_name.begins_with("test_"):
				continue
			catcher.errors.clear()
			var test: TestCase = script.new()
			test.tree = self
			await test.call(test_name)
			var problems := test.failures + catcher.errors
			if problems.is_empty():
				passed += 1
				print("OK    %s: %s" % [file, test_name])
			else:
				failed += 1
				print("BŁĄD  %s: %s\n      %s" % [file, test_name, "\n      ".join(problems)])
	print("\nPrzeszło: %d, nie przeszło: %d" % [passed, failed])
	OS.remove_logger(catcher)
	# Wątek dźwięku potrzebuje chwili, żeby zwolnić ostatnie nagrania.
	for i in 5:
		OS.delay_msec(40)
		await process_frame
	quit(0 if failed == 0 and passed > 0 else 1)
