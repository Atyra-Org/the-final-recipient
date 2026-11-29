extends SceneTree

const AUDIO_PATHS: Array[String] = [
	"res://assets/audio/sfx/backsound/main-menu-backsound.mp3",
	"res://assets/audio/sfx/backsound/in-game-backsound.mp3",
	"res://assets/audio/sfx/ui/ui-hover-and-focus.ogg",
	"res://assets/audio/sfx/ui/ui-click.ogg",
	"res://assets/audio/sfx/enemy/enemy-attack-1.wav",
	"res://assets/audio/sfx/enemy/enemy-attack-2.wav",
	"res://assets/audio/sfx/enemy/enemy-attack-3.wav",
	"res://assets/audio/sfx/enemy/enemy-hurt-1.wav",
	"res://assets/audio/sfx/enemy/enemy-hurt-2.wav",
	"res://assets/audio/sfx/enemy/enemy-hurt-3.wav",
	"res://assets/audio/sfx/enemy/enemy-died-1.ogg",
	"res://assets/audio/sfx/enemy/enemy-died-2.ogg",
	"res://assets/audio/sfx/enemy/enemy-died-3.ogg",
	"res://assets/audio/sfx/enemy/enemy-run-1.wav",
	"res://assets/audio/sfx/enemy/enemy-run-2.wav",
	"res://assets/audio/sfx/enemy/enemy-run-3.wav",
	"res://assets/audio/sfx/enemy/enemy-run-4.wav",
	"res://assets/audio/sfx/enemy/enemy-run-5.wav",
	"res://assets/audio/sfx/enemy/enemy-chase.ogg",
	"res://assets/audio/sfx/enemy/enemy-boss-chase.ogg",
	"res://assets/audio/sfx/enemy/enemy-wandering.wav"
]
const VOLUME_DEFAULTS: Dictionary = {
	"main_menu_bgm_volume_db": -4.0,
	"in_game_bgm_volume_db": -12.0,
	"ui_sfx_volume_db": 0.0,
	"enemy_attack_volume_db": 0.0,
	"enemy_hurt_volume_db": 0.0,
	"enemy_died_volume_db": 0.0,
	"enemy_chase_volume_db": -2.0,
	"enemy_boss_chase_volume_db": 0.0,
	"enemy_run_volume_db": -6.0,
	"enemy_wandering_volume_db": -6.0
}

var _failed: int = 0
var _checks: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var bus_script: Script = load("res://scripts/core/event_bus.gd") as Script
	var bus: Node = bus_script.new() as Node
	bus.name = "EventBus"
	root.add_child(bus)
	var manager_scene: PackedScene = load("res://scenes/core/audio_manager.tscn") as PackedScene
	var manager: Node = manager_scene.instantiate()
	root.add_child(manager)
	var streams: Dictionary = manager.get("streams") as Dictionary
	_check("AudioManager scene instantiated", manager.scene_file_path == "res://scenes/core/audio_manager.tscn")
	for property: String in VOLUME_DEFAULTS:
		_check("default " + property, is_equal_approx(manager.get(property), VOLUME_DEFAULTS[property]))
	_check("all 21 streams loaded", streams.size() == AUDIO_PATHS.size())
	for path: String in AUDIO_PATHS:
		_check("stream loads: " + path, streams.get(path) != null)
	var menu: Node = Node.new()
	menu.name = "MainMenu"
	root.add_child(menu)
	current_scene = menu
	manager.call("_update_bgm")
	var bgm: AudioStreamPlayer = manager.get("bgm_player") as AudioStreamPlayer
	_check("menu BGM and volume", _stream_path(bgm) == AUDIO_PATHS[0] and is_equal_approx(bgm.volume_db, -4.0))
	manager.set("main_menu_bgm_volume_db", -8.0)
	_check("runtime BGM setter", is_equal_approx(bgm.volume_db, -8.0))
	manager.set("main_menu_bgm_volume_db", -4.0)
	var old_ui: Control = Control.new()
	var old_button: Button = Button.new()
	old_ui.add_child(old_button)
	root.add_child(old_ui)
	var players: Array = manager.get("sfx_players") as Array
	var index: int = int(manager.get("_stream_index"))
	old_button.mouse_entered.emit()
	var hover: AudioStreamPlayer = players[index] as AudioStreamPlayer
	_check("pre-existing recursive hover", _stream_path(hover) == AUDIO_PATHS[2] and is_equal_approx(hover.volume_db, 0.0))
	old_button.pressed.emit()
	index = (int(manager.get("_stream_index")) - 1 + players.size()) % players.size()
	var click: AudioStreamPlayer = players[index] as AudioStreamPlayer
	_check("pre-existing recursive click", _stream_path(click) == AUDIO_PATHS[3] and is_equal_approx(click.volume_db, 0.0))
	root.remove_child(old_ui)
	old_ui.free()
	root.remove_child(menu)
	menu.free()
	var game: Node = Node.new()
	game.name = "GameplayProbe"
	root.add_child(game)
	current_scene = game
	manager.call("_update_bgm")
	_check("gameplay BGM and volume", _stream_path(bgm) == AUDIO_PATHS[1] and is_equal_approx(bgm.volume_db, -12.0))
	var button: Button = Button.new()
	game.add_child(button)
	await process_frame
	var before: int = _playing_count(manager)
	button.mouse_entered.emit()
	_check("new button hover", _playing_count(manager) > before)
	before = _playing_count(manager)
	button.focus_entered.emit()
	_check("new button focus", _playing_count(manager) > before)
	before = _playing_count(manager)
	button.pressed.emit()
	_check("new button pressed", _playing_count(manager) > before)
	var enemy: Node2D = Node2D.new()
	enemy.add_to_group(&"enemy")
	game.add_child(enemy)
	before = _playing_count(manager)
	manager.call("_on_enemy_health_changed", enemy, "probe", 5, 10)
	_check("enemy health handler plays hurt", _playing_count(manager) > before)
	before = _playing_count(manager)
	manager.call("_on_enemy_died", enemy, "probe", Vector2.ZERO)
	_check("enemy died handler plays death", _playing_count(manager) > before)
	root.remove_child(game)
	game.free()
	root.remove_child(manager)
	manager.free()
	root.remove_child(bus)
	bus.free()
	_finish()

func _stream_path(player: AudioStreamPlayer) -> String:
	if player == null or player.stream == null:
		return ""
	return player.stream.resource_path

func _playing_count(manager: Node) -> int:
	var count: int = 0
	var players: Array = manager.get("sfx_players") as Array
	for player: AudioStreamPlayer in players:
		if player.playing:
			count += 1
	return count

func _check(label: String, condition: bool) -> void:
	_checks += 1
	if condition:
		print("PASS ", label)
	else:
		_failed += 1
		printerr("FAIL ", label)

func _finish() -> void:
	print("RESULT ", _checks - _failed, "/", _checks, " passed; ", _failed, " failed")
	quit(0 if _failed == 0 else 1)
