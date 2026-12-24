extends Node2D

var letter_being_dragged: RigidBody2D ## Falling Letter being dragged by the player
var letter_being_highlighted: RigidBody2D
var prev_mouse_pos: Vector2 = Vector2.ZERO ## Mouse position on previous frame
var mouse_velocity: Vector2 = Vector2.ZERO ## Mouse velocity calculated based on last frame

var last_time_dragging = 0

var high_offset = 3 if ColorManager.high_contrast else 0

@onready var click_mode_station: Marker2D = $"../Control/Control2/VBoxContainer/Control/ClickModeStation"
@onready var click_mode_audio: AudioStreamPlayer = $"../clickMode"


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if !GameManager.click_mode:
			if event.pressed:
				var letter = raycast_check() # Check if a letter is under the mouse
				if letter: # if so, start dragging
					letter_being_dragged = letter.get_parent()
					letter_being_dragged.being_dragged = true
			else: # button is released
				if letter_being_dragged:
					if abs(mouse_velocity) > Vector2(0.2, 0.2): # Save mouse velocity in the letter
						letter_being_dragged.linear_velocity = mouse_velocity
					else:
						letter_being_dragged.linear_velocity = Vector2.ZERO # set letter velocity to 0
					letter_being_dragged.being_dragged = false
					GameManager.total_letters_dragged += 1
				letter_being_dragged = null
		else: # Click Mode On
			if event.pressed and letter_being_dragged == null:
				click_mode_audio.play()

				var letter = raycast_check() # Check if a letter is under the mouse
				if letter: # if so, start dragging
					letter_being_dragged = letter.get_parent()
					letter_being_dragged.being_dragged = true
					letter_being_dragged.sleeping = true
					letter_being_dragged.freeze = true
					letter_being_dragged.collisiion_enabled = false
			elif event.pressed and letter_being_dragged != null:
				click_mode_audio.play()

				letter_being_dragged.freeze = false
				letter_being_dragged.collisiion_enabled = true
				
				var mouse_pos = get_global_mouse_position()
				letter_being_dragged.global_position = mouse_pos
				
				letter_being_dragged.rotation = 0.0
				letter_being_dragged.linear_velocity = Vector2.ZERO
				letter_being_dragged.angular_velocity = 0.0
				
				letter_being_dragged.being_dragged = false
				letter_being_dragged.just_released = true
				GameManager.total_letters_dragged += 1

				letter_being_dragged = null

## Checks for a letter under the mouse, to drag
func raycast_check():
	var space_state = get_world_2d().direct_space_state
	var parameters = PhysicsPointQueryParameters2D.new()
	parameters.position = get_global_mouse_position()
	parameters.collide_with_bodies = true
	parameters.collide_with_areas = true
	parameters.collision_mask = 2
	var result = space_state.intersect_point(parameters)
	if result.size() > 0:
		return result[0].collider


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if letter_being_dragged: # Move letter to mouse
		if letter_being_highlighted == letter_being_dragged:
			letter_being_highlighted.modulate = ColorManager.colors[ColorManager.current_color][1 + high_offset]
			letter_being_highlighted = null

		if !GameManager.click_mode:
			var mouse_pos = get_global_mouse_position()
			mouse_velocity = (mouse_pos - prev_mouse_pos) / delta

			if letter_being_dragged.global_position.distance_to(mouse_pos) > 1:
				letter_being_dragged.global_position = mouse_pos
				if letter_being_dragged.has_method("apply_stretch"):
					letter_being_dragged.apply_stretch(mouse_velocity * delta)
			letter_being_dragged.rotation_degrees = lerp(
				letter_being_dragged.rotation_degrees,
				0.0,
				0.2,
			)

			prev_mouse_pos = mouse_pos
			
			last_time_dragging = Time.get_ticks_msec()
		else: # Click Mode On
			letter_being_dragged.global_position = click_mode_station.global_position
			letter_being_dragged.rotation_degrees = lerp(
				letter_being_dragged.rotation_degrees,
				0.0,
				0.2,
			)
	else:
		var letter = raycast_check()
		if letter:
			if letter_being_highlighted != letter.get_parent():
				if letter_being_highlighted:
					letter_being_highlighted.modulate = ColorManager.colors[ColorManager.current_color][1 + high_offset]
				letter_being_highlighted = letter.get_parent()
				letter_being_highlighted.being_highlighted = true
				letter_being_highlighted.modulate = ColorManager.colors[ColorManager.current_color][2 + high_offset]
			
		else:
			if letter_being_highlighted:
				letter_being_highlighted.modulate = ColorManager.colors[ColorManager.current_color][1 + high_offset]
				letter_being_highlighted = null
			
