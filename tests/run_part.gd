extends "res://tests/run_tests.gd"
## Runs one part of the tests, so several can run side by side (tests/run_parallel.sh starts them all):
##   ... -s res://tests/run_part.gd -- --part=2/6     or only some:  -- --only=_test_eating,_test_boost_fx
## The tests and their order come from run_tests.gd's own _run().

func _run() -> void:
	var names: Array[String] = []
	var src := FileAccess.get_file_as_string("res://tests/run_tests.gd")
	src = src.substr(src.find("func _run()"))
	src = src.left(src.find("print(\"RESULT"))
	var re := RegEx.create_from_string("_test_\\w+")
	for m in re.search_all(src):
		if m.get_string() != "_test_setup" and m.get_string() not in names:
			names.append(m.get_string())
	var mine := names
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--part="):
			var p := arg.trim_prefix("--part=").split("/")
			var i := int(p[0]) - 1
			var n := int(p[1])
			mine = names.slice(names.size() * i / n, names.size() * (i + 1) / n)
		elif arg.begins_with("--only="):
			mine = []
			mine.assign(arg.trim_prefix("--only=").split(","))
	await _test_setup()
	for t in mine:
		await call(t)
	print("RESULT: %s (%d failures, %d of %d tests)" % ["PASS" if _failures == 0 else "FAIL", _failures, mine.size(), names.size()])
	quit(1 if _failures else 0)
