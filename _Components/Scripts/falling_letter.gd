extends RigidBody2D

signal not_highlighted

var letters = [
	## All possible letters
	"A",
	"B",
	"C",
	"D",
	"E",
	"F",
	"G",
	"H",
	"I",
	"J",
	"K",
	"L",
	"M",
	"N",
	"O",
	"P",
	"Q",
	"R",
	"S",
	"T",
	"U",
	"V",
	"W",
	"X",
	"Y",
	"Z",
]
var letter = "" ## Letter that his node represents
var being_dragged = false: ## True if the player is dragging this node
	set(value):
		being_dragged = value
		$ClickModeRing.visible = true if GameManager.click_mode and value else false
var just_released = false:
	set(value):
		if value == true:
			$JustRelesed.start()
		just_released = value
var being_highlighted = false

var collisiion_enabled = true:
	set(value):
		collisiion_enabled = value
		$Area2D/CollisionShape2D.disabled = !value

const COLLISION_THRESHOLD = 20.0 ## Threshold for how big of a collision is need to make a sound.
const MAX_COLLISION_IMPULSE = 100.0 ## Max size of a collision for sound factor calculation
const SOUND_COOLDOWN = 0.1 ## Cooldown between collision sounds
var last_sound_time: float ## Last time (msec) a collision sound was made from this node

var max_stretch: float = 1.4 ## Max stretch value for stretching
var min_squash: float = 0.7 ## Min scale size for stretching
var stretch_factor: float = 0.01 ## Amount that this node stretches per frame
var recovery_speed: float = 15.0 ## How fast node recovers from stretch when still

var ground_collider: StaticBody2D ## Ground body
var game: Control:
	## Game Frame, used for resized signal
	set(value):
		if game:
			game.resized.disconnect(_parent_resized)
		game = value
		game.resized.connect(_parent_resized)


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var high_offset = 3 if ColorManager.high_contrast else 0
	modulate = ColorManager.colors[ColorManager.current_color][1 + high_offset]


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if is_instance_valid(self) and is_instance_valid(ground_collider):
		if global_position.y > ground_collider.global_position.y: # keep above ground plane
			position.y = ground_collider.global_position.y
		elif position.y < -800 and linear_velocity.y < 0: # Prevents form flying off screen
			linear_velocity.y = 0

		$Label.offset_transform_scale = $Label.offset_transform_scale.lerp(
			Vector2.ONE,
			recovery_speed * delta,
		)


## Gets this node ready
func get_ready():
	$Label.text = letter

	self.center_of_mass_mode = CENTER_OF_MASS_MODE_CUSTOM
	$Sprite2D.position = $Label.position
	#var texture = await capture_label_image($Label)
	var texture_path = "res://Letter Images/" + letter + ".res"
	$Sprite2D.texture = load(texture_path)

	make_collision_2d()
	$Sprite2D.position = Vector2.ZERO


# Not used in game. This is a tool function that was used to make "res://Letter Images/..."
func _capture_label_image(label: Label) -> Texture:
	var vp = get_viewport()
	vp.disable_3d = true
	vp.transparent_bg = true
	#vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var original_vp_size = vp.get_visible_rect().size
	vp.size = Vector2i(label.get_rect().size)

	# Duplicate the label so the original isn’t disturbed.
	var label_copy = label.duplicate()
	label_copy.position = Vector2.ZERO # reset position in the viewport
	vp.add_child(label_copy)
	#vp.force_update()
	await get_tree().process_frame
	var texture = vp.get_texture().get_image()

	label_copy.queue_free()
	vp.size = original_vp_size
	vp.transparent_bg = false
	$Sprite2D.hide()

	return ImageTexture.create_from_image(texture)


# Make a collision shape from the image
func make_collision_2d():
	var bitmap = BitMap.new()
	bitmap.create_from_image_alpha($Sprite2D.texture.get_image())

	var polys = bitmap.opaque_to_polygons(Rect2(Vector2.ZERO, $Sprite2D.texture.get_size()), 1)
	for poly in polys:
		var collision_polygon = CollisionPolygon2D.new()
		collision_polygon.polygon = poly
		add_child(collision_polygon)

		#if $Sprite2D.centered:
		#collision_polygon.position = collision_polygon.position - Vector2(bitmap.get_size()/2)
		#collision_polygon.position.x = collision_polygon.position.x - bitmap.get_size().x/2
		#collision_polygon.position.y = collision_polygon.position.y - bitmap.get_size().y/2
		collision_polygon.position = $Label.position #- Vector2(8, 0)

		#if $Sprite2D.position != Vector2.ZERO:
		#collision_polygon.position = $Sprite2D.position
		##$Sprite2D.position = collision_polygon.position
	$Sprite2D.hide()


# handles collision sounds
func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	var current_time = Time.get_ticks_msec() / 1000.0
	if current_time - last_sound_time < SOUND_COOLDOWN:
		return #prevent triggering too often

	for i in range(state.get_contact_count()):
		var impulse = state.get_contact_impulse(i).length()
		if impulse > COLLISION_THRESHOLD:
			last_sound_time = current_time
			var volume_factor = clamp(
				(impulse - COLLISION_THRESHOLD) / (MAX_COLLISION_IMPULSE - COLLISION_THRESHOLD),
				0.0,
				1.0,
			)
			play_collision_sound(volume_factor)
			break


## Plays a collision sound based on a volume factor
func play_collision_sound(volume_factor: float):
	var sound_player = AudioStreamPlayer.new()
	sound_player.stream = preload("res://Audio/Sfx/collision.tres")

	sound_player.volume_db = linear_to_db(volume_factor)
	sound_player.bus = "SFX Bus"

	add_child(sound_player)
	sound_player.play()

	sound_player.connect("finished", sound_player.queue_free)


## Applies stretch to this node based on the nodes velocity
func apply_stretch(velocity: Vector2):
	var speed = velocity.length()
	if speed > 0.1:
		var stretch_amount = clamp(1.0 + (speed * stretch_factor), 1.0, max_stretch)
		var squash_amount = clamp(1.0 / stretch_amount, min_squash, 1.0)

		var dir = velocity.normalized()
		if dir.x > dir.y:
			$Label.offset_transform_scale.x = stretch_amount
			$Label.offset_transform_scale.y = squash_amount
		else:
			$Label.offset_transform_scale.y = stretch_amount
			$Label.offset_transform_scale.x = squash_amount


# More sound stuff. Commented this isn't used in this version
func _on_body_entered(_body: Node) -> void:
	pass
	#if being_dragged:
	#return
	#
	#var forces
	#if body is RigidBody2D:
	#forces = self.linear_velocity.length() + body.linear_velocity.length()
	#else:
	#forces = self.linear_velocity.length()
	#
	## Remap the forces variable to the appropriate volume range
	##(this is a handy function I found online)
	#var audio_volume = -50 + (pow(forces, 1.5) * 5)
	## Set the AudioStreamPlayer's volume accordingly
	#if $AudioStreamPlayer2D.playing:
	#return
	#$AudioStreamPlayer2D.volume_db = clamp(audio_volume, -50, 5)
	#$AudioStreamPlayer2D.play()


# checks if letter is offscreen when game is resized
func _parent_resized():
	if global_position.x > game.size.x:
		game.letter_off_screen(self)
		queue_free()


func _on_just_relesed_timeout() -> void:
	just_released = false
