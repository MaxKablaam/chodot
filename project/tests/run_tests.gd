extends SceneTree
## Headless test runner.
##
##   godot --headless --path project -s res://tests/run_tests.gd
##
## Discovers every res://tests/test_*.gd, instantiates it and runs each method
## named test_*. Test methods may `await`. Exit code is non-zero on any failure.

const TEST_DIR := "res://tests"
const TEST_TIMEOUT_SEC := 20.0

var passed := 0
var failed := 0
var failures: Array[String] = []


func _initialize() -> void:
	_run_all.call_deferred()


func _run_all() -> void:
	var files := DirAccess.get_files_at(TEST_DIR)
	files.sort()
	for file in files:
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		await _run_file(TEST_DIR.path_join(file))

	print("")
	print("==== %d passed, %d failed ====" % [passed, failed])
	for f in failures:
		print("FAIL: ", f)
	quit(1 if failed > 0 else 0)


func _run_file(path: String) -> void:
	var script: GDScript = load(path)
	if script == null:
		_record_failure(path, "could not load script")
		return

	var methods: Array[String] = []
	for m in script.get_script_method_list():
		if m.name.begins_with("test_"):
			methods.append(m.name)
	methods.sort()

	for method in methods:
		var suite: TestCase = script.new()
		suite.tree = self
		root.add_child(suite)
		var label := "%s::%s" % [path.get_file(), method]

		await suite.set_up()
		# Run with a watchdog so a hung await cannot stall the whole run.
		var done := [false]
		var run := func():
			await suite.call(method)
			done[0] = true
		run.call()
		var waited := 0.0
		while not done[0] and waited < TEST_TIMEOUT_SEC:
			await process_frame
			waited += 1.0 / 60.0
		if not done[0]:
			suite.failures.append("timed out after %ss" % TEST_TIMEOUT_SEC)
		await suite.tear_down()

		if suite.failures.is_empty():
			passed += 1
			print("ok    ", label)
		else:
			failed += 1
			print("FAIL  ", label)
			for msg in suite.failures:
				print("        ", msg)
				failures.append("%s: %s" % [label, msg])
		suite.queue_free()
		await process_frame


func _record_failure(label: String, msg: String) -> void:
	failed += 1
	failures.append("%s: %s" % [label, msg])
	print("FAIL  ", label, " ", msg)
