extends Node

const BGM_MENU: String = "res://assets/audio/sfx/backsound/main-menu-backsound.mp3"
const BGM_GAME: String = "res://assets/audio/sfx/backsound/in-game-backsound.mp3"
const UI_HOVER: String = "res://assets/audio/sfx/ui/ui-hover-and-focus.ogg"
const UI_CLICK: String = "res://assets/audio/sfx/ui/ui-click.ogg"
const ENEMY_DIR: String = "res://assets/audio/sfx/enemy/"
const RANDOM_SOUNDS: Dictionary = {
	&"attack": ["enemy-attack-1.wav", "enemy-attack-2.wav", "enemy-attack-3.wav"],
	&"hurt": ["enemy-hurt-1.wav", "enemy-hurt-2.wav", "enemy-hurt-3.wav"],
	&"died": ["enemy-died-1.ogg", "enemy-died-2.ogg", "enemy-died-3.ogg"],
	&"run": ["enemy-run-1.wav", "enemy-run-2.wav", "enemy-run-3.wav", "enemy-run-4.wav", "enemy-run-5.wav"]
}
const STATE_NAMES: Dictionary = {0: &"idle", 1: &"wander", 2: &"chase", 4: &"attack", 5: &"hurt", 6: &"died"}

@export_group("Backsound")
@export_range(-40.0, 6.0, 0.5, "suffix:dB") var main_menu_bgm_volume_db: float = -4.0:
	set(value):
		main_menu_bgm_volume_db = value
		_apply_bgm_volume()
@export_range(-40.0, 6.0, 0.5, "suffix:dB") var in_game_bgm_volume_db: float = -12.0:
	set(value):
		in_game_bgm_volume_db = value
		_apply_bgm_volume()

@export_group("UI SFX")
@export_range(-40.0, 6.0, 0.5, "suffix:dB") var ui_sfx_volume_db: float = 0.0:
	set(value):
		ui_sfx_volume_db = value
		_apply_sfx_volume(UI_HOVER, value)
		_apply_sfx_volume(UI_CLICK, value)

@export_group("Enemy SFX")
@export_range(-40.0, 6.0, 0.5, "suffix:dB") var enemy_attack_volume_db: float = 0.0:
	set(value):
		enemy_attack_volume_db = value
		_apply_random_sfx_volume(&"attack", value)
@export_range(-40.0, 6.0, 0.5, "suffix:dB") var enemy_hurt_volume_db: float = 0.0:
	set(value):
		enemy_hurt_volume_db = value
		_apply_random_sfx_volume(&"hurt", value)
@export_range(-40.0, 6.0, 0.5, "suffix:dB") var enemy_died_volume_db: float = 0.0:
	set(value):
		enemy_died_volume_db = value
		_apply_random_sfx_volume(&"died", value)
@export_range(-40.0, 6.0, 0.5, "suffix:dB") var enemy_chase_volume_db: float = -2.0:
	set(value):
		enemy_chase_volume_db = value
		_apply_sfx_volume(ENEMY_DIR + "enemy-chase.ogg", value)
@export_range(-40.0, 6.0, 0.5, "suffix:dB") var enemy_boss_chase_volume_db: float = 0.0:
	set(value):
		enemy_boss_chase_volume_db = value
		_apply_sfx_volume(ENEMY_DIR + "enemy-boss-chase.ogg", value)
@export_range(-40.0, 6.0, 0.5, "suffix:dB") var enemy_run_volume_db: float = -6.0:
	set(value):
		enemy_run_volume_db = value
		_apply_random_sfx_volume(&"run", value)
@export_range(-40.0, 6.0, 0.5, "suffix:dB") var enemy_wandering_volume_db: float = -6.0:
	set(value):
		enemy_wandering_volume_db = value
		_apply_sfx_volume(ENEMY_DIR + "enemy-wandering.wav", value)

var bgm_player: AudioStreamPlayer
var sfx_players: Array[AudioStreamPlayer] = []
var streams: Dictionary = {}
var tracked_states: Dictionary = {}
var _stream_index: int = 0
var _poll_timer: float = 0.0
var _wander_timer: float = 0.0

func _apply_sfx_volume(path: String, volume_db: float) -> void:
	_apply_stream_volume(path, volume_db)

func _apply_random_sfx_volume(sound: StringName, volume_db: float) -> void:
	for filename: String in RANDOM_SOUNDS.get(sound, []):
		_apply_stream_volume(ENEMY_DIR + filename, volume_db)

