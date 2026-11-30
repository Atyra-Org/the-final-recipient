extends SceneTree

var failures: int = 0
var checks: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var map_scene: PackedScene = load("res://scenes/map/Kastil.tscn")
	var map: Node = map_scene.instantiate()
	root.add_child(map)
	await process_frame
	var player: Node = _find_player(map)
	var health_bar: ProgressBar = map.get_node("CanvasLayer/HealthBar") as ProgressBar
	var mana_bar: ProgressBar = map.get_node("CanvasLayer/ManaBar") as ProgressBar
	_check("player found", player != null)
	_check("HUD connected to health", player != null and player.is_connected(&"health_changed", Callable(map.get_node("CanvasLayer"), "_on_player_health_changed")))
	_check("HUD connected to mana", player != null and player.is_connected(&"mana_changed", Callable(map.get_node("CanvasLayer"), "_on_player_mana_changed")))
	if player == null:
		_finish()
		return
	_check("initial health bar value", is_equal_approx(health_bar.value, float(player.get("health"))))
	_check("initial mana bar value", is_equal_approx(mana_bar.value, float(player.get("mana"))))
	player.call("use_mana", 50)
	_check("mana bar decreases after use", is_equal_approx(mana_bar.value, float(player.get("mana"))))
	_check("mana resource decreases", int(player.get("mana")) == int(player.get("max_mana")) - 50)
	player.call("take_damage", 10, Vector2.ZERO)
	_check("health bar decreases after damage", is_equal_approx(health_bar.value, float(player.get("health"))))
	_check("health resource decreases", int(player.get("health")) == int(player.get("max_health")) - 10)
	await create_timer(0.5).timeout
	var damage_bar: ProgressBar = health_bar.get_node("DamageBar") as ProgressBar
	_check("health damage bar settles after timer", is_equal_approx(damage_bar.value, health_bar.value))
	_finish()

func _find_player(node: Node) -> Node:
	if node.is_in_group(&"player"):
		return node
	for child: Node in node.get_children():
		var found: Node = _find_player(child)
		if found != null:
			return found
	return null

func _check(label: String, condition: bool) -> void:
	checks += 1
	if condition:
		print("PASS: " + label)
	else:
		failures += 1
		push_error("FAIL: " + label)

func _finish() -> void:
	print("RESULT: %d/%d passed" % [checks - failures, checks])
	quit(0 if failures == 0 else 1)
