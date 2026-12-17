class_name TestCase extends Node
## Base class for tests: assertions plus helpers for building a running ChucK VM.

var tree: SceneTree
var failures: Array[String] = []
var _players: Array[Node] = []


func set_up() -> void:
	pass


func tear_down() -> void:
	pass


# --- assertions (record a failure, never abort the test) ---------------------

func assert_true(cond: bool, msg := "expected true") -> void:
	if not cond:
		failures.append(msg)


func assert_eq(actual, expected, msg := "") -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		failures.append("%s expected <%s> but got <%s>" % [msg, expected, actual])


func assert_almost_eq(actual: float, expected: float, eps := 0.0001, msg := "") -> void:
	if absf(actual - expected) > eps:
		failures.append("%s expected ~<%s> but got <%s>" % [msg, expected, actual])


# --- helpers -----------------------------------------------------------------

## Creates a ChuckVMManager wired to a playing AudioStreamGenerator, which is
## what drives the VM forward (the VM only renders when the player is playing).
func make_vm() -> ChuckVMManager:
	var player := AudioStreamPlayer.new()
	player.stream = AudioStreamGenerator.new()
	add_child(player)
	var vm := ChuckVMManager.new()
	vm.set_audio_stream_player(player)
	add_child(vm)
	player.play()
	_players.append(player)
	return vm


## Waits until `cond` returns true. Returns false on timeout.
func wait_until(cond: Callable, timeout_sec := 5.0) -> bool:
	var waited := 0.0
	while not cond.call():
		if waited >= timeout_sec:
			return false
		await tree.create_timer(0.02).timeout
		waited += 0.02
	return true
