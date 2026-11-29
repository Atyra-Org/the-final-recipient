extends SceneTree

const AUDIO_SCRIPT: Script = preload("res://scripts/core/audio_manager.gd")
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

var _failed: int = 0
var _checks: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var manager: Node = root.get_node_or_null(^"AudioManager")
	_check("AudioManager autoload exists", manager != null)
	if manager == null:
		_finish()
		return
	var loaded: Dictionary = manager.get("streams") as Dictionary
	_check("all 21 mapped streams loaded", loaded.size() == AUDIO_PATHS.size())
	for path: String in AUDIO_PATHS:
		_check("stream loads: " + path, loaded.get(path) != null)
	var menu_scene: Node = Node.new()
	menu_scene.name = "MainMenu"
	root.add_child(menu_scene)
	current_scene = menu_scene
	manager.call("_update_bgm")
	_check("menu BGM selected", _stream_path(manager.get("bgm_player") as AudioStreamPlayer) == AUDIO_PATHS[0])
	var game_scene: Node = Node.new()
	game_scene.name = "GameplayProbe"
	root.add_child(game_scene)
	current_scene = game_scene
	manager.call("_update_bgm")
	_check("gameplay BGM selected", _stream_path(manager.get("bgm_player") as AudioStreamPlayer) == AUDIO_PATHS[1])
	var button: Button = Button.new()
	game_scene.add_child(button)
	await process_frame
	var before: int = _playing_count(manager)
	button.mouse_entered.emit()
	_check("hover event plays UI SFX", _playing_count(manager) > before)
	before = _playing_count(manager)
	button.focus_entered.emit()
	_check("focus event plays UI SFX", _playing_count(manager) > before)
	before = _playing_count(manager)
	button.pressed.emit()
	_check("pressed event plays UI SFX", _playing_count(manager) > before)
	var bus: Node = root.get_node_or_null(^"EventBus")
	_check("EventBus autoload exists", bus != null)
	if bus != null:
		var enemy: Node2D = Node2D.new()
		enemy.add_to_group(&"enemy")
		game_scene.add_child(enemy)
		before = _playing_count(manager)
		bus.emit_signal(&"enemy_health_changed", enemy, "probe", 5, 10)
		_check("enemy health signal plays hurt", _playing_count(manager) > before)
		before = _playing_count(manager)
		bus.emit_signal(&"enemy_died", enemy, "probe", Vector2.ZERO)
		_check("enemy died signal plays death", _playing_count(manager) > before)
		game_scene.remove_child(enemy)
		enemy.free()
	root.remove_child(game_scene)
	game_scene.free()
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
