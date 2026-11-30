class_name HealthBar
extends ProgressBar

@onready var timer: Timer = $Timer
@onready var damage_bar: ProgressBar = $DamageBar

var health: int = 0 : set = _set_health


func _set_health(new_health: int) -> void:
	var prev_health = health

	health = clampi(new_health, 0, int(max_value))
	value = health

	if health < prev_health:
		timer.start()
	else:
		damage_bar.value = health


func init_health(current_health: int, maximum_health: int) -> void:
	max_value = maximum_health
	damage_bar.max_value = maximum_health
	health = current_health
	damage_bar.value = health
	timer.stop()

func _on_timer_timeout() -> void:
	damage_bar.value = health
