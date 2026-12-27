extends Node3D
# Cherche les reglages de lumiere Quest qui se rapprochent le plus de l'image PC : -- monde vues... (references captures/ref_<monde>_<k>.png)
# TEINTE=1 : part des reglages deja en place et ne cherche que la couleur
func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var a := OS.get_cmdline_user_args(); Monde.mobile = true; Monde.niveau = 2
	var m := Monde.new(); add_child(m); m.charger(a[0])
	var cam := Camera3D.new(); cam.fov = 80; cam.far = 4000; cam.near = 0.05; add_child(cam); cam.current = true
	var vues := []; var refs := []
	for k in range(1, a.size()):
		var q := a[k].split_floats(":"); vues.append(q)
		refs.append(reduit(Image.load_from_file("res://captures/ref_%s_%d.png" % [a[0], k])))
	for i in 20: await get_tree().process_frame
	var reg := {"sol": [1.0, 1.0, 0.0, 1.0], "feuillage": [1.0, 1.0, 0.0, 1.0], "eau": [1.0, 1.0, 0.0, 1.0]}
	var teinte := OS.get_environment("TEINTE") != ""
	if teinte:
		for fam in reg:
			reg[fam] = (Monde.REGLAGES_QUEST[a[0]][fam] as Array).duplicate()
			while reg[fam].size() < 7: reg[fam].append(1.0)
	for fam in reg: m.regler_quest(fam, reg[fam])
	var meilleur: float = await erreur(m, cam, vues, refs); var depart := meilleur; var essais := 0; var t0 := Time.get_ticks_msec()
	for tour in 3:
		var pas := ([1.22, 1.12, 1.06][tour] if teinte else [1.35, 1.18, 1.08][tour]) as float
		for fam in ["sol", "feuillage", "eau"]:
			for p in ([4, 5, 6] if teinte else (range(4) if fam == "eau" else range(3))):
				for sens in [1, -1]:
					while Time.get_ticks_msec() - t0 < 42000:
						var r: Array = reg[fam].duplicate()
						if p == 2: r[2] = clampf(r[2] + sens * 0.05 * (pas - 1.0) / 0.35, 0.0, 0.5)
						else: r[p] = clampf(r[p] * (pas if sens > 0 else 1.0 / pas), 0.3, 3.0)
						if r == reg[fam]: break
						m.regler_quest(fam, r); var e: float = await erreur(m, cam, vues, refs); essais += 1
						if e < meilleur - 0.02: meilleur = e; reg[fam] = r
						else: m.regler_quest(fam, reg[fam]); break
	for fam in reg: m.regler_quest(fam, reg[fam])
	for k in vues.size():
		place(m, cam, vues[k])
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://captures/q_%s_%d.png" % [a[0], k + 1])
	var s := ""
	for fam in reg: s += "\"%s\": [%s], " % [fam, ", ".join(reg[fam].map(func(v: float) -> String: return "%.3f" % v if v < 0.2 else "%.2f" % v))]
	print("\"%s\": {%s},   # ecart %.1f -> %.1f en %d essais" % [a[0], s.trim_suffix(", "), depart, meilleur, essais])
	get_tree().quit()

func reduit(im: Image) -> Image:
	im.convert(Image.FORMAT_RGBF); im.resize(24, 14, Image.INTERPOLATE_TRILINEAR); return im

func place(m: Monde, cam: Camera3D, q: PackedFloat64Array) -> void:
	var s: float = q[0]; cam.position = Vector3(m.R.cx(s) + q[1], m.R.eau_y(s) + q[2], -s)
	cam.rotation = Vector3(deg_to_rad(q[4]), atan2(-m.R.dcx(s), 1.0) + deg_to_rad(q[3]), 0)

func erreur(m: Monde, cam: Camera3D, vues: Array, refs: Array) -> float:
	var som := 0.0; var nb := 0
	for k in vues.size():
		place(m, cam, vues[k]); await get_tree().process_frame; await RenderingServer.frame_post_draw
		var im := reduit(get_viewport().get_texture().get_image()); var rf: Image = refs[k]
		for y in 14:
			for x in 24:
				var c := im.get_pixel(x, y); var d := rf.get_pixel(x, y)
				som += absf(c.r - d.r) + absf(c.g - d.g) + absf(c.b - d.b); nb += 3
	return som / nb * 255.0
