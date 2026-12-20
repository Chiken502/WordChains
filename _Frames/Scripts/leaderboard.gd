extends Control

var mode = "daily"


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	MusicManager.scene_loaded()
	
	if !GameManager.check_connection():
		GameManager.daily_mode = false
		GameManager.timed_mode = false
		
		$VBoxContainer/ScrollContainer/VBoxContainer2/HBoxContainer.show()
		
		# Connect Control Animations
		$VBoxContainer/Title.mouse_entered.connect(_on_control_mouse_entered.bind($VBoxContainer/Title))
		$VBoxContainer/Title.mouse_exited.connect(_on_control_mouse_exited.bind($VBoxContainer/Title))
		
		%Home.mouse_entered.connect(_on_control_mouse_entered.bind(%Home))
		%Home.mouse_exited.connect(_on_control_mouse_exited.bind($%Home))
		%Home.button_up.connect(_on_button_up.bind(%Home))
		%Home.button_down.connect(_on_button_down.bind($%Home))
		
		return
	
	# Connect Chedda Boards if not logged in already
	if !CheddaBoards.is_logged_in():
		CheddaBoards.login_anonymous()
		await CheddaBoards.login_success
	
	CheddaBoards.scoreboard_loaded.connect(_on_leaderboard)
	CheddaBoards.scoreboard_error.connect(func(error):print("score board error: " + str(error)))
	
	CheddaBoards.score_error.connect((func(error):print("score submit error: "+ str(error))))
	CheddaBoards.score_submitted.connect(
		(func(score, _streak):print("score submitted: " + str(score)))
	)
	
	# Show the correct UI, for wether you have a nickname yet or not
	if GameManager.nickname.strip_edges() == "" or CheddaBoards.get_nickname().strip_edges() == "":
		print("Nickname is \"" + CheddaBoards.get_nickname() + "\"")
		$VBoxContainer/VBoxContainer.show()
	else:
		if GameManager.daily_mode:
			var score = maxi(0, 36000 - GameManager.daily_time)
			CheddaBoards.submit_score_to_board("daily-puzzle-%s" % DictionaryManager.current_dict.to_lower(), score)
			mode = "daily"
			print("Submitting score")
		if GameManager.timed_mode:
			var score = GameManager.timed_mode_levels_completed
			CheddaBoards.submit_score_to_board("timed-mode", score)
			mode = "timed"
			print("Submitting Score")
		
		$VBoxContainer/VBoxContainer.hide()
		$VBoxContainer/ScrollContainer/VBoxContainer2/HBoxContainer.show()
		show_leaderboard()
		GameManager.daily_mode = false
		GameManager.timed_mode = false
	
	# Connect Control Animations
	$VBoxContainer/Title.mouse_entered.connect(_on_control_mouse_entered.bind($VBoxContainer/Title))
	$VBoxContainer/Title.mouse_exited.connect(_on_control_mouse_exited.bind($VBoxContainer/Title))
	
	%Home.mouse_entered.connect(_on_control_mouse_entered.bind(%Home))
	%Home.mouse_exited.connect(_on_control_mouse_exited.bind($%Home))
	%Home.button_up.connect(_on_button_up.bind(%Home))
	%Home.button_down.connect(_on_button_down.bind($%Home))


## Fetches the leaderboard
func show_leaderboard():
	print("REQUESTING LEADERBOARD")
	if mode == "daily":
		CheddaBoards.get_scoreboard("daily-puzzle-%s" % DictionaryManager.current_dict.to_lower())
	elif mode == "timed":
		CheddaBoards.get_scoreboard("timed-mode")
	else:
		print(">>>SOMETHING WENT WRONG HERE<<<")
		return
	print("GET_SCOREBOARD CALLED: " + mode)


## Leader board request received
func _on_leaderboard(_sb_id, _config, entries):
	print("LEADERBOARD RECEIVED")
	$VBoxContainer/ScrollContainer/VBoxContainer2/HBoxContainer.hide()
	for i in entries:
		print("ENTRY: ", i)

		var panel: Control = preload("res://_Components/leaderboard_panel.tscn").instantiate()
		$VBoxContainer/ScrollContainer/VBoxContainer2.add_child(panel)
		panel.mode = mode
		panel.rank = int(i["rank"])
		panel.nickname = i["nickname"]
		if mode == "daily":
			panel.time = 36000 - i["score"]
		else:
			panel.time = i["score"]

		panel.offset_transform_scale = Vector2(1.2, 1.2)
		var tween = get_tree().create_tween()
		tween \
				.tween_property(panel, "offset_transform_scale", Vector2.ONE, 0.5) \
				.set_ease(Tween.EASE_OUT) \
				.set_trans(Tween.TRANS_QUINT)
		await get_tree().create_timer(0.1).timeout


# Nickname button pressed
func _on_button_pressed() -> void:
	if $VBoxContainer/VBoxContainer/LineEdit.text.strip_edges() != "":
		GameManager.nickname = $VBoxContainer/VBoxContainer/LineEdit.text
		FileManager.save_game()

		print("WAITING FOR LOGIN")
		CheddaBoards.login_success.connect(_login_success)
		CheddaBoards.login_anonymous($VBoxContainer/VBoxContainer/LineEdit.text)


func _login_success(_nickname:String = ""):
	print("LOGIN FINISHED")

	CheddaBoards.score_submitted_to_board.connect(_score_submitted)

	if GameManager.daily_mode:
		var score = maxi(0, 36000 - GameManager.daily_time)
		CheddaBoards.submit_score_to_board("daily-puzzle-%s" % DictionaryManager.current_dict.to_lower(), score)
		mode = "daily"
		print("Submitting score")
	if GameManager.timed_mode:
		var score = GameManager.timed_mode_levels_completed
		CheddaBoards.submit_score_to_board("timed-mode", score)
		mode = "timed"
		print("Submitting Score")

	$VBoxContainer/VBoxContainer.hide()
	$VBoxContainer/ScrollContainer/VBoxContainer2/HBoxContainer.show()
	print("Waiting on score to submit")

func _score_submitted(scoreboard_id: String, _score: int, _streak: int):
		print("Score submitted signal recived. ID: ", scoreboard_id)
		show_leaderboard()
		GameManager.daily_mode = false
		GameManager.timed_mode = false


func _on_home_pressed() -> void:
	GameManager.back_to_menu()


# Animations
func _on_control_mouse_entered(control: Control) -> void:
	var tween = get_tree().create_tween()

	tween.tween_property(control, "offset_transform_scale", Vector2(1.1, 1.1), 0.1)


func _on_control_mouse_exited(control: Control) -> void:
	var tween = get_tree().create_tween()

	tween.tween_property(control, "offset_transform_scale", Vector2(1, 1), 0.1)


func _on_button_up(button: Button):
	if not button.disabled:
		var tween = get_tree().create_tween()

		tween.tween_property(button, "offset_transform_scale", Vector2(1.1, 1.1), 0.1)


func _on_button_down(button: Button):
	if not button.disabled:
		var tween = get_tree().create_tween()

		tween.tween_property(button, "offset_transform_scale", Vector2(0.8, 0.8), 0.1)


# Formats the line edit according rules in to
# https://docs.cheddaboards.com/api/errors#nickname-rejected
func _on_line_edit_text_changed(new_text: String) -> void:
	var lineedit = $VBoxContainer/VBoxContainer/LineEdit
	var filtered := ""

	for character in new_text:
		if character in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_":
			filtered += character

	if filtered != new_text:
		var cursor_position: int = lineedit.caret_column
		lineedit.text = filtered
		lineedit.caret_column = min(cursor_position - 1, filtered.length())
