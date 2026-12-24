extends Node


func start_music():
	await get_tree().create_timer(0.5).timeout
	$MusicPlayer/MusicOpener.play()

func stop_music():
	$MusicPlayer.stop()


func error_sound():
	$Error.play()


func connect_sound():
	$Connect.play()


func complete_sound():
	$Complete.play()

func special_complete_sound():
	$CompleteSpecial.play()


func slide_sound():
	$Slide.play()


func sound_feedback_noise():
	$SoundFeedback.play()


func _on_music_opener_finished() -> void:
	$MusicPlayer.play()
