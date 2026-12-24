extends SceneTree
## Films the game's own title, upright, moving to a song. SONG (file in songs/), BARE=1 leaves only the name, on black.

func _initialize() -> void: _go.call_deferred()
func _go() -> void:
	var tag := "user://test_film_title_%d" % OS.get_process_id()
	Records.folder = tag; TuningStore.save_path = tag + "_t.json"; MusicSettings.save_path = tag + "_m.json"; Options.save_path = tag + "_o.json"
	root.content_scale_size = Vector2i(432, 768)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	var chosen := MusicSettings.new(); chosen.load_saved()
	chosen.song_path = OS.get_environment("SONG"); chosen.save()
	var title := TitleScreen.new()
	root.add_child(title)
	title._list.hide()
	title._list.process_mode = Node.PROCESS_MODE_DISABLED
	if OS.get_environment("BARE") != "":
		RenderingServer.set_default_clear_color(Color.BLACK)
		title._stage._backdrop.hide(); title._shade.hide(); title._hero.hide()
	for i in 60 * 16: await process_frame
	print("song at ", title._stage.music.get("_player").get_playback_position() if title._stage.music.get("_player") != null else -1.0)
	quit()
