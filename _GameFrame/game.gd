extends Control

## Notifies listener when a word is being changed
signal word_confirmed(letter_node, new_letter: String)
signal word_not_found(letter_node) ## Notifies listener when a word is not found in the dictionary
signal game_ready ## Notifies listener when the game has loaded everything and is ready

var starting_word: String ## The word the player starts with
var target_word: String ## The word the player is is trying to get to
var current_word: String ## Current word that puzzle is on

## Stores the letters needed for the solution in the order they will be used, ex: "GMI"
var solution = []
var solution_long := [] ## Stores solution in full words instead of just letters
var shuffled = [] ## Stores a shuffled version of solution

var undo_history: Array[String] = [] ## History of undos, stored by full words

var hints := 0:
	## Amount of hints the player has available
	set(value):
		hints = value
		GameManager.amt_of_hints = hints
		$Control/Bottom/HBoxContainer/Hint/Panel/Label.text = str(value)

var hint_word_letter: Label ## Current Word Letter that is highlighted due to a hint being used

var completed = false ## True if the level has been completed

var deffiniton_showing = false:
	set(value):
		deffiniton_showing = value
		$DictonaryPanel.visible = deffiniton_showing
var translation_requested := ""
var plural_requested := ""

var timed_mode_seconds = 30
var timed_mode_minutes = 1
var timed_mode_levels_completed = 0
var timed_mode_levels := []

# Letter Spawing
const MAX_SPAWN_WIDTH := 900.0
const SCREEN_MARGIN := 100.0
const MIN_LETTER_SPACING := 60.0
const ROW_SPACING := 100.0
const START_Y := -80.0


# Analytics
var level_start_time = 0.0 ## Time (msec) that the level was started
var hints_used = 0 ## Amount of hints used on this level
var undo_used = 0 ## Amount of undos used on this level

# Nodes

## Letter node the player drags
const FALLING_LETTER = preload("res://_Components/falling_letter.tscn")
## Letter node used for the current word UI
const CURRENT_WORD_LETTER = preload("res://_Components/current_word_letter.tscn")

## Node holding the target word UI
@onready var target_label := $Control/Control2/VBoxContainer/TargetWord
## Current Word HBox UI node
@onready var cw_h_box := $Control/Control2/VBoxContainer/CurrentWordHBox
## Undo button node
@onready var undo_button := $Control/Bottom/HBoxContainer/Undo

## Node that controls tween animations
@onready var tween_controller = $TweenController
## Node that holds the tutorial animation manager
@onready var tutorial_manager = $tutorialManager
## Timer that handles seconds for timed mode timer.
@onready var timed_timer = $TimedModeTimer

@onready var http_request: HTTPRequest = $HTTPRequest


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	get_ready()
	hints = GameManager.amt_of_hints
	$Control/Bottom/HBoxContainer/Hint/Panel/Label.text = str(hints)

	var difficulty_text = ""

	if GameManager.daily_mode:
		difficulty_text = tr("GAME_DAILY_PUZZLE") # "Daily Puzzle
		$Control/levelInfo/levelNum.hide()
	elif GameManager.timed_mode:
		difficulty_text =  tr("GAME_LEVELS_COMPLETED") + ": " + str(timed_mode_levels_completed)
		$Control/levelInfo/levelNum.text = "2:30"
		%Reset.disabled = true
		%Hint.disabled = true
		timed_timer.start()
		timed_mode_levels.append(LevelDatabase.loaded_index)
	else:
		match GameManager.current_difficulty:
			0:
				difficulty_text = tr("GAME_EASY_MODE")
			1:
				difficulty_text = tr("GAME_MEDIUM_MODE")
			2:
				difficulty_text = tr("GAME_HARD_MODE")
			3:
				difficulty_text = tr("GAME_EXPERT_MODE")

		if GameManager.tutorial_mode:
			$Control/levelInfo/levelNum.text = tr("GAME_TUTORIAL_LEVEL")

	$Control/levelInfo/levelDif.text = difficulty_text

	$DictonaryPanel.hide()


