extends ScrollContainer


@onready var content: VBoxContainer = $VBoxContainer
@onready var external_scrollbar: VScrollBar = $"../VScrollBar"

func _ready() -> void:
	var internal_vbar := get_v_scroll_bar()

	external_scrollbar.value_changed.connect(_on_external_scroll)
	internal_vbar.value_changed.connect(_on_internal_scroll)
	
	internal_vbar.changed.connect(_update_scrollbar_bounds)
	_update_scrollbar_bounds.call_deferred()

func _update_scrollbar_bounds() -> void:
	var interanl_vbar := get_v_scroll_bar()
	external_scrollbar.min_value = interanl_vbar.min_value
	external_scrollbar.max_value = interanl_vbar.max_value
	external_scrollbar.page = interanl_vbar.page

func _on_external_scroll(new_value: float) -> void:
	scroll_vertical = int(new_value)

func _on_internal_scroll(new_value: float) -> void:
	external_scrollbar.set_value_no_signal(new_value)
