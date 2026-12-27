extends SceneTree
# Compare deux images zone par zone : -- a.png b.png ... (paires) ; affiche la luminosite et la couleur moyennes
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	for k in range(0, a.size() - 1, 2):
		var p := Image.load_from_file("res://captures/" + a[k]); var q := Image.load_from_file("res://captures/" + a[k + 1]); var out := ""
		for im in [p, q]: im.resize(6, 4, Image.INTERPOLATE_LANCZOS)
		for y in 4:
			var l := "   "
			for x in 6: var c := p.get_pixel(x, y); var d := q.get_pixel(x, y); l += "%3d,%3d,%3d>%3d,%3d,%3d  " % [c.r8, c.g8, c.b8, d.r8, d.g8, d.b8]
			out += l + "\n"
		print(a[k], " > ", a[k + 1], "\n", out)
	quit()