## A way to reset the game scene
func get_ready():
	if GameManager.tutorial_mode:
		tutorial_manager.get_ready(self.game_ready)
		$Control/Control2/Actions.hide()
		%LevelSelect.hide()
	solution.clear()

	level_start_time = Time.get_ticks_msec()

	# Fetching level info from GameManager
	var solution_str = GameManager.solution
	for i in solution_str: # Converts solution from string to array
		solution.append(i.to_upper())

	solution_long = GameManager.solution_long

	starting_word = GameManager.starting_word
	GameManager.current_word = starting_word
	current_word = starting_word

	target_word = GameManager.target_word

	# reset variables and Current letter nodes
	reset_self()

	completed = false
	undo_history = []

	target_label.text = target_word

	for i in range(len(starting_word)): # Spawning in current word letters
		var l: Label = CURRENT_WORD_LETTER.instantiate()
		cw_h_box.add_child(l)

		l.text = starting_word[i].to_upper()
		l.letter = starting_word[i].to_upper()

		l.letter_changed.connect(_on_current_word_letter_changed)
		word_confirmed.connect(l.on_word_confirmed)
		word_not_found.connect(l.on_word_not_found)

	hints_used = 0
	undo_used = 0

	if not GameManager.timed_mode:
		$Control/levelInfo/levelNum.text = tr("GAME_LEVEL") + " " + str(GameManager.get_current_level_value() + 1)

	if GameManager.daily_mode:
		PostHog.capture(
			"daily_started",
			{
				"day_of_year": GameManager.day_of_year,
				"date": LevelDatabase.utc_datetime,
				"starting_word": starting_word,
				"target_word": target_word,
			},
		)
	else:
		PostHog.capture(
			"level_started",
			{
				"level": GameManager.get_current_level_value() + 1,
				"difficulty": GameManager.current_difficulty,
			},
		)

	if GameManager.daily_mode or GameManager.tutorial_mode:
		%Reset.hide()
	else:
		%Reset.show()

	# Animate words sliding on
	$Control/Control2/VBoxContainer/WrongWord.text = ""
	tween_controller.slide_in(self.size)
	await tween_controller.tween_done

	# Spawn falling letters
	spawn_letters()
	game_ready.emit()

	var offset = 20
	$DictonaryPanel.size = Vector2(%Dictonary.global_position.x - offset - 50, size.y / 3)
	$DictonaryPanel.position = Vector2(
		offset,
		%Dictonary.global_position.y + %Dictonary.size.y / 2 - $DictonaryPanel.size.y / 2,
	)

	$LetterControler.last_time_dragging = Time.get_ticks_msec()


## Spawns falling letter nodes.
func spawn_letters():
	var shuffled = Array(solution.duplicate())
	shuffled.shuffle()

	var count := shuffled.size()
	if count == 0:
		return

	var screen_width := get_viewport_rect().size.x
	var spawn_width := minf(
		MAX_SPAWN_WIDTH,
		maxf(0.0, screen_width - SCREEN_MARGIN * 2.0)
	)

	# Fit as many letters as possible in each row.
	var slots_per_row := maxi(
		1, int(floor(spawn_width / MIN_LETTER_SPACING)) + 1
	)
	var row_count := ceili(float(count) / slots_per_row)
	var center_x := screen_width / 2.0
	var index := 0

	for row in range(row_count):
		# Balance the letters across rows.
		var row_size := ceili(
			float(count - index) / (row_count - row)
		)

		# Spread this row evenly around the screen center.
		var spacing := 0.0
		if row_size > 1:
			spacing = spawn_width / (row_size - 1)

		var first_x := center_x - spacing * (row_size - 1) / 2.0
		var y := START_Y - row * ROW_SPACING

		for slot in range(row_size):
			var x := first_x + slot * spacing
			spawn_letter(shuffled[index], Vector2(x, y))
			index += 1


## Spawns a falling letter at its assigned position.
func spawn_letter(l: String, spawn_position: Vector2):
	var letter = FALLING_LETTER.instantiate()
	add_child(letter)

	letter.ground_collider = $Control/Bottom/Bottom
	letter.game = self
	letter.position = spawn_position
	letter.letter = l
	letter.get_ready()

