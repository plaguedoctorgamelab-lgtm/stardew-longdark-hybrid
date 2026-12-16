extends SceneTree
## Runs every automated test with no window and exits with 0 on pass, 1 on
## fail. Each tests/test_*.gd file holds test_* methods that take a TestCase.
## Run: godot --headless --path . -s tests/run_tests.gd [-- filter]
##
## Player Bot Spec, Stage 1: test files in tests/bot/ run too. A file with
## const ON_DEMAND (the golden path, the play styles) runs only when the
## filter names it. A test in tests/known_failures.json runs and reports
## but doesn't fail the run. "  RUN  <test>" before each test lets
## tools/run_tests.py name the test an error line came from.

const TEST_DIRS := ["res://tests/", "res://tests/bot/"]
const KNOWN_FAILURES := "res://tests/known_failures.json"


## {test name: {tracker_id, reason}} from tests/known_failures.json.
static func known_failures() -> Dictionary:
	var out := {}
	if not FileAccess.file_exists(KNOWN_FAILURES):
		return out
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(KNOWN_FAILURES))
	if d is Array:
		for e: Variant in d:
			if e is Dictionary and str(e.get("test", "")) != "":
				out[str(e["test"])] = e
	return out


func _initialize() -> void:
	# A broken test must never hang the run.
	var long_run := OS.get_cmdline_user_args().size() > 0 and str(OS.get_cmdline_user_args()[0]) in ["golden", "styles"]
	create_timer(6 * 3600.0 if long_run else 1800.0).timeout.connect(func() -> void:
		print("TIMED OUT")
		quit(2))
	_run()


func _run() -> void:
	var filter := ""
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		filter = args[0]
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
	var known := known_failures()
	var passed := 0
	var known_seen := 0
	var failed: Array[String] = []
	var started := Time.get_ticks_msec()
	for path in files:
		var f := path.get_file()
		var script: GDScript = load(path)
		if script == null or not script.can_instantiate():
			failed.append("%s (did not compile)" % f)
			continue
		var od: Variant = script.get_script_constant_map().get("ON_DEMAND", null)
		if od != null and (filter == "" or not (f.get_basename().contains(filter) or str(od).contains(filter) or filter.contains(str(od)))):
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
			elif known.has(full):
				known_seen += 1
				print("  KNOWN  %s  (tracker #%s: %s)" % [full, known[full].get("tracker_id", "?"), known[full].get("reason", "")])
				for msg in tc.failures:
					print("        - %s" % msg)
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
	print("")
	print("%d passed, %d failed, %d known failures  (%.1f s)" % [passed, failed.size(), known_seen, (Time.get_ticks_msec() - started) / 1000.0])
	for f in failed:
		print("FAILED: %s" % f)
	quit(0 if failed.is_empty() and passed + known_seen > 0 else 1)
