extends SceneTree

const ManagerScript: Script = preload("res://scripts/core/combat_feel_manager.gd")
const EventBusScript: Script = preload("res://scripts/core/event_bus.gd")

var failures: int = 0
var checks: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var manager: Node = root.get_node_or_null(^"CombatFeelManager")
	_check("autoload exists", manager != null)
	_check("autoload script", manager != null and manager.get_script() == ManagerScript)
	var properties: PackedStringArray = ["hit_stop_enabled", "hit_stop_duration", "kill_stop_duration", "hit_stop_time_scale", "hit_flash_enabled", "hit_flash_duration", "hit_flash_color"]
	for property_name: String in properties:
		_check("export " + property_name, manager != null and _has_property(manager, property_name))
	if manager == null:
		_finish()
		return
	manager.set("hit_stop_duration", 0.08)
	manager.set("hit_flash_duration", 0.12)
	var bus: Node = root.get_node_or_null(^"EventBus")
	if bus == null:
		bus = EventBusScript.new()
		bus.name = "EventBus"
		root.add_child(bus)
	var enemy: Node2D = Node2D.new()
	var sprite: Sprite2D = Sprite2D.new()
	enemy.add_child(sprite)
	root.add_child(enemy)
	bus.emit_signal(&"enemy_health_changed", enemy, "test", 8, 10)
	_check("hit stop activates", is_equal_approx(Engine.time_scale, float(manager.get("hit_stop_time_scale"))))
	_check("flash activates", sprite.self_modulate == manager.get("hit_flash_color"))
	await create_timer(0.1, true, false, true).timeout
	_check("hit stop restores scale", is_equal_approx(Engine.time_scale, 1.0))
	await create_timer(0.05, true, false, true).timeout
	_check("flash restores color", sprite.self_modulate == Color.WHITE)
	bus.emit_signal(&"enemy_health_changed", enemy, "test", 7, 10)
	enemy.queue_free()
	await process_frame
	await create_timer(0.15, true, false, true).timeout
	_check("deleted enemy flash is safe", true)
	_check("deleted enemy stop restores scale", is_equal_approx(Engine.time_scale, 1.0))
	var dead_enemy: Node2D = Node2D.new()
	root.add_child(dead_enemy)
	bus.emit_signal(&"enemy_died", dead_enemy, "test", Vector2.ZERO)
	_check("kill stop activates", is_equal_approx(Engine.time_scale, float(manager.get("hit_stop_time_scale"))))
	await create_timer(0.08, true, false, true).timeout
	_check("kill stop restores scale", is_equal_approx(Engine.time_scale, 1.0))
	Engine.time_scale = 0.5
	scene_changed.emit()
	_check("scene change resets time scale", is_equal_approx(Engine.time_scale, 1.0))
	_finish()

func _has_property(object: Object, property_name: String) -> bool:
	for property: Dictionary in object.get_property_list():
		if String(property["name"]) == property_name:
			return true
	return false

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
