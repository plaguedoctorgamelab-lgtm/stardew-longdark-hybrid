extends SceneTree
## Memory per test game: makes games one after another and prints how much
## memory and how many objects are still held. Not part of the tests.
## Run: godot --headless --path . -s tests/support/probe_memory.gd [cut]


func _cut(o: Object) -> void:
	for sig: Dictionary in o.get_signal_list():
		for c: Dictionary in o.get_signal_connection_list(sig["name"]):
			o.disconnect(sig["name"], c["callable"])


func _initialize() -> void:
	var cut := OS.get_cmdline_user_args().has("cut")
	for i in 21:
		var s := TestCase.new_session()
		if cut:
			for p: Dictionary in s.get_property_list():
				var v: Variant = s.get(p["name"])
				if v is Object and is_instance_valid(v):
					_cut(v)
			_cut(s)
		s = null
		if i % 5 == 0:
			print(i, "  mem MB ", snappedf(OS.get_static_memory_usage() / 1048576.0, 0.1), "  objects ", Performance.get_monitor(Performance.OBJECT_COUNT))
	quit(0)
