extends SceneTree
# Copie des captures en images legeres pour la documentation : -- a.png:nom b.png:nom2 ... (vers docs/captures/<nom>.jpg)
func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var i := Image.load_from_file(ProjectSettings.globalize_path("res://captures/" + a.get_slice(":", 0))); i.convert(Image.FORMAT_RGB8); i.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
		print(a, " : ", i.save_jpg(ProjectSettings.globalize_path("res://docs/captures/%s.jpg" % a.get_slice(":", 1)), 0.86))
	quit()