func _apply_stream_volume(path: String, volume_db: float) -> void:
	var stream: AudioStream = streams.get(path) as AudioStream
	if stream == null:
		return
	for player: AudioStreamPlayer in sfx_players:
		if player.playing and player.stream == stream:
			player.volume_db = volume_db

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_streams()
	bgm_player = AudioStreamPlayer.new()
	bgm_player.process_mode = Node.PROCESS_MODE_ALWAYS
	bgm_player.bus = &"Master"
	add_child(bgm_player)
	for _index: int in 12:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(player)
		sfx_players.append(player)
	var tree: SceneTree = get_tree()
	if not tree.node_added.is_connected(_on_node_added):
		tree.node_added.connect(_on_node_added)
	if not tree.scene_changed.is_connected(_on_scene_changed):
		tree.scene_changed.connect(_on_scene_changed)
	var bus: Node = tree.root.get_node_or_null(^"EventBus")
	if bus != null:
		if bus.has_signal(&"enemy_health_changed"):
			bus.connect(&"enemy_health_changed", _on_enemy_health_changed)
		if bus.has_signal(&"enemy_died"):
			bus.connect(&"enemy_died", _on_enemy_died)
		if bus.has_signal(&"enemy_spawned"):
			bus.connect(&"enemy_spawned", _on_enemy_spawned)
	_attach_ui_buttons_recursive(tree.root)
	_update_bgm()

func _load_streams() -> void:

	var paths: Array[String] = [BGM_MENU, BGM_GAME, UI_HOVER, UI_CLICK]
	for sound_list: Array in RANDOM_SOUNDS.values():
		for filename: String in sound_list:
			paths.append(ENEMY_DIR + filename)
	paths.append(ENEMY_DIR + "enemy-chase.ogg")
	paths.append(ENEMY_DIR + "enemy-boss-chase.ogg")
	paths.append(ENEMY_DIR + "enemy-wandering.wav")
	for path: String in paths:
		var stream: AudioStream = load(path) as AudioStream
		if path == BGM_MENU or path == BGM_GAME:
			var mp3_stream: AudioStreamMP3 = stream as AudioStreamMP3
			if mp3_stream != null:
				mp3_stream.loop = true
		streams[path] = stream

func _process(delta: float) -> void:
	_poll_timer -= delta
	_wander_timer -= delta
	_update_bgm()
	if _poll_timer <= 0.0:
		_poll_timer = 0.1
		_poll_enemies()
	if _wander_timer <= 0.0:
		_wander_timer = randf_range(3.0, 6.0)
		for enemy: Node in get_tree().get_nodes_in_group(&"enemy"):
			if not enemy.is_in_group(&"boss") and _get_enemy_state(enemy) == 1:
				_play(ENEMY_DIR + "enemy-wandering.wav", enemy_wandering_volume_db)
				break

func _attach_ui_buttons_recursive(node: Node) -> void:
	_on_node_added(node)
	for child: Node in node.get_children():
		_attach_ui_buttons_recursive(child)

func _update_bgm() -> void:
	var scene: Node = get_tree().current_scene
	if scene == null:
		return
	var is_menu: bool = scene.name.to_lower().contains("menu")
	var path: String = BGM_MENU if is_menu else BGM_GAME
	if bgm_player.stream == streams.get(path) and bgm_player.playing:
		_apply_bgm_volume()
		return
	bgm_player.stream = streams.get(path) as AudioStream
	_apply_bgm_volume()
	if bgm_player.stream != null:
		bgm_player.play()

func _apply_bgm_volume() -> void:
	if not is_instance_valid(bgm_player):
		return
	var scene: Node = get_tree().current_scene
	var is_menu: bool = scene != null and scene.name.to_lower().contains("menu")
	bgm_player.volume_db = main_menu_bgm_volume_db if is_menu else in_game_bgm_volume_db

func _on_scene_changed(_scene: Node) -> void:
	_attach_ui_buttons_recursive(get_tree().root)
	_update_bgm()

func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		var button: BaseButton = node as BaseButton
		var button_ref: WeakRef = weakref(button)
		var hover_callable: Callable = _on_button_hover.bind(button_ref)
		if not button.mouse_entered.is_connected(hover_callable):
			button.mouse_entered.connect(hover_callable)
		if not button.focus_entered.is_connected(hover_callable):
			button.focus_entered.connect(hover_callable)
		if not button.pressed.is_connected(_on_button_pressed):
			button.pressed.connect(_on_button_pressed)
	_track_enemy(node)

func _on_button_hover(button_ref: WeakRef) -> void:
	var button: BaseButton = button_ref.get_ref() as BaseButton
	if is_instance_valid(button) and not button.disabled:
		_play(UI_HOVER, ui_sfx_volume_db)

