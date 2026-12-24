extends Node

# Level Variables
var current_word := "" ## Current word that puzzle is on
var starting_word := "" ## The word the player starts with
var target_word := "" ## The word the player is trying to get to
var solution := "" ## Stores the letters needed for the solution in the order they will be used
var solution_long := [] ## Stores solution in words instead of just letters

var current_game_version := "v0.8b" ## Current game version number

var current_difficulty := 0 ## Current Difficulty Level
var last_difficulty := 0 ## Last played difficulty level
var amt_of_hints := 1 ## Amount of hints the player has remaining
var defults_levels_to_hints := [4, 3, 2, 1]


var progress : Dictionary = {
	"DE": {
		"levelProg" : [0,0,0,0],
		"levelsToHints" : defults_levels_to_hints.duplicate(),
		"dailyCompleted" : false,
		"lastDayCompleted" : -1,
	},
	"EN": {
		"levelProg" : [0,0,0,0],
		"levelsToHints" : defults_levels_to_hints.duplicate(),
		"dailyCompleted" : false,
		"lastDayCompleted" : -1,
	},
	"ES": {
		"levelProg" : [0,0,0,0],
		"levelsToHints" : defults_levels_to_hints.duplicate(),
		"dailyCompleted" : false,
		"lastDayCompleted" : -1,
	},
	"FR": {
		"levelProg" : [0,0,0,0],
		"levelsToHints" : defults_levels_to_hints.duplicate(),
		"dailyCompleted" : false,
		"lastDayCompleted" : -1,
	}
}

var defult_progress : Dictionary = {
	"DE": {
		"levelProg" : [0,0,0,0],
		"levelsToHints" : defults_levels_to_hints.duplicate(),
		"dailyCompleted" : false,
		"lastDayCompleted" : -1,
	},
	"EN": {
		"levelProg" : [0,0,0,0],
		"levelsToHints" : defults_levels_to_hints.duplicate(),
		"dailyCompleted" : false,
		"lastDayCompleted" : -1,
	},
	"ES": {
		"levelProg" : [0,0,0,0],
		"levelsToHints" : defults_levels_to_hints.duplicate(),
		"dailyCompleted" : false,
		"lastDayCompleted" : -1,
	},
	"FR": {
		"levelProg" : [0,0,0,0],
		"levelsToHints" : defults_levels_to_hints.duplicate(),
		"dailyCompleted" : false,
		"lastDayCompleted" : -1,
	}
}

# Settings Variables
var screen_shake_on = true ## Controls wether the screen shakes when a word is not in the dictionary
var hint_flashing = true
var click_mode = false
var master_language = "n/a"

var tutorial_mode = false ## True if the player is in the tutorial
var need_tutorial = true ## True if the player needs to play the tutorial

var daily_mode = false ## True if the player is currently playing the daily level
var daily_time = 0 ## In tenth of seconds, Time that player took to complete the daily level
var day_of_year = -1:
	## Day of the year (UTC)
	set(value):
		day_of_year = value
		if day_of_year != -1:
			for i in progress:
				print(progress[i]["lastDayCompleted"], "==", day_of_year,": ", i)
				progress[i]["dailyCompleted"] = progress[i]["lastDayCompleted"] == day_of_year

var timed_mode = false ## True if player is playing Timed Mode
var timed_mode_levels_completed = 0 ## How many levels were completed in the last timed mode run

var daily_puzzles_completed = 0
var total_timed_mode_puzzles_completed = 0
var best_timed_mode = 0
var total_hints_used = 0
var total_undos_used = 0
var total_letters_dragged = 0

## Nickname that is used for the CheddaBoards leader board.
## Must have completed a daily puzzle to have
var nickname = ""


func _ready() -> void:
	randomize()
	FileManager.load_game()

	# Set up CheddaBoards
	var file = FileAccess.open("res://api_key.json", FileAccess.READ)
	var raw_data = file.get_as_text()
	file.close()
	var data = JSON.parse_string(raw_data)
	var api_key = data.cheddaboards_api_key

	CheddaBoards.set_api_key(str(api_key))
	CheddaBoards.set_game_id("word-chains")

	# Connect status signals
	CheddaBoards.login_success.connect(_on_chedda_login_success)
	CheddaBoards.login_failed.connect(_on_chedda_login_failed)
	CheddaBoards.nickname_error.connect(
		func(error):
			print("nickname error: " + error),
	)
	CheddaBoards.nickname_changed.connect(
		func(new_nickname):
			print("nickname changed: " + new_nickname),
	)

	CheddaBoards.login_anonymous(nickname)

	# Fetch current day of the year
	LevelDatabase.fetch_date()

	# Set up PostHog Analytics
	await PostHog.initialized
	PostHog.auto_include_properties["distribution_platform"] = "itchio"
	PostHog.auto_include_properties["game_version"] = current_game_version
	PostHog.capture("GAME_START")


func _on_chedda_login_success(nick_name):
	print(nick_name + " login successful")


func _on_chedda_login_failed(error):
	print("CheddaBoards login failed: ", error)


