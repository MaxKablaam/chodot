extends TestCase

const SLEEPER := "while (true) { 100::ms => now; }"


func test_vm_can_be_created() -> void:
	var vm := make_vm()
	assert_true(vm != null, "vm created")
	assert_true(vm.hello_node().begins_with("Hello GDExtension Node"), "hello_node")


func test_no_shreds_initially() -> void:
	var vm := make_vm()
	assert_eq(vm.get_shred_ids().size(), 0, "initial shreds")


func test_run_code_adds_shred() -> void:
	var vm := make_vm()
	vm.run_code(SLEEPER)
	assert_eq(vm.get_shred_ids().size(), 1, "one shred after run_code")


func test_shred_ids_are_unique() -> void:
	var vm := make_vm()
	vm.run_code(SLEEPER)
	vm.run_code(SLEEPER)
	var ids := vm.get_shred_ids()
	assert_eq(ids.size(), 2, "two shreds")
	assert_true(ids[0] != ids[1], "ids differ")


func test_run_code_returns_true_on_success() -> void:
	var vm := make_vm()
	assert_eq(vm.run_code(SLEEPER), true)


func test_run_code_compile_error_returns_false_without_adding_shred() -> void:
	var vm := make_vm()
	assert_eq(vm.run_code("this is not valid chuck ((("), false)
	assert_eq(vm.get_shred_ids().size(), 0, "no shred added")
	# VM is still usable afterwards.
	assert_eq(vm.run_code(SLEEPER), true)
	assert_eq(vm.get_shred_ids().size(), 1)


func test_add_shred_missing_file_returns_false() -> void:
	var vm := make_vm()
	assert_eq(vm.add_shred("/nonexistent/nope.ck"), false)
	assert_eq(vm.get_shred_ids().size(), 0, "no shred added")


func test_remove_last_shred() -> void:
	var vm := make_vm()
	vm.run_code(SLEEPER)
	vm.run_code(SLEEPER)
	var first := vm.get_shred_ids()[0]
	vm.remove_last_shred()
	var ids := vm.get_shred_ids()
	assert_eq(ids.size(), 1, "one left")
	assert_eq(ids[0], first, "the first shred remains")


func test_remove_last_shred_when_empty_is_safe() -> void:
	var vm := make_vm()
	vm.remove_last_shred()
	assert_eq(vm.get_shred_ids().size(), 0)


func test_remove_all_shreds() -> void:
	var vm := make_vm()
	vm.run_code(SLEEPER)
	vm.run_code(SLEEPER)
	vm.remove_all_shreds()
	assert_eq(vm.get_shred_ids().size(), 0, "all removed")


func test_add_shred_from_file() -> void:
	var vm := make_vm()
	vm.add_shred(ProjectSettings.globalize_path("res://tests/fixtures/sleeper.ck"))
	assert_eq(vm.get_shred_ids().size(), 1, "file shred added")
