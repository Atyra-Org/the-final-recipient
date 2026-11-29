extends Control

const WORLD_SCENE = "res://scenes/map/Kastil.tscn"

const TUTORIAL_PAGES = [
	{
		"title": "MOVEMENT",
		"description": "Learn how to move your character and avoid enemy attacks.",
		"content": "movement"
	},
	{
		"title": "BASIC ATTACK",
		"description": "Fight enemies using your basic attack.",
		"content": "attack"
	},
	{
		"title": "MAGIC BOOK",
		"description": "Open your magic book to access your magical abilities.",
		"content": "book"
	},
	{
		"title": "MAGICAL SKILLS",
		"description": "Learn about the magical abilities you can use during combat.",
		"content": "skills"
	}
]

const TOTAL_PAGES = 4

var current_page = 0


@onready var title: Label = $Background/CenterContainer/TutorialPanel/MainLayout/Header/Title
@onready var page_indicator: Label = $Background/CenterContainer/TutorialPanel/MainLayout/Header/PageIndicator
@onready var description: Label = $Background/CenterContainer/TutorialPanel/MainLayout/Description
@onready var normal_content: VBoxContainer = $Background/CenterContainer/TutorialPanel/MainLayout/Content/NormalContent
@onready var skill_contents: HBoxContainer = $Background/CenterContainer/TutorialPanel/MainLayout/Content/SkillContent
@onready var movement_controls: VBoxContainer = $Background/CenterContainer/TutorialPanel/MainLayout/Content/NormalContent/MovementControls
@onready var attack_controls: VBoxContainer = $Background/CenterContainer/TutorialPanel/MainLayout/Content/NormalContent/AttackControls
@onready var book_controls: VBoxContainer = $Background/CenterContainer/TutorialPanel/MainLayout/Content/NormalContent/BookControls
@onready var skip_button: Button = $Background/CenterContainer/TutorialPanel/MainLayout/Footer/SkipButton
@onready var next_button: Button = $Background/CenterContainer/TutorialPanel/MainLayout/Footer/NextButton
@onready var back_button: Button = $Background/CenterContainer/TutorialPanel/MainLayout/Footer/BackButton

func _ready() -> void:
	print("Normal Content: ", normal_content)
	print("Skill Content: ", skill_contents)
	print("Movement Controls: ", movement_controls)
	print("Attack Controls: ", attack_controls)
	print("Book Controls: ", book_controls)

	skip_button.pressed.connect(_on_skip_pressed)
	back_button.pressed.connect(_on_back_pressed)
	next_button.pressed.connect(_on_next_pressed)

	update_page()

func update_page() -> void:
	var page = TUTORIAL_PAGES[current_page]

	# Update title and description.
	title.text = page["title"]
	description.text = page["description"]

	page_indicator.text = str(current_page + 1) + " / " + str(TOTAL_PAGES)

	movement_controls.visible = false
	attack_controls.visible = false
	book_controls.visible = false

	normal_content.visible = true
	skill_contents.visible = false

	match page["content"]:
		"movement":
			movement_controls.visible = true

		"attack":
			attack_controls.visible = true

		"book":
			book_controls.visible = true

		"skills":
			normal_content.visible = false
			skill_contents.visible = true

	back_button.disabled = current_page == 0

	if current_page == TOTAL_PAGES - 1:
		next_button.text = "START GAME"
	else:
		next_button.text = "NEXT"


func _on_next_pressed() -> void:
	if current_page < TOTAL_PAGES - 1:
		current_page += 1
		update_page()
	else:
		start_game()


func _on_back_pressed() -> void:
	if current_page > 0:
		current_page -= 1
		update_page()


func _on_skip_pressed() -> void:
	start_game()


func start_game() -> void:
	get_tree().change_scene_to_file(WORLD_SCENE)
