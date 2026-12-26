extends SceneTree
## Runs every automated test with no window and exits with 0 on pass, 1 on
## fail. Each tests/test_*.gd file holds test_* methods that take a TestCase.
## Run: godot --headless --path . -s tests/run_tests.gd [-- filter]
##
## Player Bot Spec, Stage 1: test files in tests/bot/ run too. A file with
## const ON_DEMAND (the golden path, the play styles) runs only when the
## filter names it. No test is excused by name (M0 fix 2: the old
## known-failures list is gone). "  RUN  <test>" before each test lets
## tools/run_tests.py name the test an error line came from.
## "files=a.gd,b.gd" runs just those files, whole: one part of a run that
## tools/run_tests.py --parts splits up. A file that is done prints "  FILE  ".

const TEST_DIRS := ["res://tests/", "res://tests/bot/"]
func _initialize() -> void:
	# A broken test must never hang the run.
	var long_run := OS.get_cmdline_user_args().size() > 0 and str(OS.get_cmdline_user_args()[0]) in ["golden", "styles"]
	create_timer(6 * 3600.0 if long_run else 3000.0).timeout.connect(func() -> void:
		print("TIMED OUT")
		quit(2))
	_run()


func _run() -> void:
	var filter := ""
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		filter = args[0]
	var only: PackedStringArray = []
	if filter.begins_with("files="):
		only = filter.trim_prefix("files=").split(",", false)
		filter = ""
	var files: Array[String] = []
	for dir: String in TEST_DIRS:
		if not DirAccess.dir_exists_absolute(dir):
			continue
		var here: Array[String] = []
		for f in DirAccess.get_files_at(dir):
			if f.begins_with("test_") and f.ends_with(".gd"):
				here.append(dir + f)
		here.sort()
		files.append_array(here)
	var passed := 0
	var failed: Array[String] = []
	var started := Time.get_ticks_msec()
	for path in files:
		var f := path.get_file()
		if not only.is_empty() and not only.has(f):
			continue
		var script: GDScript = load(path)
		if script == null or not script.can_instantiate():
			failed.append("%s (did not compile)" % f)
			print("  FILE  %s" % f)
			continue
		var od: Variant = script.get_script_constant_map().get("ON_DEMAND", null)
		if od != null and (filter == "" or not (f.get_basename().contains(filter) or str(od).contains(filter) or filter.contains(str(od)))):
			print("  FILE  %s" % f)
			continue
		var suite: Object = script.new()
		for m in script.get_script_method_list():
			var mname: String = m["name"]
			if not mname.begins_with("test_"):
				continue
			var full := "%s:%s" % [f.get_basename(), mname]
			if filter != "" and not full.contains(filter):
				continue
			var tc := TestCase.new(full)
			print("  RUN  %s" % full)
			var t0 := Time.get_ticks_msec()
			await suite.call(mname, tc)
			var ms := Time.get_ticks_msec() - t0
			if tc.failures.is_empty():
				passed += 1
				print("  PASS  %s  (%d ms)" % [full, ms])
			else:
				failed.append(full)
				print("  FAIL  %s" % full)
				for msg in tc.failures:
					print("        - %s" % msg)
		if suite.has_method("cleanup"):
			suite.call("cleanup")
		# The file's games are done with: let them go (0.10.0).
		suite = null
		GameSession.release_all()
		print("  FILE  %s" % f)
	print("")
	print("%d passed, %d failed  (%.1f s)" % [passed, failed.size(), (Time.get_ticks_msec() - started) / 1000.0])
	for f in failed:
		print("FAILED: %s" % f)
	quit(0 if failed.is_empty() and passed > 0 else 1)
