extends Control

## Music bus to control music volume
var music_bus_idx := AudioServer.get_bus_index("Music Bus")
## Sound bus to control sound effect volume
var sound_bus_idx := AudioServer.get_bus_index("SFX Bus")

var sound_feedback_cooldown := 0.4 ## Delay between sound feedback sounds
var last_sound_feedback: float ## last time sound feedback time

var settings_changed = false ## If the settings have been changed and need to be saved
var nickname_changed = false ## If nickname has been changed and the game save needs updated

var other_langauges = ["EN", "ES", "DE", "FR"]

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	%Version.text = GameManager.current_game_version

	# Set up option buttons options
	for colors in ColorManager.colors:
		$ScrollContainer/VBoxContainer/Color/OptionButton.add_item(tr("COLORS_" + colors[0].to_upper()))
	
	if GameManager.master_language != "n/a":
		$ScrollContainer/VBoxContainer/Language/OptionButton.selected = other_langauges.find(GameManager.master_language.to_upper()) + 1

	$ScrollContainer/VBoxContainer/Color/OptionButton.selected = ColorManager.current_color

	# Connect signals for animations
	for control in [
		%Color,
		%Music,
		%Sound,
		%Home,
		%Title,
		%ScreenShake,
		%Nickname,
		%TutorialButton,
		%ResetButton,
		%HintFlash,
		%Language,
		%HighContrast,
		%ClickMode
	]:
		control.mouse_entered.connect(_on_control_mouse_entered.bind(control))
		control.mouse_exited.connect(_on_control_mouse_exited.bind(control))

	for button in [
		%Home,
		$ScrollContainer/VBoxContainer/ScreenShake/CheckBox,
		%TutorialButton,
		%ResetButton,
		$ScrollContainer/VBoxContainer/HintFlash/CheckBox,
	]:
		button.button_up.connect(_on_button_up.bind(button))
		button.button_down.connect(_on_button_down.bind(button))

	$ScrollContainer/VBoxContainer/ScreenShake/CheckBox.button_pressed = GameManager.screen_shake_on
	$ScrollContainer/VBoxContainer/HintFlash/CheckBox.button_pressed = GameManager.hint_flashing
	$ScrollContainer/VBoxContainer/HighContrast/CheckBox.button_pressed = ColorManager.high_contrast
	$ScrollContainer/VBoxContainer/ClickMode/CheckBox.button_pressed = GameManager.click_mode

	last_sound_feedback = Time.get_ticks_msec() / 1000.0 + 0.5

	$ScrollContainer/VBoxContainer/Music/HSlider.value = db_to_linear(AudioServer.get_bus_volume_db(music_bus_idx))
	$ScrollContainer/VBoxContainer/Sound/HSlider.value = db_to_linear(AudioServer.get_bus_volume_db(sound_bus_idx))

	$ScrollContainer/VBoxContainer/Nickname/LineEdit.text = GameManager.nickname


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("debug"):
		PostHog.enabled = false


func _on_home_pressed() -> void:
	save_settings()
	GameManager.back_to_menu()


## Saves and changes made
func save_settings():
	if nickname_changed:
		var new_nickname: String = $ScrollContainer/VBoxContainer/Nickname/LineEdit.text
		if new_nickname.strip_edges() != "":
			if !CheddaBoards.is_logged_in():
				CheddaBoards.login_anonymous()
				await CheddaBoards.login_success

			GameManager.nickname = new_nickname
			print(GameManager.nickname)
			CheddaBoards.change_nickname(GameManager.nickname)
			FileManager.save_game()
	if settings_changed:
		FileManager.save_settings()


# Animations
func _on_control_mouse_entered(control: Control) -> void:
	var tween = get_tree().create_tween()

	tween.tween_property(control, "offset_transform_scale", Vector2(1, 1.2), 0.1)


func _on_control_mouse_exited(control: Control) -> void:
	var tween = get_tree().create_tween()

	tween.tween_property(control, "offset_transform_scale", Vector2(1, 1), 0.1)


