extends SceneTree

func _init() -> void:
	print("--- CHECKING ALL GDSCRIPTS FOR PARSE / COMPILE ERRORS ---")
	var dir = DirAccess.open("res://")
	var scripts = find_all_scripts("res://")
	var error_count = 0
	for path in scripts:
		var scr = load(path)
		if scr == null:
			printerr("FAILED TO LOAD: ", path)
			error_count += 1
		elif not scr.can_instantiate() and not (scr is GDScript):
			printerr("INVALID SCRIPT: ", path)
			error_count += 1
		else:
			# try to check if it has compile errors
			if scr is GDScript and scr.reload() != OK:
				printerr("RELOAD FAILED: ", path)
				error_count += 1
	print("Done checking ", scripts.size(), " scripts. Errors: ", error_count)
	quit(error_count)

func find_all_scripts(dir_path: String) -> Array[String]:
	var result: Array[String] = []
	var dir = DirAccess.open(dir_path)
	if not dir:
		return result
	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		if file_name == "." or file_name == ".." or file_name == ".godot" or file_name == "sources":
			file_name = dir.get_next()
			continue
		var full_path = dir_path.path_join(file_name)
		if dir.current_is_dir():
			result.append_array(find_all_scripts(full_path))
		elif file_name.ends_with(".gd"):
			result.append(full_path)
		file_name = dir.get_next()
	return result