## When a word is attempted to change
func _on_current_word_letter_changed(node, letter):
	var index = cw_h_box.get_children().find(node)

	if index == -1:
		return

	var chars = current_word.split("")
	if chars[index] == letter:
		return
	chars[index] = letter
	var new_word = "".join(chars)

	#print(new_word)

	# Check if the word is in the dictionary
	if DictionaryManager.is_legal_word(new_word):
		undo_history.append(current_word) #save current before changing to save history for undo
		current_word = new_word
		GameManager.current_word = current_word
		word_confirmed.emit(node, letter)
		MusicManager.connect_sound()
		$Control/Control2/VBoxContainer/Hint.text = ""
		if hint_word_letter:
			hint_word_letter.hinted = false
			hint_word_letter = null
	else:
		# Run animation
		if GameManager.screen_shake_on:
			$Control/CameraHolder/ShakeCamera2D.screen_shake(10, 0.75)

		$Control/Control2/VBoxContainer/WrongWord.text = "[b]" + new_word.to_upper() + "[/b] " + tr("GAME_NOT_WORD")

		$TweenController.not_a_word()
		word_not_found.emit(node) #TODO: ADD ERROR SOUND


func _process(_delta: float) -> void:
	if undo_history and not completed:
		undo_button.disabled = false
		%Reset.disabled = false
	else:
		undo_button.disabled = true
		%Reset.disabled = true

	if completed:
		undo_button.disabled = true
		%Dictonary.disabled = true
	else:
		%Dictonary.disabled = false

	if GameManager.daily_mode:
		%Hint.disabled = true
		%Hint.tooltip_text = tr("GAME_HINTS_DISABLED")
	elif hints <= 0:
		%Hint.disabled = true
		%Hint.tooltip_text = tr("GAME_MORE_HINTS")
	else:
		%Hint.disabled = false
		%Hint.tooltip_text = ""

	if GameManager.timed_mode:
		%Hint.disabled = true
		%Reset.disabled = true

	if $LetterControler.letter_being_dragged and deffiniton_showing:
		deffiniton_showing = false

	if (
		not completed and (Time.get_ticks_msec() - $LetterControler.last_time_dragging) > 5000
		and hints > 0 and $Control/Control2/VBoxContainer/Hint.text == "" and not deffiniton_showing
		and not GameManager.daily_mode and not GameManager.timed_mode and GameManager.hint_flashing
	):
		$TweenController.inactive = true
	else:
		$TweenController.inactive = false

	# Checks if puzzle is completed
	if current_word == target_word:
		if not completed:
			completed = true
			await get_tree().create_timer(1).timeout
			for child in cw_h_box.get_children():
				child.success()

			$Control/Control2/VBoxContainer/Hint.text = ""

			var secret_solution = false
			for i in get_children():
				if i.is_in_group("falling letter"):
					secret_solution = true

			if secret_solution:
				$Control/Control2/VBoxContainer/WrongWord.text = "[wave]" + tr("GAME_SECRET_SOLUTION")
				MusicManager.special_complete_sound()
			else:
				MusicManager.complete_sound()

			await get_tree().create_timer(1).timeout

			
			for i in get_children():
				if i.is_in_group("falling letter"):
					tween_controller.slide_letter_off(i, self.size)

			# animation
			tween_controller.slide_off(self.size)
			await tween_controller.tween_done

			if GameManager.tutorial_mode:
				$Control/Control2/Actions.show()
				%LevelSelect.show()

			GameManager.tutorial_mode = false
			GameManager.need_tutorial = false

			if GameManager.timed_mode:
				timed_mode_levels_completed += 1
				$Control/levelInfo/levelDif.text = tr("GAME_LEVELS_COMPLETED") + ": " + str(
					timed_mode_levels_completed
				)

			# If the puzzle is not the daily puzzle
			if not GameManager.daily_mode:
				var success = false

				if not GameManager.timed_mode:
					success = await GameManager.load_level(
						GameManager.current_difficulty,
						GameManager.get_current_level_value() + 1,
					)
					GameManager.advance_current_level()

					GameManager.set_levels_to_hints(GameManager.get_levels_to_hints() - 1)
					if GameManager.get_levels_to_hints() <= 0:
						hints += 1
						GameManager.set_levels_to_hints(GameManager.defults_levels_to_hints[GameManager.current_difficulty])
						tween_controller.hint_given()

					FileManager.save_game()

				else: # Timed mode progress
					for _i in range(LevelDatabase.get_total_levels_in_difficulty(1)):
						var next_level = randi_range(0, LevelDatabase.get_total_levels_in_difficulty(1))
						if timed_mode_levels.find(next_level) == -1:
							success = await GameManager.load_level(1, next_level)
							timed_mode_levels.append(next_level)
							break

				if success:
					var level_time = (Time.get_ticks_msec() - level_start_time) / 1000.0

					PostHog.capture(
						"level complete",
						{
							"level": GameManager.get_current_level_value(),
							"difficulty": GameManager.current_difficulty,
							"time": level_time,
							"hintsUsed": hints_used,
							"undosUsed": undo_used,
						},
					)

					get_ready()
				else: # Happens on the last level.
					print("Couldn't load level %s. Going Home" % str(GameManager.get_current_level_value() + 1))

					PostHog.capture("GAME_COMPLETE")
					GameManager.set_current_level_value(0)
					GameManager.back_to_menu()
			else:
				var level_time = (Time.get_ticks_msec() - level_start_time) / 100.0
				GameManager.daily_time = level_time

				GameManager.set_daily_completed()
				GameManager.daily_puzzles_completed += 1

				FileManager.save_game()

				PostHog.capture(
					"daily_complete",
					{
						"date": LevelDatabase.utc_datetime,
						"time": level_time,
						"hintsUsed": hints_used,
						"undosUsed": undo_used,
					},
				)
				GameManager.open_leaderboard()


