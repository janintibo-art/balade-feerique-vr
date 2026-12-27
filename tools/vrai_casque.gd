extends Node
# Le jeu dans une vraie seance OpenXR, sans rien simuler de son cote : -- parcours parcours ...
# Sur GitHub, le casque et les manettes sont ceux, virtuels, de Monado (.github/workflows/casque_virtuel.yml).
var m: Node; var j: Joueur; var xr: OpenXRInterface; var rates := 0; var vus := {}; var debut := Time.get_ticks_msec()
func verif(quoi: String, ok: bool) -> void:
	if not ok: rates += 1
	print("   ", "ok   " if ok else "ECHEC", "  ", quoi)
func secondes() -> float: return (Time.get_ticks_msec() - debut) / 1000.0
func attendre(f: Callable, quoi: String, patience := 300.0) -> void:
	var t := secondes()
	while not f.call() and secondes() - t < patience: await get_tree().process_frame
	verif("%s (%.1f s)" % [quoi, secondes() - t], f.call())
func fin() -> void:
	print("== casque virtuel : %s, %.0f s" % ["TOUT BON" if rates == 0 else "%d ECHEC(S)" % rates, secondes()]); get_tree().quit(0 if rates == 0 else 1)
func ecart() -> float: return j.cam.global_position.distance_to(j.base.origin)
func biais() -> float: return absf(wrapf(j.cam.global_transform.basis.get_euler().y - j.base.basis.get_euler().y, -PI, PI))

func _ready() -> void:
	xr = XRServer.find_interface("OpenXR") as OpenXRInterface
	verif("OpenXR demarre avec le jeu", xr != null and xr.is_initialized())
	if xr == null or not xr.is_initialized(): fin(); return
	print("      moteur : ", xr.get_system_info(), ", image par oeil ", xr.get_render_target_size(), ", vues ", xr.get_view_count())
	for s: String in ["session_begun", "session_synchronized", "session_visible", "session_focussed", "session_stopping", "session_loss_pending", "instance_exiting", "pose_recentered"]:
		xr.connect(s, func() -> void: vus[s] = vus.get(s, 0) + 1; print("      annonce %s a %.1f s" % [s, secondes()]))
	xr.user_presence_changed.connect(func(la: bool) -> void: print("      presence du joueur : ", la))
	m = load("res://scenes/main.tscn").instantiate(); add_child(m); j = m.joueur
	verif("le jeu passe en mode casque", j.vr and get_viewport().use_xr)
	await attendre(func() -> bool: return m.etat == 0, "menu affiche")
	await attendre(func() -> bool: return vus.has("session_focussed"), "le casque donne la main au jeu", 60.0)
	await attendre(j.tete_suivie, "tete suivie", 30.0)
	print("      cadence %.0f, choix %s, presence geree : %s" % [xr.display_refresh_rate, xr.get_available_display_refresh_rates(), xr.is_user_presence_supported()])
	for n in ["left_hand", "right_hand"]:
		var t := XRServer.get_tracker(n) as XRPositionalTracker; verif("%s reconnue : %s" % [n, t.profile if t else "absente"], t != null and t.profile.begins_with("/interaction_profiles/"))
		if t: for p in ["aim", "grip"]: var q := t.get_pose(p); verif("%s, pose %s suivie" % [n, p], q != null and q.has_tracking_data)
	await attendre(func() -> bool: return ecart() < 0.25 and biais() < 0.35, "vue recentree sur le joueur", 60.0); await place("menu")
	var vers: Vector3 = m.panneau.global_position - j.cam.global_position; print("      panneau du menu a %.1f m, %.0f degres" % [vers.length(), rad_to_deg((-j.cam.global_transform.basis.z).angle_to(vers))])
	for mode in OS.get_cmdline_user_args():
		m._lancer(mode); await get_tree().process_frame; await attendre(func() -> bool: return m.etat == 1, "%s lance" % mode)
		var n := 0; var t0 := secondes()
		while secondes() - t0 < 12.0 or n < 30: await get_tree().process_frame; n += 1
		print("      %d images en %.1f s, finesse %.2f" % [n, secondes() - t0, get_viewport().scaling_3d_scale]); verif("toujours en jeu, dans le casque", m.etat == 1 and j.vr and get_viewport().use_xr); await place(mode)
	fin()

func place(quoi: String) -> void:
	var b := j.base.affine_inverse(); var g: Vector3 = b * j.manettes[0].global_position; var d: Vector3 = b * j.manettes[1].global_position
	print("      %s : tete a %.0f mm et %.0f degres du siege, mains %.2v et %.2v" % [quoi, ecart() * 1000.0, rad_to_deg(biais()), g, d])
	verif("%s : tete a sa place" % quoi, ecart() < 0.30 and biais() < 0.5); verif("%s : mains devant soi, la gauche a gauche" % quoi, g.x < d.x and g.z < -0.1 and d.z < -0.1 and g.y < 0.2 and g.y > -1.0)
	await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image()
	if im and not im.is_empty(): print("      image ", im.get_size(), " ", im.save_png("res://captures/casque_virtuel_%s.png" % quoi))
