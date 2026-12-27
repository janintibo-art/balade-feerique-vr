extends "res://tools/simul_vr.gd"
# La vie d'un vrai casque : absent au lancement, pose sur la table, mis sur la tete, joueur qui s'assoit, menu du systeme, casque retire puis remis ailleurs
func tete_a(p: Vector3, lacet: float) -> void:
	tete = p; regard = lacet; tr.head.set_pose("default", Transform3D(Basis(Vector3.UP, lacet), p), Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
func glisser(p: Vector3, lacet: float, duree: float) -> void:
	var p0 := tete; var l0 := regard; var t := 0.0
	while t < duree: await get_tree().process_frame; t += get_process_delta_time(); var k := smoothstep(0.0, 1.0, t / duree); tete_a(p0.lerp(p, k), lerp_angle(l0, lacet, k))
func attends(s: float) -> void: await get_tree().create_timer(s).timeout
func ecart() -> float: return j.cam.global_position.distance_to(j.base.origin)
func biais() -> float: return absf(wrapf(j.cam.global_transform.basis.get_euler().y - j.base.basis.get_euler().y, -PI, PI))
func place(quoi: String) -> void: verif("%s (ecart %.0f mm, %.0f degres)" % [quoi, ecart() * 1000.0, rad_to_deg(biais())], ecart() < 0.06 and biais() < 0.06)

func _ready() -> void:
	debut = Time.get_ticks_msec()
	for n in ["left_hand", "right_hand"]:
		var t := XRControllerTracker.new(); t.name = n; t.hand = XRPositionalTracker.TRACKER_HAND_LEFT if n == "left_hand" else XRPositionalTracker.TRACKER_HAND_RIGHT; XRServer.add_tracker(t); tr[n] = t
	m = load("res://scenes/main.tscn").instantiate(); add_child(m); j = m.joueur; j.vr = true; Engine.max_fps = 90
	await attendre(func() -> bool: return m.etat == 0, "menu affiche"); await images(10)
	var inconnus := j.ECOUTE.keys().filter(func(s: String) -> bool: return not ClassDB.class_has_signal("OpenXRInterface", s) or not j.has_method(j.ECOUTE[s]))
	verif("les %d annonces du casque existent dans cette version de Godot %s" % [j.ECOUTE.size(), "" if inconnus.is_empty() else str(inconnus)], inconnus.is_empty())
	verif("la presence du joueur est demandee au casque", ProjectSettings.get_setting("xr/openxr/extensions/user_presence") == true)
	verif("casque pas encore suivi : la vue attend", not j.tete_suivie() and j.recentre_a_faire > 0)
	var h := XRPositionalTracker.new(); h.name = "head"; h.type = XRServer.TRACKER_HEAD; XRServer.add_tracker(h); tr["head"] = h
	tete_a(Vector3(0.9, 0.74, -1.2), 2.1); await images(6); place("casque pose sur la table")
	await attends(0.8); await glisser(Vector3(0.2, 1.66, 0.3), -0.8, 1.0); print("      casque mis : ecart %.0f mm, %.0f degres" % [ecart() * 1000.0, rad_to_deg(biais())])
	await attends(2.4); place("le menu revient devant le joueur")
	await glisser(Vector3(0.2, 1.62, 0.3), 1.2, 0.8); await attends(2.0); verif("regarder autour de soi ne recentre rien", biais() > 1.8); await glisser(Vector3(0.2, 1.66, 0.3), -0.8, 0.6)
	await glisser(tete, regard + 0.65, 0.4); await cliquer(1, "kayak"); await attendre(func() -> bool: return m.etat == 1, "kayak lance"); await images(5)
	verif("la carte de gauche ne tourne pas le bateau (%.0f degres)" % rad_to_deg(biais()), ecart() < 0.03 and absf(biais() - 0.65) < 0.03); await glisser(tete, regard - 0.65, 0.4); place("debout, au depart")
	await attends(1.5); await glisser(Vector3(0.25, 1.21, 0.15), -0.8, 0.9); print("      assis : ecart %.0f mm" % (ecart() * 1000.0)); await attends(2.4); place("assis, les yeux reviennent a la bonne hauteur")
	j._depuis = 60.0; var d0 := j.decal; await glisser(Vector3(0.65, 0.95, 0.0), -0.5, 0.8); await attends(3.0); verif("se pencher vers l'eau ne deplace rien", j.decal.is_equal_approx(d0)); await glisser(Vector3(0.25, 1.21, 0.15), -0.8, 0.8)
	j._couvert(); await images(3); verif("menu du systeme : la partie se met en pause", m.etat == 2); d0 = j.decal; j._remis(); await attends(1.2); verif("rien ne bouge au retour", j.decal.is_equal_approx(d0) and m.etat == 2)
	await cliquer(0, "reprendre"); await images(4); verif("la balade reprend", m.etat == 1)
	d0 = j.decal; j._presence(false); await attends(0.3); j._presence(true); await attends(1.0); verif("remonter le casque sur son nez n'arrete rien", m.etat == 1 and j.decal.is_equal_approx(d0))
	j._presence(false); await attends(0.9); verif("casque retire : pause", m.etat == 2); await glisser(Vector3(1.4, 0.8, 0.9), 2.6, 0.8); await attends(0.5)
	j._presence(true); await glisser(Vector3(-0.5, 1.24, 0.7), 1.5, 1.0); await attends(2.4); place("casque remis, assis ailleurs")
	var av := -j.cam.global_transform.basis.z; var vers: Vector3 = (m.panneau.boutons[0].noeud as Node3D).global_position - j.cam.global_position; vers.y = 0.0; av.y = 0.0
	verif("le panneau de pause est devant (%.0f degres)" % rad_to_deg(av.angle_to(vers)), av.angle_to(vers) < 0.12); await photo("casque", 0)
	await cliquer(1, "reprendre"); await images(4); verif("la balade reprend encore", m.etat == 1)
	j._demande(); await glisser(tete, 0.9, 0.4); await images(4)
	print("== casque : %s, %.0f s reelles" % ["TOUT BON" if rates == 0 else "%d ECHEC(S)" % rates, (Time.get_ticks_msec() - debut) / 1000.0]); j._fermer(); await attends(3.0); print("   ECHEC  fermeture depuis le tableau de bord"); get_tree().quit()
