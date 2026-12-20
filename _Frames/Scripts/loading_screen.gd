extends Control

signal canceled

@onready var status_label := $Control/Status

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	GameManager.load_daily_puzzle(status_label)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_cancel_pressed() -> void:
	canceled.emit()
	GameManager.open_level_select()
