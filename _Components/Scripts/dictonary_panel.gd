extends Control

signal closed

@onready var progress_bar := $HBoxContainer/ProgressBar

var word : String = "Loading":
	set(value):
		word = value
		$VBoxContainer/HBoxContainer/Word.text = value

var definition : String = "(countable, uncountable) The process by which something is loaded.":
	set(value):
		definition = value
		$VBoxContainer/Deffinition.text = value

var part_of_speech : String = "Noun":
	set(value):
		part_of_speech = value
		$VBoxContainer/HBoxContainer/PartSpeech.text = value

var loading : bool = false:
	set(value):
		loading = value
		progress_bar.visible = value
		if loading:
			$VBoxContainer.hide()
			progress_bar.fill_mode = ProgressBar.FillMode.FILL_BEGIN_TO_END
			progress_bar.value = 0
			start_loading()
		else:
			stop_loading()
			$VBoxContainer.show()

var pronunciation : String = "":
	set(value):
		pronunciation = value
		$VBoxContainer/HBoxContainer/Ipa.text = value

var _tween : Tween = null

func start_loading():
	_tween = get_tree().create_tween().set_loops()
	_tween.tween_property(progress_bar, "value", 100, 0.75)
	_tween.tween_callback(progress_bar.set_fill_mode.bind(ProgressBar.FillMode.FILL_END_TO_BEGIN)).set_delay(0.5)
	_tween.tween_property(progress_bar, "value", 0, 0.75)
	_tween.tween_callback(progress_bar.set_fill_mode.bind(ProgressBar.FillMode.FILL_BEGIN_TO_END)).set_delay(0.5)

func stop_loading():
	if _tween:
		_tween.stop()
		_tween.kill()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if !loading and visible:
				if !get_global_rect().has_point(get_global_mouse_position()):
					closed.emit()
