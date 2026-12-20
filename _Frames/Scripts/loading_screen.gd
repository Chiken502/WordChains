extends Control

signal canceled

@onready var status_label := $Control/Status

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	GameManager.load_daily_puzzle(status_label)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func change_status(value : String) -> void:
	status_label.text = value
	status_label.show()
	$Control/HBoxContainer.hide()


func no_wifi():
	status_label.text = tr("GAME_DEFFINITON_ERROR_0")
	status_label.show()
	$Control/Wifi.show()
	$Control/HBoxContainer.hide()


func _on_cancel_pressed() -> void:
	canceled.emit()
	GameManager.open_level_select()