func _on_button_up(button: Button):
	if not button.disabled:
		var tween = get_tree().create_tween()

		tween.tween_property(button, "offset_transform_scale", Vector2(1, 1.2), 0.1)


func _on_button_down(button: Button):
	if not button.disabled:
		var tween = get_tree().create_tween()

		tween.tween_property(button, "offset_transform_scale", Vector2(0.8, 0.8), 0.1)


# Settings signals
func _on_option_button_item_selected(index: int) -> void:
	settings_changed = true
	ColorManager.change_color(index)


func _on_language_item_selected(index: int) -> void:
	settings_changed = true
	
	if index != 0:
		var new_lang = other_langauges[index - 1]
		GameManager.master_language = new_lang

		TranslationServer.set_locale(new_lang.to_lower())
	else:
		GameManager.master_language = "n/a"
		TranslationServer.set_locale(DictionaryManager.current_dict.to_lower())


func _on_check_box_pressed() -> void:
	settings_changed = true
	GameManager.screen_shake_on = $ScrollContainer/VBoxContainer/ScreenShake/CheckBox.button_pressed


func _on_hint_flash_pressed() -> void:
	settings_changed = true
	GameManager.hint_flashing = $ScrollContainer/VBoxContainer/HintFlash/CheckBox.button_pressed


func _on_music_slider_value_changed(value: float) -> void:
	settings_changed = true
	AudioServer.set_bus_volume_db(music_bus_idx, linear_to_db(value))


func _on_sound_slider_value_changed(value: float) -> void:
	settings_changed = true
	AudioServer.set_bus_volume_db(sound_bus_idx, linear_to_db(value))
	var current_time = Time.get_ticks_msec() / 1000.0
	if current_time - last_sound_feedback > sound_feedback_cooldown:
		last_sound_feedback = current_time
		MusicManager.sound_feedback_noise()


func _on_line_edit_text_changed(new_text: String) -> void:
	var lineedit = $ScrollContainer/VBoxContainer/Nickname/LineEdit
	var filtered := ""

	for character in new_text:
		if character in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_":
			filtered += character

	if filtered != new_text:
		var cursor_position: int = lineedit.caret_column
		lineedit.text = filtered
		lineedit.caret_column = min(cursor_position - 1, filtered.length())

	if filtered != GameManager.nickname:
		settings_changed = true
		nickname_changed = true
	else:
		settings_changed = false
		nickname_changed = false


func _on_replay_tutorial_button_pressed() -> void:
	save_settings()
	GameManager.need_tutorial = true
	GameManager.open_level_select()


func _on_reset_button_pressed() -> void:
	$"Dimming Panel".show()
	$ConfirmationDialog.show()


func _on_confirmation_dialog_close_requested() -> void:
	$"Dimming Panel".hide()


func _on_confirmation_dialog_confirmed() -> void:
	$"Dimming Panel".hide()
	FileManager.erase_save_file()


func _on_confirmation_dialog_canceled() -> void:
	$"Dimming Panel".hide()


func _on_high_contrast_pressed() -> void:
	settings_changed = true
	ColorManager.high_contrast = $ScrollContainer/VBoxContainer/HighContrast/CheckBox.button_pressed
	ColorManager.change_color(ColorManager.current_color)


func _on_click_mode_pressed() -> void:
	settings_changed = true
	GameManager.click_mode = $ScrollContainer/VBoxContainer/ClickMode/CheckBox.button_pressed


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			for hbox: HBoxContainer in [%ScreenShake, %HintFlash, %HighContrast, %ClickMode]:
				var checkbox: CheckBox = hbox.get_child(1)
				var mouse_pos = get_global_mouse_position()
				
				if hbox.get_global_rect().has_point(mouse_pos):
					if not checkbox.get_global_rect().has_point(mouse_pos):
						checkbox.press()
						break
