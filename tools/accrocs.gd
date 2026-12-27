extends Node
const Pilote := preload("res://tools/pilote.gd")
# Cherche les images figees d'une descente en rendu Quest a deux vues : -- parcours [secondes de jeu]
# NEUF=1 : chaque effet doit etre prepare de nouveau par la carte graphique, comme au tout premier lancement dans le casque
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var gardes := []; randomize(); var neuf := randi() % 1000000
	if OS.get_environment("NEUF") != "":
		for f in DirAccess.get_files_at("res://shaders"):
			if f.ends_with(".gdshader"): var s: Shader = load("res://shaders/" + f); s.code += "\nuniform float neuf_%d = 0.0;\n" % neuf; gardes.append(s)
	var xr := XRServer.find_interface("Native mobile") as MobileVRInterface; xr.oversample = 1.0; xr.k1 = 0.0; xr.k2 = 0.0; xr.display_to_lens = 4.0; xr.display_width = 13.6; xr.iod = 6.4
	if not xr.initialize(): print("stereo indisponible"); get_tree().quit(); return
	var m = load("res://scenes/main.tscn").instantiate(); add_child(m); var j: Joueur = m.joueur; get_viewport().use_xr = true; j.vr = true
	Engine.max_fps = 0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var limite := float(a[1]) if a.size() > 1 else 150.0; var avant := Time.get_ticks_usec(); var figees := []; var caches := 0.0; var pire_cache := 0.0; var n := 0; var parti := false; var fini := false; var total := 0.0; var t_menu := 0.0; var suivi := false
	var venus := []; var veille := []; get_tree().node_added.connect(func(x: Node) -> void: if venus.size() < 12: venus.append("%s:%s" % [x.get_class(), x.name]))
	while not fini:
		await get_tree().process_frame
		var t := Time.get_ticks_usec(); var d := (t - avant) / 1000.0; avant = t; n += 1; total += d
		var ou: String = "menu" if not parti else ("%.0f m" % -(m.bateau.pos.z if m.bateau else (m.canyon.oeil.z if m.canyon else 0.0)))
		if d > 9.0:
			if j.fondu > 0.93 or m.etat == 4: caches += d; pire_cache = maxf(pire_cache, d)
			else: figees.append([d, ou + "  " + " ".join(veille + ["|"] + venus)])
		veille = venus.duplicate(); venus.clear()
		if not parti and m.etat == 0 and j.fondu < 0.01:
			t_menu += d
			if t_menu > 1500.0: parti = true; m._lancer(a[0])
		elif parti and m.etat == 1:
			if not suivi:
				suivi = true
				for o: Object in [m.bateau, m.canyon, m.vie, m.course, m.monde]:
					if o: for sg in o.get_signal_list(): if (sg.name as String) in ["choc", "coup_de_pagaie", "envol", "retombee", "plouf", "indice", "pas", "lotus_ouvert", "compte", "porte"]: o.connect(sg.name, (func(_a = 0, _b = 0, _c = 0, _d = 0) -> void: venus.append("!" + sg.name)))
			Engine.time_scale = 5.0; var o: Vector2 = Pilote.bateau(m.bateau, m.course) if m.bateau else Pilote.canyon(m.canyon, m.course, j); m.auto = o; j.ordre_auto = o
			if m.duree > limite: fini = true
		elif parti and m.etat == 3: fini = true
		if total > 50000.0: fini = true
	figees.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0]); var somme := 0.0; for f in figees: somme += f[0]
	print("%s%s : %d images figees visibles, %.0f ms en tout ; derriere le voile : %.0f ms, la pire %.0f ms ; %d images, %.1f s de jeu" % [a[0], " (effets neufs)" if gardes.size() else "", figees.size(), somme, caches, pire_cache, n, m.duree])
	for f in figees.slice(0, 14): print("      %.0f ms a %s" % f)
	get_tree().quit()
