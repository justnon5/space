extends SceneTree
## Optional pre-export step. Only game sound effects are precomputed here.
const Synthesis = preload("res://scripts/sound_synthesis.gd")
const BattleAudio = preload("res://scripts/battle_audio.gd")
const DIR := "res://assets/baked_sfx"

func _initialize() -> void:
	var err := DirAccess.make_dir_recursive_absolute(DIR)
	if err != OK:
		push_error(error_string(err))
		quit(1)
		return
	var offset := Synthesis.Cue.size()
	for i in offset + BattleAudio.Cue.size():
		var clip := Synthesis.render(i) if i < offset else BattleAudio.render(i - offset)
		var name := DIR.path_join("cue_%02d.res" % i)
		err = ResourceSaver.save(clip, name)
		if err != OK:
			push_error("%s  %s" % [name, error_string(err)])
			quit(1)
			return
	print("Sound effects ready: ", offset + BattleAudio.Cue.size())
	quit()
