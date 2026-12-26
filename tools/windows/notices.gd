extends SceneTree
## Ship the notices for the engine used for this build alongside the game.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Provide a destination directory after --")
		quit(1)
		return
	var out := FileAccess.open(args[0].path_join("CREDITS.txt"), FileAccess.WRITE)
	if not out:
		push_error(error_string(FileAccess.get_open_error()))
		quit(1)
		return
	out.store_line("Starfleet Drift  /  卡尔德拉协定")
	out.store_line("基于 justnon5/space 的 branch-windows 分支 V5.1。原作、美术、配乐与项目资料的署名沿用原工程。")
	out.store_line("https://github.com/justnon5/space/tree/branch-windows\n")
	for path in ["res://assets/sky/SOURCES.md", "res://assets/materials/SOURCES.md"]:
		out.store_line(FileAccess.get_file_as_string(path))
	out.store_line("\nGodot Engine " + str(Engine.get_version_info().string))
	out.store_line("https://godotengine.org/license/\n")
	out.store_line(Engine.get_license_text())
	out.store_line("\nThird-party components distributed with Godot\n")
	for item in Engine.get_copyright_info():
		out.store_line(item.name)
		for section in item.parts:
			out.store_line("  License: " + section.license)
			for credit in section.copyright:
				out.store_line("  " + credit)
		out.store_line("")
	var licenses := Engine.get_license_info()
	for key in licenses:
		out.store_line("\n" + key + "\n")
		out.store_line(licenses[key])
	out.close()
	quit()