func _on_button_pressed() -> void:
	_play(UI_CLICK, ui_sfx_volume_db)

func _track_enemy(node: Node) -> void:
	if not node.is_in_group(&"enemy") and not node.is_in_group(&"boss"):
		return
	var id: int = node.get_instance_id()
	if tracked_states.has(id):
		return
	tracked_states[id] = {"state": _get_enemy_state(node), "run": 0.0, "boss_alerted": false}
	if node.is_in_group(&"boss"):
		if node.has_signal(&"arena_state_changed"):
			node.connect(&"arena_state_changed", _on_boss_arena_changed.bind(weakref(node)))
		if node.has_signal(&"died"):
			node.connect(&"died", _on_boss_died.bind(weakref(node)))
	elif node.has_signal(&"died"):
		node.connect(&"died", _on_local_enemy_died.bind(weakref(node)))

func _poll_enemies() -> void:
	for enemy: Node in get_tree().get_nodes_in_group(&"enemy"):
		_track_enemy(enemy)
		var id: int = enemy.get_instance_id()
		var state_data: Dictionary = tracked_states.get(id, {})
		var state: int = _get_enemy_state(enemy)
		var previous: int = int(state_data.get("state", state))
		if enemy.is_in_group(&"boss") and bool(enemy.get("arena_active")) and not bool(state_data.get("boss_alerted", false)):
			_play(ENEMY_DIR + "enemy-boss-chase.ogg", enemy_boss_chase_volume_db)
			state_data["boss_alerted"] = true
		if state != previous:
			if state == 4:
				_play_random(&"attack", enemy_attack_volume_db)
			elif state == 2 and previous != 2:
				if enemy.is_in_group(&"boss"):
					_play(ENEMY_DIR + "enemy-boss-chase.ogg", enemy_boss_chase_volume_db)
				else:
					_play(ENEMY_DIR + "enemy-chase.ogg", enemy_chase_volume_db)
			elif state == 5:
				_play_random(&"hurt", enemy_hurt_volume_db)
			state_data["state"] = state
		if state == 2 and not enemy.is_in_group(&"boss"):
			var run_timer: float = float(state_data.get("run", 0.0)) - 0.1
			if run_timer <= 0.0:
				_play_random(&"run", enemy_run_volume_db)
				run_timer = randf_range(0.28, 0.35)
			state_data["run"] = run_timer
		tracked_states[id] = state_data

func _on_enemy_spawned(enemy: Node2D, _enemy_id: String) -> void:
	_track_enemy(enemy)

func _on_enemy_health_changed(enemy: Node2D, _enemy_id: String, _current_health: int, _max_health: int) -> void:
	_track_enemy(enemy)
	_play_random(&"hurt", enemy_hurt_volume_db)

func _on_enemy_died(enemy: Node2D, _enemy_id: String, _position: Vector2) -> void:
	_track_enemy(enemy)
	_play_random(&"died", enemy_died_volume_db)

func _on_local_enemy_died(enemy_ref: WeakRef) -> void:
	if enemy_ref.get_ref() != null:
		_play_random(&"died", enemy_died_volume_db)

func _on_boss_died(enemy_ref: WeakRef) -> void:
	if enemy_ref.get_ref() != null:
		_play_random(&"died", enemy_died_volume_db)

func _on_boss_arena_changed(active: bool, boss_ref: WeakRef) -> void:
	var boss: Node = boss_ref.get_ref() as Node
	if boss == null:
		return
	var state_data: Dictionary = tracked_states.get(boss.get_instance_id(), {})
	state_data["boss_alerted"] = active
	tracked_states[boss.get_instance_id()] = state_data
	if active:
		_play(ENEMY_DIR + "enemy-boss-chase.ogg", enemy_boss_chase_volume_db)

func _get_enemy_state(enemy: Node) -> int:
	var value: Variant = enemy.get("current_state")
	return value as int if typeof(value) == TYPE_INT else -1

func _play_random(sound: StringName, volume_db: float) -> void:
	var choices: Array = RANDOM_SOUNDS.get(sound, [])
	if not choices.is_empty():
		_play(ENEMY_DIR + String(choices.pick_random()), volume_db)

func _play(path: String, volume_db: float) -> void:
	var stream: AudioStream = streams.get(path) as AudioStream
	if stream == null or sfx_players.is_empty():
		return
	var player: AudioStreamPlayer = sfx_players[_stream_index]
	_stream_index = (_stream_index + 1) % sfx_players.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = randf_range(0.95, 1.05)
	player.play()
