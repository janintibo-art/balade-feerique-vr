extends SceneTree
# planche : assemble des captures en une planche (2 colonnes) : -- sortie.jpg a.png b.png ...
func _init() -> void:
	var a := OS.get_cmdline_user_args(); var n := a.size() - 1; var w := 960; var h := 540
	var o := Image.create(w * 2, h * int(ceil(n / 2.0)), false, Image.FORMAT_RGB8)
	for k in n:
		var i := Image.load_from_file(ProjectSettings.globalize_path("res://captures/" + a[k + 1])); i.convert(Image.FORMAT_RGB8); i.resize(w, h, Image.INTERPOLATE_LANCZOS)
		o.blit_rect(i, Rect2i(0, 0, w, h), Vector2i((k % 2) * w, (k / 2) * h))
	o.save_jpg(ProjectSettings.globalize_path("res://captures/" + a[0]), 0.9); quit()