func _on_undo_button_pressed() -> void:
	if undo_history: #TODO: ADD UNDO SOUND?
		deffiniton_showing = false
		$LetterControler.last_time_dragging = Time.get_ticks_msec()

		GameManager.total_undos_used += 1

		var prev_word = undo_history.pop_back() # pop_back removes and returns last value
		print(prev_word)

		var prev_char = prev_word.split("")
		var current_char = current_word.split("")

		var index: int

		for i in range(len(prev_char)):
			if prev_char[i] == current_char[i]:
				continue
			else:
				index = i

		var letter_node: Label = cw_h_box.get_children()[index]

		letter_node.text = prev_char[index]

		var letter_node_pos = letter_node.global_position + (letter_node.size / 2)

		var falling_letter = FALLING_LETTER.instantiate()
		add_child(falling_letter) # adds letter to main scene
		falling_letter.position = letter_node_pos
		falling_letter.letter = current_char[index]
		falling_letter.ground_collider = $Control/Bottom/Bottom
		falling_letter.game = self
		falling_letter.get_ready() # sets everything up
		letter_node.flash_undo()

		current_word = prev_word
		GameManager.current_word = current_word


## Resets Current word HBox children
func reset_self():
	for child in cw_h_box.get_children():
		child.queue_free()


func _on_level_select_button_pressed() -> void:
	GameManager.daily_mode = false
	GameManager.timed_mode = false

	FileManager.save_game()
	GameManager.open_level_select()


