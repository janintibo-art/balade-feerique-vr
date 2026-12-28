extends Node
# Pause, consignes, fenetre quittee, casque retire pendant le chargement : l'eau attend avec le bateau, rien ne demarre sans le joueur.
var m: Node; var rates := 0
func verif(quoi: String, ok: bool) -> void:
	if not ok: rates += 1
	print("   ", "ok   " if ok else "ECHEC", "  ", quoi)
func images(n: int) -> void: for i in n: await get_tree().process_frame
func attendre(e: int) -> void:
	var t := Time.get_ticks_msec()
	while m.etat != e and Time.get_ticks_msec() - t < 15000: await get_tree().process_frame
## Plus grand desaccord entre l'horloge de l'eau que l'on voit et celle du bateau, pendant quelques secondes de jeu.
func desaccord(secondes: float) -> float:
	var t0: float = m.duree; var pire := 0.0; var debut := Time.get_ticks_msec()
	while m.duree - t0 < secondes and Time.get_ticks_msec() - debut < 12000: await get_tree().process_frame; pire = maxf(pire, absf(m.monde.temps - (m.bateau.temps if m.bateau else m.canyon.temps)))
	return pire
func boutons() -> Array: return m.panneau.boutons.map(func(b: Dictionary) -> String: return b.id)

func _ready() -> void:
	Engine.max_fps = 0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	m = load("res://scenes/main.tscn").instantiate(); add_child(m); await attendre(0); await images(5)
	m._lancer("rafting_x"); await attendre(1); await images(3)
	verif("premier depart : %.1f s pour lire" % m.course.attente, m.course.attente > 10.0 and m.bulle.text.contains("5 secondes"))
	Engine.time_scale = 6.0
	while m.course.attente > 3.3: await get_tree().process_frame
	verif("la consigne est encore la juste avant le decompte", m.bulle.visible and m.bulle.text.contains("5 secondes"))
	while not m.course.parti: await get_tree().process_frame
	Engine.time_scale = 1.0; verif("l'eau et le bateau d'accord (%.4f s)" % await desaccord(1.0), await desaccord(1.0) < 0.0005)
	m._notification(NOTIFICATION_APPLICATION_FOCUS_OUT); await images(3); verif("fenetre quittee : pause, et le panneau est la", m.etat == 2 and is_instance_valid(m.panneau) and m.panneau.is_inside_tree() and m.panneau.is_node_ready())
	var t0: float = m.monde.temps; var c0: float = m.course.chrono; await get_tree().create_timer(1.2).timeout; verif("l'eau et le chrono attendent", m.monde.temps == t0 and m.course.chrono == c0)
	verif("aide au pilotage proposee en bateau", boutons().has("aide")); m._notification(NOTIFICATION_APPLICATION_FOCUS_IN); await images(3); verif("la partie attend le joueur", m.etat == 2)
	m._fermer_pause(); verif("apres la pause, toujours d'accord (%.4f s)" % await desaccord(1.0), await desaccord(1.0) < 0.0005)
	m._pause(); await images(2); m._choix("recommencer"); await attendre(4); await attendre(1); await images(3); verif("en recommencant, le depart ne traine pas", m.course.attente < 4.0); t0 = m.monde.temps; await get_tree().create_timer(0.3).timeout; verif("et l'eau coule", m.monde.temps > t0 + 0.2)
	m._lancer("kayak"); await attendre(1); await images(10); m._pause(); await images(10); m._fermer_pause(); await images(2); verif("le conseil interrompu revient", m.bulle.visible and m.bulle.text.contains("lotus"))
	var d: float = m.bulle.global_position.distance_to(m.joueur.cam.global_position); m.joueur.ordre_auto = Vector2(0, 1); await get_tree().create_timer(2.0).timeout; verif("il garde sa distance en avancant (%.2f m, puis %.2f m)" % [d, m.bulle.global_position.distance_to(m.joueur.cam.global_position)], m.bulle.global_position.distance_to(m.joueur.cam.global_position) > 2.2); m.joueur.ordre_auto = Vector2.ZERO
	m._lancer("canyoning_x"); await images(2); m._casque(false); await attendre(2); await images(3); verif("casque retire pendant le chargement : depart en pause", m.etat == 2 and m.course.chrono == 0.0 and not m.course.parti)
	verif("pas d'aide au pilotage a pied", not boutons().has("aide")); m._fermer_pause(); await images(2); verif("et la partie commence au retour", m.etat == 1)
	m.sons.regler("rapide", 0.5); m.sons.regler("corde", 0.5); m._menu(); await attendre(0); await images(2); verif("le grondement et la corde se taisent au menu", not m.sons.boucles.rapide.playing and not m.sons.boucles.corde.playing)
	print("== pause : ", "TOUT BON" if rates == 0 else "%d ECHEC(S)" % rates); get_tree().quit(0 if rates == 0 else 1)
