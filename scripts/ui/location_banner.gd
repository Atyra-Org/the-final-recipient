class_name LocationBanner
extends CanvasLayer

@export var location_title: String = "RUINED CASTLE"
@export var location_subtitle: String = ""
@export var auto_play_on_ready: bool = true
@export_range(0.0, 2.0, 0.05) var initial_delay: float = 0.35
@export_range(0.1, 3.0, 0.05) var fade_in_duration: float = 0.8
@export_range(0.5, 5.0, 0.1) var hold_duration: float = 2.0
@export_range(0.1, 3.0, 0.05) var fade_out_duration: float = 1.0

@onready var text_container: VBoxContainer = $TextContainer
@onready var title_label: Label = $TextContainer/TitleLabel
@onready var subtitle_label: Label = $TextContainer/SubtitleLabel

var _active_tween: Tween

func _ready() -> void:
	text_container.modulate.a = 0.0
	if auto_play_on_ready:
		show_banner(location_title, location_subtitle)

func show_banner(title: String, subtitle: String = "") -> void:
	title_label.text = title
	subtitle_label.text = subtitle
	subtitle_label.visible = not subtitle.is_empty()
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	text_container.modulate.a = 0.0
	var base_y: float = text_container.position.y
	text_container.position.y = base_y + 8.0
	_active_tween = create_tween()
	if initial_delay > 0.0:
		_active_tween.tween_interval(initial_delay)
	_active_tween.set_parallel(true)
	_active_tween.tween_property(text_container, "modulate:a", 1.0, fade_in_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(text_container, "position:y", base_y, fade_in_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_active_tween.set_parallel(false)
	_active_tween.tween_interval(hold_duration)
	_active_tween.tween_property(text_container, "modulate:a", 0.0, fade_out_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
