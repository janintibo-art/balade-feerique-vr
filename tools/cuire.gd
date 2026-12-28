extends SceneTree
# Cuit les decors : bash tools/tout.sh cuire kayak canoe (jamais avec --headless : sans carte graphique, les plantes sortiraient vides)
func _init() -> void:
	for cle in OS.get_cmdline_user_args():
		var t := Time.get_ticks_msec()
		var f = load("res://scripts/fabrique.gd").new()
		var n: Node3D = f.construire(cle)
		var ps := PackedScene.new(); ps.pack(n)
		var e := ResourceSaver.save(ps, "res://mondes/%s.scn" % cle, ResourceSaver.FLAG_COMPRESS)
		print(cle, " : ", n.get_child_count(), " noeuds, erreur ", e, ", ", (Time.get_ticks_msec() - t) / 1000.0, " s")
		n.free()
	quit()
