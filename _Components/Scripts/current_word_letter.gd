extends Label

signal letter_changed(node, letter) ## Notifies listeners when the letter has been changed

var scripted_parent: Node2D # See if this is useful or needed

var letter = "A" ## Letter that this node represents
var colliding_body: RigidBody2D ## Falling letter that is colliding

var hinted = false: ## If hinted the letter is highlighted to emphasize a hint
	set(value):
		hinted = value
		$MainParticles/Sprite2D.visible = value


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var high_offset = 3 if ColorManager.high_contrast else 0
	label_settings.font_color = ColorManager.colors[ColorManager.current_color][1 + high_offset]
	label_settings.outline_color = ColorManager.colors[ColorManager.current_color][1 + high_offset]

	$MainParticles.modulate = ColorManager.colors[ColorManager.current_color][1 + high_offset]

	_on_resized()


func change_letter(new_letter: String):
	letter_changed.emit(self, new_letter) # game will check if letter makes a legal word
	#var node = await scripted_parent.word_confirmed
	#if node == self:
	#print("success")
	#text = new_letter.to_upper()
	#letter = new_letter.to_upper()


# Calculates particle position so its always in the center
func _on_resized() -> void:
	$MainParticles.position = size / 2


# handles a falling letter being put into this slot
func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("falling letter"):
		if body.being_dragged || body.just_released:
			var new_letter = body.letter
			colliding_body = body
			letter_changed.emit(self, new_letter)


# if new letter is legal, so we can keep it
func on_word_confirmed(node, new_letter: String):
	if node == self:
		if colliding_body: # Delete falling letter node
			text = new_letter.to_upper()
			letter = new_letter.to_upper()

			colliding_body.queue_free()
			GameManager.total_letters_dragged += 1
			colliding_body = null

			$MainParticles.emitting = true


# Word was not legal
func on_word_not_found(_node):
	MusicManager.error_sound()


# Called when puzzle is completed
func success():
	$MainParticles/FinishedParticles.emitting = true


# Called when undo is used
func flash_undo():
	$MainParticles/UndoParticles.emitting = true

func reset():
	$MainParticles/ResetParticles.emitting = true