## Populates GameManagers level variables with the new level data
## Returns true if level_num is a valid level, and everything is updated accordingly
func load_level(difficulty: int, level_num: int) -> bool:
	print("LOADING LEVEL")

	# Set up Signal Resolver to tell when one of two signals is received.
	var error = { "result": "fail" } # This needs to be a dictionary to be accessed by a lambda func
	var resolver = SignalResolver.new()

	LevelDatabase.level_loaded.connect(
		func():
			print("RECEIVED: SUCCESS")
			error.result = "success"
			resolver.done.emit(),
		CONNECT_ONE_SHOT,
	)

	LevelDatabase.level_load_fail.connect(
		func():
			print("RECEIVED: FAIL")
			error.result = "fail"
			resolver.done.emit(),
		CONNECT_ONE_SHOT,
	)

	LevelDatabase.load_level(difficulty, level_num)
	await resolver.done

	print("RESOLVER DONE")

	# Evaluate the result of SignalResolver
	if error.result == "success":
		print("LEVEL LOADED")
		return true

	print("LEVEL FAILED TO LOAD")
	return false


## Changes the scene to settings
func open_settings():
	get_tree().change_scene_to_file("res://_Frames/settings.tscn")


## Changes the scene to credits
func open_credits():
	get_tree().change_scene_to_file("res://_Frames/credits.tscn")


## Changes the scene to level select, or if tutorial is needed, to the tutorial
func open_level_select():
	if not need_tutorial:
		get_tree().change_scene_to_file("res://_Frames/level_select.tscn")
	else:
		tutorial_mode = true
		load_level(0, 0)
		get_tree().change_scene_to_file("res://_GameFrame/game.tscn")


## Changes the scene to the game frame
func start_game():
	get_tree().change_scene_to_file("res://_GameFrame/game.tscn")


## Changes the scene to the main menu
func back_to_menu():
	get_tree().change_scene_to_file("res://_Frames/menu.tscn")


## Loads the daily puzzle and changes the scene to the game frame
func load_daily_puzzle(status: Label):
	if GameManager.day_of_year == -1: # If day of the year isn't loaded yet
		# Set up Signal Resolver to tell when one of two signals is received.

		# This needs to be a dictionary to be accessed by a lambda
		var error = { "response_code": 0 }
		var resolver = SignalResolver.new()
		
		get_tree().current_scene.canceled.connect(
			func():
				error.response_code = -1
				resolver.done.emit(),
			CONNECT_ONE_SHOT,
		)

		LevelDatabase.daily_failed.connect(
			func(response):
				error.response_code = response
				resolver.done.emit(),
			CONNECT_ONE_SHOT,
		)

		LevelDatabase.request_received.connect(
			func(value):
				error.response_code = value
				resolver.done.emit(),
			CONNECT_ONE_SHOT,
		)

		LevelDatabase.fetch_date()
		await resolver.done

		# Evaluate the result of SignalResolver
		if error.response_code == 200: # Success
			daily_mode = true
			LevelDatabase.load_daily_level()
			get_tree().change_scene_to_file("res://_GameFrame/game.tscn")
		elif error.response_code == -1: # Exited the loading screen
			daily_mode = false
		elif error.response_code == 0: # No internet
			get_tree().current_scene.no_wifi()
		else: # Error
			status.text = "Error loading daily puzzle. \n Error code: " + str(error.response_code)
	else:
		daily_mode = true
		LevelDatabase.load_daily_level()
		get_tree().change_scene_to_file("res://_GameFrame/game.tscn")


## Opens the leaderboard frame
func open_leaderboard():
	get_tree().change_scene_to_file("res://_Frames/leaderboard.tscn")


func open_stats_page():
	get_tree().change_scene_to_file("res://_Frames/stats.tscn")


func load_timed_mode():
	load_level(1, randi_range(0, 50))
	timed_mode = true
	get_tree().change_scene_to_file("res://_GameFrame/game.tscn")


func reset_autoload():
	var current_script = get_script()
	set_script(null)
	set_script(current_script)


## If connected, will return true
func check_connection() -> bool:
	var http = HTTPRequest.new()
	add_child(http)
	http.timeout = 5.0
	
	var url = "http://www.google.com"
	var error = http.request(url)
	if error != OK:
		http.queue_free()
		return false
	else:
		http.queue_free()
		return true


# Progress Helper Methods
func get_current_level_value():
	return progress[DictionaryManager.current_dict]["levelProg"][current_difficulty]


func set_current_level_value(value:int):
	progress[DictionaryManager.current_dict]["levelProg"][current_difficulty] = value


func advance_current_level(amount: int = 1):
	progress[DictionaryManager.current_dict]["levelProg"][current_difficulty] += amount

func get_levels_to_hints():
	return progress[DictionaryManager.current_dict]["levelsToHints"][current_difficulty]

func set_levels_to_hints(value: int):
	progress[DictionaryManager.current_dict]["levelsToHints"][current_difficulty] = value

func get_daily_completed():
	return progress[DictionaryManager.current_dict]["dailyCompleted"]

func set_daily_completed():
	progress[DictionaryManager.current_dict]["dailyCompleted"] = true
	progress[DictionaryManager.current_dict]["lastDayCompleted"] = day_of_year
	FileManager.save_game()

## Signal Resolver is used when you need to await one or more signals at a time
## and have a different outcome for each.
class SignalResolver:
	@warning_ignore("unused_signal")
	signal done
