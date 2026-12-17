extends TestCase
## Globals and events. These need the VM actually running, so each test waits
## for ChucK to process messages while the generator player is playing.


func test_read_int_global_written_by_chuck() -> void:
	var vm := make_vm()
	vm.watch_global_int("gi")
	vm.run_code("global int gi; 42 => gi; while (true) { 10::ms => now; }")
	var ok := await wait_until(func(): return vm.get_global_int("gi") == 42)
	assert_true(ok, "int global should reach 42, got %s" % vm.get_global_int("gi"))


func test_read_float_global_written_by_chuck() -> void:
	var vm := make_vm()
	vm.watch_global_float("gf")
	vm.run_code("global float gf; 1.5 => gf; while (true) { 10::ms => now; }")
	var ok := await wait_until(func(): return is_equal_approx(vm.get_global_float("gf"), 1.5))
	assert_true(ok, "float global should reach 1.5, got %s" % vm.get_global_float("gf"))


func test_unwatched_global_reads_zero() -> void:
	var vm := make_vm()
	assert_eq(vm.get_global_int("never_registered"), 0)
	assert_almost_eq(vm.get_global_float("never_registered"), 0.0)


func test_set_int_global_visible_to_chuck() -> void:
	var vm := make_vm()
	vm.watch_global_int("echo")
	vm.run_code("global int gi; global int echo; while (true) { gi * 2 => echo; 10::ms => now; }")
	vm.set_global_int("gi", 21)
	var ok := await wait_until(func(): return vm.get_global_int("echo") == 42)
	assert_true(ok, "echo should be 42, got %s" % vm.get_global_int("echo"))


func test_set_float_global_visible_to_chuck() -> void:
	var vm := make_vm()
	vm.watch_global_float("echo")
	vm.run_code("global float gf; global float echo; while (true) { gf * 2.0 => echo; 10::ms => now; }")
	vm.set_global_float("gf", 1.25)
	var ok := await wait_until(func(): return is_equal_approx(vm.get_global_float("echo"), 2.5))
	assert_true(ok, "echo should be 2.5, got %s" % vm.get_global_float("echo"))


func test_set_string_global_visible_to_chuck() -> void:
	var vm := make_vm()
	vm.watch_global_int("len")
	vm.run_code("global string gs; global int len; while (true) { gs.length() => len; 10::ms => now; }")
	vm.set_global_string("gs", "hello")
	var ok := await wait_until(func(): return vm.get_global_int("len") == 5)
	assert_true(ok, "string length should be 5, got %s" % vm.get_global_int("len"))


func test_broadcast_event_wakes_all_waiters() -> void:
	var vm := make_vm()
	vm.watch_global_int("count")
	vm.run_code("""
		global Event go; global int count;
		fun void waiter() { go => now; count++; }
		spork ~ waiter(); spork ~ waiter();
		while (true) { 10::ms => now; }
	""")
	await tree.create_timer(0.3).timeout
	vm.broadcast_global_event("go")
	var ok := await wait_until(func(): return vm.get_global_int("count") == 2)
	assert_true(ok, "both waiters should wake, got %s" % vm.get_global_int("count"))


func test_signal_event_wakes_exactly_one_waiter() -> void:
	var vm := make_vm()
	vm.watch_global_int("count")
	vm.watch_global_int("ready")
	# Unlike broadcast, ChucK does not retry a signal sent before the Event
	# exists, so wait until the shred reports both waiters are parked.
	vm.run_code("""
		global Event go; global int count; global int ready;
		fun void waiter() { go => now; count++; }
		spork ~ waiter(); spork ~ waiter();
		10::ms => now;
		1 => ready;
		while (true) { 10::ms => now; }
	""")
	var is_ready := await wait_until(func(): return vm.get_global_int("ready") == 1)
	assert_true(is_ready, "shred should report ready")
	vm.signal_global_event("go")
	await wait_until(func(): return vm.get_global_int("count") >= 1)
	await tree.create_timer(0.3).timeout  # give a wrongly-woken second waiter time to show up
	assert_eq(vm.get_global_int("count"), 1, "signal wakes exactly one")


func test_chuck_event_signal_emitted_to_godot() -> void:
	var vm := make_vm()
	var received: Array[String] = []
	vm.chuck_event.connect(func(name: String): received.append(name))
	vm.run_code("global Event ping; while (true) { ping.broadcast(); 50::ms => now; }")
	var ok := await wait_until(func(): return received.has("ping"))
	assert_true(ok, "chuck_event('ping') should be emitted")
