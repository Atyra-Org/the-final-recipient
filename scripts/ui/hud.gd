extends CanvasLayer

@onready var health_bar: HealthBar = $HealthBar
@onready var mana_bar: ManaBar = $ManaBar

var player: Node

func _ready() -> void:
	player = _find_player(get_parent())
	if player == null:
		push_error("HUD: player node not found in map scene.")
		return
	if not player.has_signal(&"health_changed") or not player.has_signal(&"mana_changed"):
		push_error("HUD: player resource change signals are missing.")
		return
	player.health_changed.connect(_on_player_health_changed)
	player.mana_changed.connect(_on_player_mana_changed)
	_on_player_health_changed(int(player.get("health")), int(player.get("max_health")))
	_on_player_mana_changed(int(player.get("mana")), int(player.get("max_mana")))

func _find_player(node: Node) -> Node:
	if node.is_in_group(&"player"):
		return node
	for child: Node in node.get_children():
		var found: Node = _find_player(child)
		if found != null:
			return found
	return null

func _on_player_health_changed(current_health: int, max_health: int) -> void:
	health_bar.init_health(current_health, max_health)

func _on_player_mana_changed(current_mana: int, max_mana: int) -> void:
	mana_bar.max_value = max_mana
	mana_bar.mana = current_mana
