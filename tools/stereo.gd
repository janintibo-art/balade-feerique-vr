extends Node
# Vrai rendu stereo (deux yeux, multivue) sans casque, avec mesure du temps d'image : -- surechantillonnage mode:s mode:s ...
func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var xr := XRServer.find_interface("Native mobile") as MobileVRInterface
	xr.oversample = float(a[0]); xr.k1 = 0.0; xr.k2 = 0.0; xr.display_to_lens = 4.0; xr.display_width = 13.6; xr.iod = 6.4
	if not xr.initialize(): print("stereo indisponible"); get_tree().quit(); return
	var m = load("res://scenes/main.tscn").instantiate(); add_child(m); var j: Joueur = m.joueur; get_viewport().use_xr = true; j.vr = true
	if OS.get_environment("MSAA") != "": get_viewport().msaa_3d = int(OS.get_environment("MSAA"))
	Engine.max_fps = 0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	while m.etat != 0: await get_tree().process_frame
	print("taille par oeil ", xr.get_render_target_size(), " vues ", xr.get_view_count())
	for k in range(1, a.size()):
		var q := a[k].split(":")
		if q[0] != "menu":
			m._lancer(q[0]); await get_tree().process_frame
			while m.etat != 1: await get_tree().process_frame
			var s := float(q[1])
			if m.bateau: m.bateau.pos = Vector3(m.monde.R.cx(s), m.monde.R.eau_y(s), -s); m.bateau.cap = atan2(-m.monde.R.dcx(s), 1.0)
			else: m.canyon.oeil = Vector3(m.monde.R.cx(s), m.monde.R.eau_y(s) + 1.2, -s); m.canyon.s_min = s - 1.0; while m.canyon.idx < m.monde.R.chutes.size() and m.monde.R.chutes[m.canyon.idx][0] < s: m.canyon.idx += 1
		if OS.get_environment("CADENCE") != "":
			j.cadence = float(OS.get_environment("CADENCE")); await get_tree().create_timer(9.0).timeout
		else: m.monde._t_pc = -1e9 # mesure brute : pas d'ajustement automatique
		for f in OS.get_environment("ESSAI").split(",", false): # mesurer un allegement a la fois : miroir, ombre, lueur, echelle=0.8
			if f == "miroir": for n in m.monde.find_children("Eau*", "MeshInstance3D", true, false): (n.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("miroir", 0.0)
			elif f == "ombre": m.monde.soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; m.monde.soleil.directional_shadow_max_distance = 60.0; RenderingServer.directional_shadow_atlas_set_size(2048, true)
			elif f == "lueur": m.monde.env.glow_enabled = false
			elif f.begins_with("echelle"): get_viewport().scaling_3d_scale = float(f.get_slice("=", 1))
			elif f.begins_with("sans="): # cacher une famille d'objets : sans=Eau, sans=Arbres..., sans=tout
				for n in m.monde.get_node("Decor").get_children(): if n is Node3D and (f == "sans=tout" or String(n.name).begins_with(f.trim_prefix("sans="))): n.visible = false
				if f == "sans=tout": for n in m.get_children(): if n is Node3D and n != j: n.visible = false
				if f == "sans=ciel": m.monde.env.background_mode = Environment.BG_COLOR
		for i in 60: await get_tree().process_frame
		var g := 0.0; var c := 0.0; var pire := 0.0; var n := 240; var t0 := Time.get_ticks_usec()
		for i in n:
			await get_tree().process_frame; var gi := RenderingServer.viewport_get_measured_render_time_gpu(vp); g += gi; pire = maxf(pire, gi); c += RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu()
		var tot := (Time.get_ticks_usec() - t0) / 1000.0 / n
		print("%s : GPU %.2f ms (pire %.2f), CPU rendu %.2f ms, image complete %.2f ms, tris %d, appels %d" % [a[k], g / n, pire, c / n, tot, RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME), RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)])
		await RenderingServer.frame_post_draw
		if OS.get_environment("YEUX") != "" and RenderingServer.get_rendering_device(): # l'image de chaque oeil, cote a cote (rendu PC seulement)
			var rd := RenderingServer.get_rendering_device(); var deux: Image = null; var tx := RenderingServer.texture_get_rd_texture(vp_tex()); var fo := rd.texture_get_format(tx)
			for o in 2:
				var im := Image.create_from_data(fo.width, fo.height, false, Image.FORMAT_RGBA8, rd.texture_get_data(tx, o))
				if deux == null: deux = Image.create(im.get_width() * 2, im.get_height(), false, Image.FORMAT_RGBA8)
				deux.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(im.get_width() * o, 0))
			print("yeux : ", deux.get_size(), " ", deux.save_png("res://captures/yeux_%s.png" % q[0]))
		get_window().get_texture().get_image().save_png("res://captures/st_%s_%s.png" % ["gl" if RenderingServer.get_current_rendering_method() == "gl_compatibility" else "fp", q[0]])
	get_tree().quit()
func vp_tex() -> RID: return get_viewport().get_texture().get_rid()