func _on_hint_button_pressed() -> void:
	deffiniton_showing = false
	if GameManager.tutorial_mode: # run tutorial if in tutorial mode
		if (completed == true or current_word == target_word):
			return
		tutorial_manager.get_ready(get_tree().create_timer(0.1).timeout)
	else:
		if (completed == true or current_word == target_word or hints <= 0):
			return

		hints -= 1
		GameManager.total_hints_used += 1

		var hint = ""

		if undo_history.is_empty():
			hint = tr("GAME_HINT_NEXT_WORD") + " [b]" + solution_long[1] + "[/b]."
			$Control/Control2/VBoxContainer/Hint.add_theme_font_size_override(
				"normal_font_size",
				28,
			)
			$Control/Control2/VBoxContainer/Hint.add_theme_font_size_override(
				"normal_font_size",
				32,
			)
		elif current_word in solution_long:
			var idx = solution_long.find(current_word)
			var next_word = solution_long[idx + 1]

			var letter_idx = -1
			for i in range(len(next_word)):
				if current_word[i] == next_word[i]:
					pass
				else:
					letter_idx = i
					break

			var numbers_in_words = [
				tr("GAME_FIRST").capitalize(),
				tr("GAME_SECOND").capitalize(),
				tr("GAME_THIRD").capitalize(),
				tr("GAME_FOURTH").capitalize(),
				tr("GAME_FIFTH").capitalize(),
				tr("GAME_SIXTH").capitalize(),
				tr("GAME_SEVENTH").capitalize(),
				tr("GAME_EIGHTH").capitalize(),
				tr("GAME_NINTH").capitalize(),
			]

			$Control/Control2/VBoxContainer/Hint.add_theme_font_size_override(
				"normal_font_size",
				22,
			)
			$Control/Control2/VBoxContainer/Hint.add_theme_font_size_override(
				"normal_font_size",
				26,
			)
			hint = tr("GAME_HINT_TRY_CHANGING") + " [b]" + numbers_in_words[letter_idx] + "[/b] " +tr("GAME_LETTER") + "." 
			hint_word_letter = cw_h_box.get_children()[letter_idx]
			hint_word_letter.hinted = true
		else:
			var undo_idx = -1
			for i in range(len(undo_history)):
				if solution_long[i] == undo_history[i]:
					undo_idx = i
				else:
					break

			$Control/Control2/VBoxContainer/Hint.add_theme_font_size_override(
				"normal_font_size",
				18,
			)
			$Control/Control2/VBoxContainer/Hint.add_theme_font_size_override(
				"normal_font_size",
				22,
			)
			hint = tr("GAME_HINT_NEED_TO") + " [b]" + tr("GAME_UNDO") + "[/b] " + tr("GAME_HINT_BACK_TO") + " [b]" + undo_history[undo_idx] + "[/b]."

		if hint:
			$Control/Control2/VBoxContainer/Hint.text = hint


func _on_resized() -> void:
	$Control/Bottom/Bottom/CollisionShape2D.shape.size.x = size.x
	$Control/Bottom/Bottom/CollisionShape2D.position.x = size.x / 2

	var offset = 20
	$DictonaryPanel.size = Vector2(%Dictonary.global_position.x - offset - 50, size.y / 3)
	$DictonaryPanel.position = Vector2(
		offset,
		%Dictonary.global_position.y + %Dictonary.size.y / 2 - $DictonaryPanel.size.y / 2,
	)


## Respawns a letter if off screen.
func letter_off_screen(letter):
	var l = letter.letter

	spawn_letter(l, Vector2(randf_range(SCREEN_MARGIN, get_viewport_rect().size.x - SCREEN_MARGIN), START_Y))


func _on_reset_pressed() -> void:
	deffiniton_showing = false
	$LetterControler.last_time_dragging = Time.get_ticks_msec()
	print(undo_history)
	undo_history.reverse()
	var current_char = current_word.split("")
	var prev_char = undo_history[0].split("")
	for i in range(len(undo_history)):
		for j in range(len(current_char)):
			if prev_char[j] != current_char[j]:
				spawn_letter(current_char[j], Vector2(randf_range(SCREEN_MARGIN, get_viewport_rect().size.x - SCREEN_MARGIN), START_Y))
				break
		current_char = prev_char
		if len(undo_history) > i + 1:
			prev_char = undo_history[i + 1].split("")

	undo_history = []
	current_word = starting_word

	for i in range(cw_h_box.get_child_count()):
		var label = cw_h_box.get_child(i)
		label.text = current_word[i]
		label.reset()


func _on_timed_mode_timer_timeout() -> void:
	if timed_mode_seconds <= 0:
		timed_mode_minutes -= 1
		timed_mode_seconds = 59
	else:
		timed_mode_seconds -= 1

	if timed_mode_minutes < 0:
		deffiniton_showing = false
		timed_timer.stop()
		GameManager.timed_mode_levels_completed = timed_mode_levels_completed
		GameManager.total_timed_mode_puzzles_completed += timed_mode_levels_completed

		if timed_mode_levels_completed > GameManager.best_timed_mode:
			GameManager.best_timed_mode = timed_mode_levels_completed

		FileManager.save_game()
		GameManager.open_leaderboard()
	else:
		$Control/levelInfo/levelNum.text = str(timed_mode_minutes) + ":" \
				+ str(timed_mode_seconds).pad_zeros(2)

	if timed_mode_minutes == 0 and timed_mode_seconds <= 3:
		$Control/levelInfo/levelNum.label_settings.font_size += 10
		if timed_mode_seconds == 0:
			$timedModeStatus.stream = preload("res://Audio/Sfx/TMdone.wav")
		$timedModeStatus.play()


