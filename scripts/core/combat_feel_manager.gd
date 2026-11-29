extends Node

@export_group("Hit Stop")
@export var hit_stop_enabled: bool = true
@export_range(0.0, 0.2, 0.005, "suffix:s") var hit_stop_duration: float = 0.035
@export_range(0.0, 0.25, 0.005, "suffix:s") var kill_stop_duration: float = 0.06
@export_range(0.0, 0.2, 0.01) var hit_stop_time_scale: float = 0.05
@export_group("Enemy Hit Flash")
@export var hit_flash_enabled: bool = true
@export_range(0.02, 0.3, 0.01, "suffix:s") var hit_flash_duration: float = 0.09
@export var hit_flash_color: Color = Color(3.0, 3.0, 3.0, 1.0)

var _stop_generation: int = 0
var _known_health: Dictionary[int, int] = {}

func _ready() -> void:
	var event_bus: Node = get_tree().root.get_node_or_null(^"EventBus")
	if event_bus != null:
		event_bus.connect(&"enemy_health_changed", _on_enemy_health_changed)
		event_bus.connect(&"enemy_died", _on_enemy_died)
	get_tree().scene_changed.connect(_on_scene_changed)

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	_stop_generation += 1

func _on_scene_changed(_scene: Node) -> void:
	Engine.time_scale = 1.0
	_stop_generation += 1

func _on_enemy_health_changed(enemy: Node2D, _enemy_id: String, current_health: int, max_health: int) -> void:
	if not is_instance_valid(enemy):
		return
	var instance_id: int = enemy.get_instance_id()
	var previous_health: int = _known_health.get(instance_id, max_health)
	_known_health[instance_id] = current_health
	if current_health < previous_health:
		if hit_stop_enabled:
			_start_hit_stop(hit_stop_duration)
		if hit_flash_enabled:
			_start_hit_flash(enemy)

func _on_enemy_died(_enemy: Node2D, _enemy_id: String, _death_position: Vector2) -> void:
	if hit_stop_enabled:
		_start_hit_stop(kill_stop_duration)

func _start_hit_stop(duration: float) -> void:
	if duration <= 0.0:
		return
	_stop_generation += 1
	var generation: int = _stop_generation
	Engine.time_scale = hit_stop_time_scale
	await get_tree().create_timer(duration, true, false, true).timeout
	if generation == _stop_generation and is_inside_tree():
		Engine.time_scale = 1.0

func _start_hit_flash(enemy: Node2D) -> void:
	if not is_instance_valid(enemy):
		return
	var sprite: CanvasItem = _find_visual(enemy)
	if sprite == null:
		return
	var original: Color = sprite.self_modulate
	sprite.self_modulate = hit_flash_color
	_restore_hit_flash(sprite, original)

func _find_visual(enemy: Node) -> CanvasItem:
	if enemy is AnimatedSprite2D:
		return enemy as AnimatedSprite2D
	if enemy is Sprite2D:
		return enemy as Sprite2D
	for child: Node in enemy.get_children():
		var visual: CanvasItem = _find_visual(child)
		if visual != null:
			return visual
	return null

func _restore_hit_flash(sprite: CanvasItem, original: Color) -> void:
	await get_tree().create_timer(hit_flash_duration, true, false, true).timeout
	if is_instance_valid(sprite):
		sprite.self_modulate = original
