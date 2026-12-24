extends Node

signal daily_loaded ## Notifies listeners when the daily level has been loaded
signal daily_failed(response_code: int) ## Notifies listeners that the daily level failed to load

## Notifies listeners when the Time API request is received
signal request_received(response_code: int) 

signal level_loaded ## Notifies listeners when a level has been loaded
signal level_load_fail ## Notifies listeners when a level failed to load

## Day of the year (UTC), fetched from a Time API, -1 if API hasn't been called
var day_of_year: int = -1 
var utc_datetime: String ## UTC datetime fetched from Time API, null if API hasn't been called

var loaded_index := -1

## Loads the level at the difficulty and level number give.
func load_level(difficulty: int, level: int):
	await get_tree().process_frame
	
	if FileAccess.file_exists("res://Globals/Puzzles/%s/puzzles_%s_d%s.json" % [DictionaryManager.current_dict, DictionaryManager.current_dict.to_lower(), (difficulty + 1)]):
		var puzzle_file = FileAccess.open(
			"res://Globals/Puzzles/%s/puzzles_%s_d%s.json" % [DictionaryManager.current_dict, DictionaryManager.current_dict.to_lower(), (difficulty + 1)],
			FileAccess.READ,
		)
		var data = JSON.parse_string(puzzle_file.get_as_text())
		print("DATA READ")
		if level >= 0 and level < data["puzzles"].size():
			var puzzle = data["puzzles"][level]

			GameManager.starting_word = puzzle["start"]
			GameManager.current_word = puzzle["start"]
			GameManager.target_word = puzzle["target"]
			GameManager.solution = get_short_solution(puzzle["solution"])
			GameManager.solution_long = puzzle["solution"]

			GameManager.current_difficulty = difficulty
			loaded_index = level
			print("EMITTING SIGNAL")
			level_loaded.emit()
		else:
			level_load_fail.emit()
			print("Level %s out of range for difficulty level %d" % [level, difficulty])
	else:
		level_load_fail.emit()
		print("Difficulty %s's file couldn't be found" % difficulty)

## Sends API for the datetime and day of the year data.
func fetch_date():
	print("Loading daily level")
	var http = HTTPRequest.new()
	http.timeout = 30
	add_child(http)
	http.request_completed.connect(self._http_request_completed)

	# fetch api key for RapidAPI
	var file = FileAccess.open("res://api_key.json", FileAccess.READ)
	var raw_data = file.get_as_text()
	file.close()
	var data = JSON.parse_string(raw_data)
	var api_key = data.rapid_api_key

	var headers: PackedStringArray = [
		"x-rapidapi-key: " + api_key,
		"x-rapidapi-host: world-time-api3.p.rapidapi.com",
		"Content-Type: application/json",
	]

	var error = http.request(
		"https://world-time-api3.p.rapidapi.com/timezone/Etc/UTC",
		headers,
		HTTPClient.METHOD_GET,
	)

	if error != OK: # TODO: does this trigger at no internet (code:0)
		push_error("An error occurred while initiating the Time HTTP request.")
	else:
		print("Requested Time")

## Loads the daily level, only works if day_of_year != -1
func load_daily_level():
	if day_of_year != -1:
		print("Loading puzzle file")
		var puzzle_file = FileAccess.open(
			"res://Globals/Puzzles/%s/daily_puzzles_%s.json" % [DictionaryManager.current_dict, DictionaryManager.current_dict.to_lower()],
			FileAccess.READ,
		)
		var data = JSON.parse_string(puzzle_file.get_as_text())

		print(data["puzzles"][day_of_year - 1])
		print(get_short_solution(data["puzzles"][day_of_year - 1]["solution"]))

		var puzzle = data["puzzles"][day_of_year - 1]

		GameManager.starting_word = puzzle["start"]
		GameManager.current_word = puzzle["start"]
		GameManager.target_word = puzzle["target"]
		GameManager.solution = get_short_solution(puzzle["solution"])
		GameManager.solution_long = puzzle["solution"]

		daily_loaded.emit()

## Gets the short solution from the puzzles long solution
func get_short_solution(solution_long: Array) -> String:
	var result = ""

	for i in range(len(solution_long)):
		if i + 1 < solution_long.size():
			var word = solution_long[i]
			var next_word = solution_long[i + 1]

			var letter_idx = -1
			for j in range(len(next_word)):
				if word[j] == next_word[j]:
					pass
				else:
					letter_idx = j
					break

			if letter_idx != -1:
				result += next_word[letter_idx]

	return result

## Time API request is completed
func _http_request_completed(
	_result: int,
	response_code: int,
	_response_headers: PackedStringArray,
	body: PackedByteArray,
):
	if response_code == 200:
		# Convert the raw byte array directly into a readable string
		var raw_text: String = body.get_string_from_utf8()

		if raw_text.contains("day_of_year"):
			print("The request was successful!")
			var response = parse_response(raw_text)
			day_of_year = int(response["\"day_of_year\""])
			GameManager.day_of_year = day_of_year
			utc_datetime = String(response["\"utc_datetime\""])
			print("DOY:	", day_of_year)
			request_received.emit(200)
	else:
		print("API Request failed with response code: ", response_code)
		daily_failed.emit(response_code)

## Parses json raw text to a dictionary
func parse_response(raw_text: String) -> Dictionary:
	var result_dict: Dictionary = { }

	raw_text = raw_text.remove_chars("{}")
	var lines: PackedStringArray = raw_text.split(",")
	for line in lines:
		line.strip_edges()
		if line.is_empty():
			continue

		var parts: PackedStringArray = line.split(":", true, 1)

		if parts.size() == 2:
			var key = parts[0].strip_edges()
			var value = parts[1].strip_edges()

			result_dict[key] = value

	return result_dict


func get_total_levels() -> int:
	var total = 0
	
	for i in range(4):
		print(i)
		if FileAccess.file_exists("res://Globals/Puzzles/%s/puzzles_%s_d%s.json" % [DictionaryManager.current_dict, DictionaryManager.current_dict.to_lower(), (i + 1)]):
			var puzzle_file = FileAccess.open(
				"res://Globals/Puzzles/%s/puzzles_%s_d%s.json" % [DictionaryManager.current_dict, DictionaryManager.current_dict.to_lower(), (i + 1)],
				FileAccess.READ,
			)
			var data = JSON.parse_string(puzzle_file.get_as_text())
			total += data["total_puzzles"]
	
	return total

func get_total_levels_in_difficulty(i: int):
	if FileAccess.file_exists("res://Globals/Puzzles/%s/puzzles_%s_d%s.json" % [DictionaryManager.current_dict, DictionaryManager.current_dict.to_lower(), (i + 1)]):
		var puzzle_file = FileAccess.open(
			"res://Globals/Puzzles/%s/puzzles_%s_d%s.json" % [DictionaryManager.current_dict, DictionaryManager.current_dict.to_lower(), (i + 1)],
			FileAccess.READ,
		)
		var data = JSON.parse_string(puzzle_file.get_as_text())
		return data["total_puzzles"]