func _on_dictonary_pressed() -> void:
	deffiniton_showing = !deffiniton_showing

	if deffiniton_showing:
		var url = "https://api.wiktapi.dev/v1/%s/word/%s/pronunciations?lang=%s" % [DictionaryManager.current_dict.to_lower(), current_word.to_lower(), DictionaryManager.current_dict.to_lower()]
		var error = http_request.request(url)
		$DictonaryPanel.loading = true
		$DictonaryPanel.pronunciation = ""

		if error != OK:
			$DictonaryPanel.loading = false
			$DictonaryPanel.word = "GD/P "+ tr("GAME_ERROR").to_upper() + " : " + str(error)
			$DictonaryPanel.definition = tr("GAME_DEFINITION_ERROR")
			$DictonaryPanel.part_of_speech = tr("GAME_ERROR")
			$DictonaryPanel.pronunciation = ""
			return
		
		await http_request.request_completed
		
		if GameManager.master_language == "n/a" or GameManager.master_language == DictionaryManager.current_dict:
			url = "https://api.wiktapi.dev/v1/%s/word/%s/definitions?lang=%s" % [DictionaryManager.current_dict.to_lower(), current_word.to_lower(), DictionaryManager.current_dict.to_lower()]
			error = http_request.request(url)

			if error != OK:
				$DictonaryPanel.loading = false
				$DictonaryPanel.word = "GD/D "+ tr("GAME_ERROR").to_upper() + " : " + str(error)
				$DictonaryPanel.definition = tr("GAME_DEFINITION_ERROR")
				$DictonaryPanel.part_of_speech = tr("GAME_ERROR")
				$DictonaryPanel.pronunciation = ""
				return
		else:
			url = "https://api.wiktapi.dev/v1/%s/word/%s/translations" % [DictionaryManager.current_dict.to_lower(), current_word.to_lower()]
			error = http_request.request(url)

			if error != OK:
				$DictonaryPanel.loading = false
				$DictonaryPanel.word = "GD/T "+ tr("GAME_ERROR").to_upper() + " : " + str(error)
				$DictonaryPanel.definition = tr("GAME_DEFINITION_ERROR")
				$DictonaryPanel.part_of_speech = tr("GAME_ERROR")
				$DictonaryPanel.pronunciation = ""
				return


func _get_target_lang_code() -> String:
	if GameManager.master_language != "n/a":
		return GameManager.master_language.to_lower()
	return TranslationServer.get_locale().to_lower().substr(0, 2)


func _find_translation_for_lang(data: Dictionary, lang_code: String) -> String:
	if not data.has("translations") or not (data["translations"] is Array):
		return ""
	for trans in data["translations"]:
		if not (trans is Dictionary) or not trans.has("translations"):
			continue
		for entry in trans["translations"]:
			if entry is DictionaryManager and entry.get("lang_code", "") == lang_code:
				return str(entry.get("word", ""))
	
	return ""


func _reset_lookup_flags() -> void:
	translation_requested = ""
	plural_requested = ""


