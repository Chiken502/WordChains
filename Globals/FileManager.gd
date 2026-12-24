extends Node

var save_path := "user://savegame.json"
var settings_path := "user://settings.json"

## Saves game settings to settings_path
func save_settings():
	print("Saving Settings...")
	var settings_file = FileAccess.open(settings_path, FileAccess.WRITE)

	var settings_data = {
		"soundDB": AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX Bus")),
		"musicDB": AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music Bus")),
		"gameColor": ColorManager.colors[ColorManager.current_color][0],
		"cameraShake": GameManager.screen_shake_on,
		"hintFlash": GameManager.hint_flashing,
		"masterLanguage" : GameManager.master_language,
		"highContrast" : ColorManager.high_contrast,
		"clickMode" : GameManager.click_mode
	}

	settings_file.store_var(settings_data)
	print("Settings Saved")


## Saves game progress to save_path
func save_game():
	print("Saving Game...")
	var save_file = FileAccess.open(save_path, FileAccess.WRITE)

	var save_data = {
		"needTutorial": GameManager.need_tutorial,
		"hints": GameManager.amt_of_hints,
		"nickname": GameManager.nickname,
		"lastDifficulty": GameManager.last_difficulty,
		"lastLanguage": DictionaryManager.current_dict,
		"progress": GameManager.progress,
		
		"dailyPuzzlesCompleted": GameManager.daily_puzzles_completed,
		"totalTimedLevelsCompleted": GameManager.total_timed_mode_puzzles_completed,
		"bestTimedMode": GameManager.best_timed_mode,
		"totalHintsUsed": GameManager.total_hints_used,
		"totalUndosUsed": GameManager.total_undos_used,
		"totalLetterDragged": GameManager.total_letters_dragged,
	}

	save_file.store_var(save_data)
	print("Game Saved")


## Loads game files, and assigns the values to the correct Autoloads
## Loads default values if file wasn't found to read.
func load_game():
	print("Loading game...")
	print("Loading Settings")
	
	var settings_data: Dictionary = {}
	if not FileAccess.file_exists(settings_path):
		print("No settings file found!")

		# Set the icons to default, as they can't be preloaded as .svg.txt in the main theme
		ColorManager.change_color(ColorManager.current_color)
	else:
		var file = FileAccess.open(settings_path, FileAccess.READ)
		settings_data = file.get_var()
		print("Settings File Retrieved...")

	AudioServer.set_bus_volume_db(
		AudioServer.get_bus_index("SFX Bus"),
		settings_data.get("soundDB", 0),
	)
	AudioServer.set_bus_volume_db(
		AudioServer.get_bus_index("Music Bus"),
		settings_data.get("musicDB", 0),
	)
	ColorManager.high_contrast = settings_data.get("highContrast", false)
	ColorManager.change_color(ColorManager.get_color_idx(settings_data.get("gameColor", "Blue")))
	
	GameManager.screen_shake_on = settings_data.get("cameraShake", true)
	GameManager.hint_flashing = settings_data.get("hintFlash", true)
	GameManager.click_mode = settings_data.get("clickMode", false)
	
	GameManager.master_language = settings_data.get("masterLanguage", "n/a")
	
	print("Settings Loaded")

	var save_data = {}
	if not FileAccess.file_exists(save_path):
		print("No save file found!")
	else:
		var file = FileAccess.open(save_path, FileAccess.READ)
		save_data = file.get_var()
		
		if save_data == null:
			save_data = {} # Still lets the .get do defults

	GameManager.amt_of_hints = save_data.get("hints", 1)
	GameManager.need_tutorial = save_data.get("needTutorial", true)
	GameManager.nickname = save_data.get("nickname", "")
	GameManager.last_difficulty = save_data.get("lastDifficulty", 0)
	GameManager.progress = save_data.get("progress", GameManager.defult_progress.duplicate(true))
	DictionaryManager.change_dictionary(save_data.get("lastLanguage", "EN"))
	
	GameManager.daily_puzzles_completed = save_data.get("dailyPuzzlesCompleted", 0)
	GameManager.total_timed_mode_puzzles_completed = save_data.get("totalTimedLevelsCompleted", 0)
	GameManager.best_timed_mode = save_data.get("bestTimedMode", 0)
	GameManager.total_hints_used = save_data.get("totalHintsUsed", 0)
	GameManager.total_undos_used = save_data.get("totalUndosUsed", 0)
	GameManager.total_letters_dragged = save_data.get("totalLetterDragged", 0)
	
	if GameManager.master_language != "n/a":
		TranslationServer.set_locale(GameManager.master_language.to_lower())
	else:
		TranslationServer.set_locale(DictionaryManager.current_dict.to_lower())
	print("Game Loaded")


func erase_save_file():
	if FileAccess.file_exists(save_path):
		var error = DirAccess.remove_absolute(save_path)
		
		if error == OK:
			print("Save file deleted successfully")
			MusicManager.stop_music()
			GameManager.reset_autoload()
			save_game()
			get_tree().change_scene_to_file("res://_Frames/splash.tscn")
		else:
			print("Failed to delete save file. Error: ", error)
			push_error("Failed to delete save file. Error: ", error)
	else:
		print("No Save file found")
		push_error("No Save File Found")