func _on_dictonary_request_completed(
	_result: int,
	response_code: int,
	_headers: PackedStringArray,
	body: PackedByteArray,
) -> void:
	var dict_edition := DictionaryManager.current_dict.to_lower()
	var target_lang := _get_target_lang_code()
	
	if response_code == 200:
		var raw_text: String = body.get_string_from_utf8()
		var parsed : Dictionary = JSON.parse_string(raw_text)
		
		if not (parsed is Dictionary):
			_reset_lookup_flags()
			$DictonaryPanel.loading = false
			$DictonaryPanel.word = current_word.capitalize()
			$DictonaryPanel.definition = tr("GAME_DEFINITION_ERROR")
			$DictonaryPanel.part_of_speech = tr("GAME_ERROR")
			return
		
		var data: Dictionary = parsed
		var resolved_word := str(data.get("word", current_word))
		
		if data.has("translations") and data["translations"] is Array and not data["translations"].is_empty():
			var trans_word := _find_translation_for_lang(data, target_lang)
			if trans_word != "":
				var url := "https://api.wiktapi.dev/v1/%s/word/%s/definitions?lang=%s" % [
					dict_edition,
					trans_word.to_lower(),
					target_lang,
				]
				translation_requested = resolved_word
				var error := http_request.request(url)
				if error != OK:
					_reset_lookup_flags()
					$DictonaryPanel.loading = false
					$DictonaryPanel.word = "GD/T" + tr("GAME_ERROR").to_upper() + " : " + str(error)
					$DictonaryPanel.definition = tr("GAME_DEFINITION_ERROR")
					$DictonaryPanel.part_of_speech = tr("GAME_ERROR")
				return
		if data.has("definitions") and data["definitions"] is Array and not data["definitions"].is_empty():
			var display_word := translation_requested if translation_requested != "" else resolved_word
			$DictonaryPanel.word = display_word.capitalize()

			var first_gloss: String = str(data["definitions"][0]["senses"][0]["glosses"][0])
			if first_gloss.contains("plural of "):
				var base_word := first_gloss.replace("plural of ", "").strip_edges()
				var url := "https://api.wiktapi.dev/v1/%s/word/%s/definitions?lang=%s" % [
					dict_edition,
					base_word.to_lower(),
					target_lang,
				]
				plural_requested = first_gloss
				translation_requested = resolved_word
				var error := http_request.request(url)
				if error != OK:
					_reset_lookup_flags()
					$DictonaryPanel.loading = false
					$DictonaryPanel.word = "GD/T" + tr("GAME_ERROR").to_upper() + " : " + str(error)
					$DictonaryPanel.definition = tr("GAME_DEFINITION_ERROR")
					$DictonaryPanel.part_of_speech = tr("GAME_ERROR")
				return
			
			if plural_requested != "":
				$DictonaryPanel.definition = plural_requested + "; " + first_gloss
			else:
				$DictonaryPanel.definition = first_gloss
			$DictonaryPanel.part_of_speech = str(data["definitions"][0].get("pos", "")).capitalize()
			$DictonaryPanel.loading = false
			_reset_lookup_flags()

		elif data.has("pronunciations") and data["pronunciations"] is Array and not data["pronunciations"].is_empty():
			if data["pronunciations"][0].has("sounds") and not data["pronunciations"][0]["sounds"].is_empty():
				var ipa = str(data["pronunciations"][0]["sounds"][0].get("ipa", null))
				$DictonaryPanel.pronunciation = ipa if ipa != null && ipa != "<null>" else " "

		else:
			_reset_lookup_flags()
			$DictonaryPanel.loading = false
			$DictonaryPanel.word = resolved_word.capitalize()
			
			var lang = ""
			match _get_target_lang_code():
				"en":
					lang = tr("LANGUAGE_NAME_ENGLISH")
				"de":
					lang = tr("LANGUAGE_NAME_GERMAN")
				"es":
					lang = tr("LANGUAGE_NAME_SPANISH")
				"fr":
					lang = tr("LANGUAGE_NAME_FRENCH")
			
			var definition = lang + " " + tr("GAME_DEFINITION_FOR").to_lower() + " " + resolved_word.capitalize() + " " + tr("GAME_DEFINTION_NOT_FOUND")
			
			$DictonaryPanel.definition = definition
			$DictonaryPanel.part_of_speech = tr("GAME_ERROR")
			$DictonaryPanel.pronunciation = ""

	elif response_code == 429:
		_reset_lookup_flags()
		$DictonaryPanel.loading = false
		$DictonaryPanel.word = "429"
		$DictonaryPanel.definition = tr("GAME_DEFFINITON_ERROR_429")
		$DictonaryPanel.part_of_speech = tr("GAME_ERROR")
		$DictonaryPanel.pronunciation = ""

	else:
		_reset_lookup_flags()
		print("Dictonary_Request response code : %s" % response_code)
		$DictonaryPanel.loading = false
		if response_code == 0:
			$DictonaryPanel.word = current_word.capitalize()
			$DictonaryPanel.definition = tr("GAME_DEFFINITON_ERROR_0")
		else:
			$DictonaryPanel.word = str(response_code)
			$DictonaryPanel.definition = tr("GAME_DEFINITION_ERROR")
		$DictonaryPanel.part_of_speech = tr("GAME_ERROR")
		$DictonaryPanel.pronunciation = ""


func _on_dictonary_panel_closed() -> void:
	deffiniton_showing = false
