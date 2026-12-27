extends Node3D
## Balade feerique VR : chef d'orchestre (menu, chargement, balades, pause, fin).
enum Etat {MENU, JEU, PAUSE, FIN, CHARGE}
var etat := Etat.CHARGE
var mode := ""
var joueur: Joueur
var sons: Sons
var monde: Monde
var vie: Vie
var bateau: Embarcation
var pagayeur: Pagayeur
var canyon: Canyon
var panneau: Panneau
var decor_menu: Node3D
var bulle: Label3D
var bulle_t := 0.0
var bulle_fond: MeshInstance3D
var duree := 0.0
var porte: Node3D
var reglages := {"tunnel": true, "aide": true}
var auto := Vector2.ZERO       # pilotage automatique (captures et essais)
const SAUVEGARDE := "user://reglages.cfg"

func _ready() -> void:
	Monde.mobile = OS.has_feature("mobile") or OS.get_environment("MOBILE") == "1"
	if Monde.mobile and OS.get_model_name().contains("3"): Monde.niveau = 2
	_lire_reglages()
	joueur = Joueur.new(); add_child(joueur)
	sons = Sons.new(); add_child(sons)
	if joueur.demarrer_vr(): print("Balade feerique : casque VR actif")
	else: print("Balade feerique : pas de casque, mode ecran")
	bulle = Panneau.texte("", 0.066, Color(1, 0.98, 0.92), 2.5, 6); add_child(bulle); bulle.visible = false
	bulle_fond = Panneau.plaque(Vector2(1, 1), null, Color(0.07, 0.07, 0.19, 0.62)); bulle_fond.position.z = -0.012; (bulle_fond.material_override as ShaderMaterial).render_priority = 18; bulle.add_child(bulle_fond)
	joueur.tunnel_actif = reglages.tunnel
	var a := OS.get_cmdline_user_args(); var i := a.find("--mode")
	if a.has("--verif"): _verifier()
	elif i >= 0 and i + 1 < a.size(): _lancer(a[i + 1])
	else: _menu()

## Ouvre le menu puis chaque balade quelques secondes, et quitte : sert a controler le jeu une fois emballe.
func _verifier() -> void:
	var bons := 0
	for m in ["menu"] + Biomes.ORDRE:
		if m == "menu": _menu()
		else: auto = Vector2(0, 1); _lancer(m)
		var t := 0.0
		while t < 3.0:
			await get_tree().process_frame
			if etat != Etat.CHARGE: t += get_process_delta_time()
		var ok: bool = monde != null and monde.get_node("Decor").get_child_count() > 100 and (m == "menu" or bateau != null or canyon != null) and sons.musique.stream != null
		bons += int(ok); print("VERIF ", m, " : ", "ok" if ok else "ECHEC", ", ", monde.get_node("Decor").get_child_count(), " elements")
	print("VERIF ", "TOUT BON" if bons == 5 else "ECHEC"); get_tree().quit(0 if bons == 5 else 1)

func _lire_reglages() -> void:
	var c := ConfigFile.new()
	if c.load(SAUVEGARDE) == OK:
		for k in reglages: reglages[k] = c.get_value("jeu", k, reglages[k])

func _ecrire_reglages() -> void:
	var c := ConfigFile.new()
	for k in reglages: c.set_value("jeu", k, reglages[k])
	c.save(SAUVEGARDE)

# ------------------------------------------------------------------ chargements
func _noir() -> void:
	joueur.fondu_cible = 1.0
	while joueur.fondu < 0.999: await get_tree().process_frame

func _nettoyer() -> void:
	for n in [bateau, pagayeur, canyon, panneau, decor_menu, vie, porte]:
		if is_instance_valid(n): n.queue_free()
	bateau = null; pagayeur = null; canyon = null; panneau = null; decor_menu = null; vie = null; porte = null

func _charger(cle: String) -> void:
	if monde == null or monde.cle != cle:
		if monde: monde.queue_free(); monde = null
		joueur.attente.visible = true
		await get_tree().process_frame
		var ch := "res://mondes/%s.scn" % cle
		ResourceLoader.load_threaded_request(ch)
		while ResourceLoader.load_threaded_get_status(ch) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: await get_tree().process_frame
		monde = Monde.new(); add_child(monde); monde.charger(cle)
		var pts := []
		for m in get_tree().get_nodes_in_group("embrun"): if monde.is_ancestor_of(m): pts.append(m.global_position)
		sons.brancher_cascades(pts); sons.ambiance(cle)
	vie = Vie.new(); add_child(vie); vie.preparer(monde); vie.lotus_ouvert.connect(_lotus); joueur.attente.visible = false

func _menu() -> void:
	etat = Etat.CHARGE; await _noir(); _nettoyer(); mode = ""; bulle.visible = false; joueur.tunnel = 0.0
	await _charger("kayak")
	decor_menu = Node3D.new(); add_child(decor_menu)
	var s := 26.0; var R := monde.R; var p := Vector3(R.cx(s), R.eau_y(s), -s); var cap := atan2(-R.dcx(s), 1.0)
	decor_menu.global_transform = Transform3D(Basis(Vector3.UP, cap), p)
	decor_menu.add_child(Formes.ponton())
	for q in [[Formes.kayak(), Vector3(-2.9, 0.02, -0.9), 0.12], [Formes.canoe(), Vector3(3.0, 0.02, -1.0), -0.10], [Formes.raft(), Vector3(4.9, 0.02, 0.6), -0.35]]:
		var n: Node3D = q[0]; n.position = q[1]; n.rotation.y = q[2]; decor_menu.add_child(n)
	joueur.placer(Transform3D(Basis(Vector3.UP, cap), decor_menu.global_transform * Vector3(0, 0.44 + 1.60, 0.55)))
	joueur.recentrer()
	_panneau_menu(); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	joueur.fondu_cible = 0.0; etat = Etat.MENU

func _panneau_menu() -> void:
	panneau = Panneau.new(); add_child(panneau); panneau.global_transform = Transform3D(joueur.base.basis, joueur.base.origin)
	var bi := Biomes.tous(); var rayon := 2.35
	for k in 4:
		var cle: String = Biomes.ORDRE[k]; var a := deg_to_rad((k - 1.5) * 25.5); var t := Transform3D(Basis(Vector3.UP, -a), Vector3(sin(a) * rayon, -0.02, -cos(a) * rayon))
		panneau.bouton(cle, bi[cle].titre, t, Vector2(0.98, 1.22), load("res://assets/vignettes/%s.jpg" % cle), "%s\n%s" % [bi[cle].lieu, bi[cle].ambiance])
	var fo := Panneau.plaque(Vector2(2.35, 0.50), null, Color(0.10, 0.08, 0.24, 0.62)); fo.position = Vector3(0, 0.925, -2.62); (fo.material_override as ShaderMaterial).render_priority = 18; panneau.add_child(fo)
	var ti := Panneau.texte("Balade féerique", 0.25, Color(1.0, 0.93, 0.80), 0.0, 14); ti.position = Vector3(0, 0.99, -2.6); panneau.add_child(ti)
	var st := Panneau.texte("Choisissez votre balade" + ("" if joueur.vr else "  ·  clic : choisir  ·  clic droit : regarder"), 0.066, Color(1.0, 0.90, 0.82)); st.position = Vector3(0, 0.775, -2.6); panneau.add_child(st)
	var bas := [["tunnel", _txt("tunnel")], ["aide", _txt("aide")], ["recentrer", "Recentrer"], ["quitter", "Quitter"]]
	for k in 4:
		var a := deg_to_rad((k - 1.5) * 17.0); panneau.bouton(bas[k][0], bas[k][1], Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, -0.35), Vector3(sin(a) * 2.05, -0.80, -cos(a) * 2.05)), Vector2(0.58, 0.15))
	panneau.choisi.connect(_choix)

func _txt(k: String) -> String:
	if k == "tunnel": return "Tunnel de confort : " + ("oui" if reglages.tunnel else "non")
	return "Aide au pilotage : " + ("oui" if reglages.aide else "non")

func _lancer(m: String) -> void:
	etat = Etat.CHARGE; await _noir(); _nettoyer(); mode = m; duree = 0.0
	await _charger(m)
	var R := monde.R; var sp := R.longueur - 12.0
	porte = Formes.porte(5.2 if m != "canyoning" else 4.0, vie_couleur()); add_child(porte); porte.position = Vector3(R.cx(sp), R.eau_y(sp) + 1.6, -sp); porte.rotation.y = atan2(-R.dcx(sp), 1.0)
	if m == "canyoning":
		canyon = Canyon.new(); add_child(canyon); canyon.preparer(R, joueur, 6.0); canyon.temps = monde.temps
		canyon.plouf.connect(_plouf); canyon.indice.connect(_dire); canyon.pas.connect(func() -> void: sons.jouer("pagaie%d" % (1 + randi() % 3), null, 0.13, randf_range(0.8, 1.1)))
		canyon.actualiser(0.001)
	else:
		bateau = Embarcation.new(); add_child(bateau); bateau.preparer(m, R, 6.0); bateau.temps = monde.temps; bateau.assistance = 1.0 if reglages.aide else 0.0
		pagayeur = Pagayeur.new(); add_child(pagayeur); pagayeur.preparer(bateau, joueur)
		bateau.choc.connect(_choc); bateau.coup_de_pagaie.connect(_coup); joueur.placer(bateau.yeux())
	joueur.recentrer()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if not joueur.vr and auto == Vector2.ZERO else Input.MOUSE_MODE_VISIBLE
	joueur.fondu_cible = 0.0; etat = Etat.JEU
	var gestes := {
		"kayak": "Tenez la pagaie à deux mains et plongez les pales de chaque côté\n(ou poussez le stick gauche pour vous laisser porter)", "canoe": "Une main en haut, une main en bas : plongez la pale et tirez l'eau\n(ou poussez le stick gauche pour vous laisser porter)",
		"rafting": "Une rame dans chaque main : levez les poignées, poussez, recommencez\n(ou poussez le stick gauche pour vous laisser porter)", "canyoning": "Avancez au stick gauche, tournez au stick droit.\nDans les bassins, nagez avec les bras"}
	var clavier := "Z Q S D ou les flèches pour %s, la souris pour regarder, Échap pour le menu" % ("marcher et nager" if m == "canyoning" else "pagayer")
	_dire((gestes[m] if joueur.vr else clavier) + "\nSuivez la lumière et éveillez les lotus", 9.0)

func vie_couleur() -> Color: return {"kayak": Color(1.0, 0.70, 0.80), "canoe": Color(0.55, 0.95, 1.0), "rafting": Color(1.0, 0.80, 0.42), "canyoning": Color(0.62, 1.0, 0.86)}[mode]

# ------------------------------------------------------------------ evenements
func _choix(id: String) -> void:
	sons.jouer("valider", null, 0.55)
	match id:
		"kayak", "canoe", "rafting", "canyoning": _lancer(id)
		"tunnel": reglages.tunnel = not reglages.tunnel; joueur.tunnel_actif = reglages.tunnel; panneau.renommer(id, _txt(id)); _ecrire_reglages()
		"aide":
			reglages.aide = not reglages.aide; panneau.renommer(id, _txt(id)); _ecrire_reglages()
			if bateau: bateau.assistance = 1.0 if reglages.aide else 0.0
		"recentrer": joueur.recentrer()
		"quitter": get_tree().quit()
		"reprendre": _fermer_pause()
		"recommencer": _lancer(mode)
		"menu": _menu()

func _pause() -> void:
	etat = Etat.PAUSE; bulle.visible = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_petit_panneau("Pause", "", [["reprendre", "Reprendre la balade"], ["recommencer", "Recommencer"], ["menu", "Changer de balade"], ["recentrer", "Recentrer la vue"], ["tunnel", _txt("tunnel")], ["aide", _txt("aide")]])

func _petit_panneau(titre: String, sous: String, liste: Array) -> void:
	panneau = Panneau.new(); add_child(panneau)
	var cy := joueur.cam.global_transform.basis.get_euler().y; panneau.global_transform = Transform3D(Basis(Vector3.UP, cy), joueur.cam.global_position)
	var h := 0.30 + 0.175 * liste.size() + (0.22 if sous != "" else 0.0); var f := Panneau.plaque(Vector2(1.10, h), null, Color(0.07, 0.07, 0.19, 0.72)); f.position = Vector3(0, 0, -1.72); (f.material_override as ShaderMaterial).render_priority = 18; panneau.add_child(f)
	var y := h * 0.5 - 0.13; var t := Panneau.texte(titre, 0.12, Color(1.0, 0.92, 0.78)); t.position = Vector3(0, y, -1.70); panneau.add_child(t); y -= 0.16
	if sous != "": var u := Panneau.texte(sous, 0.055, Color(1.0, 0.93, 0.88), 0.98); u.position = Vector3(0, y - 0.05, -1.70); panneau.add_child(u); y -= 0.22
	for b in liste: panneau.bouton(b[0], b[1], Transform3D(Basis(), Vector3(0, y, -1.69)), Vector2(0.92, 0.145)); y -= 0.172
	panneau.choisi.connect(_choix)

func _fermer_pause() -> void:
	if panneau: panneau.queue_free(); panneau = null
	etat = Etat.JEU
	if not joueur.vr: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _finir() -> void:
	etat = Etat.FIN; bulle.visible = false; sons.jouer("fin", null, 0.8); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var m := int(duree / 60.0); var t := ("%d min %02d s" % [m, int(duree) % 60]) if m > 0 else "%d s" % int(duree)
	_petit_panneau("Belle balade !", "%d lotus éveillés sur %d\n%s au fil de l'eau" % [vie.ouverts, vie.lotus.size(), t], [["menu", "Choisir une autre balade"], ["recommencer", "Refaire cette balade"]])

func _lotus(n: int, _total: int, ou: Vector3) -> void:
	sons.note(monde.cle, n - 1, ou)
	for k in 2: joueur.vibrer(k, 0.2, 0.08)

func _choc(f: float) -> void:
	sons.jouer("choc", null, 0.3 + 0.6 * f, randf_range(0.85, 1.1)); for k in 2: joueur.vibrer(k, 0.4 + 0.6 * f, 0.12)

func _coup(k: int, f: float, ou: Vector3) -> void:
	sons.jouer("pagaie%d" % (1 + randi() % 3), ou, 0.35 + 0.5 * f, randf_range(0.9, 1.12)); pagayeur.eclabousser(k, ou); joueur.vibrer(k if mode == "rafting" else (0 if ou.dot(bateau.droite()) < bateau.pos.dot(bateau.droite()) else 1), 0.25 + 0.4 * f, 0.07)

func _plouf(f: float, ou: Vector3) -> void:
	if f < 0.1: sons.jouer("clic", null, 0.5); return
	sons.jouer("plouf", null, 0.35 + 0.6 * f, randf_range(0.92, 1.05))
	for k in 2: joueur.vibrer(k, f, 0.25)
	var p := GPUParticles3D.new(); p.amount = 70; p.lifetime = 1.3; p.one_shot = true; p.explosiveness = 0.92; add_child(p); p.global_position = ou
	var pm := ParticleProcessMaterial.new(); pm.direction = Vector3.UP; pm.spread = 38.0; pm.initial_velocity_min = 1.5; pm.initial_velocity_max = 5.5 * f + 1.0; pm.gravity = Vector3(0, -8, 0); pm.scale_min = 0.5; pm.scale_max = 2.4; pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 0.5; p.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(0.09, 0.09); var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.albedo_texture = load("res://assets/halo.png"); sm.albedo_color = Color(0.93, 0.99, 1.0, 0.8); sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; sm.billboard_keep_scale = true; sm.render_priority = 4
	q.material = sm; p.draw_pass_1 = q; p.emitting = true; p.finished.connect(p.queue_free)

func _dire(t: String, d := 6.5) -> void:
	bulle.text = t; bulle_t = d; bulle.visible = true; bulle_fond.visible = false
	for i in 2: await get_tree().process_frame
	bulle_fond.visible = false; var bo := bulle.get_aabb().size; bulle_fond.visible = true
	var ta := Vector2(bo.x + 0.16, bo.y + 0.11); (bulle_fond.mesh as QuadMesh).size = ta; (bulle_fond.material_override as ShaderMaterial).set_shader_parameter("taille", ta)

# ------------------------------------------------------------------ boucle
func _process(dt0: float) -> void:
	var dt := clampf(dt0, 0.0005, 0.04)
	if etat == Etat.CHARGE or monde == null: return
	if joueur.presse("recentrer"): joueur.recentrer()
	if joueur.presse("menu"):
		if etat == Etat.JEU: _pause()
		elif etat == Etat.PAUSE: _fermer_pause()
	if etat == Etat.JEU: duree += dt
	if etat == Etat.JEU or etat == Etat.FIN:
		if bateau:
			bateau.avancer(dt, pagayeur.actualiser(dt)); joueur.placer(bateau.yeux())
			var rel := absf(bateau.rot); joueur.tunnel = lerpf(joueur.tunnel, clampf(rel * 0.9 - 0.12, 0.0, 0.55) + 0.25 * monde.R.remous(-bateau.pos.z), 1.0 - exp(-4.0 * dt))
			sons.regler("rapide", 0.75 * monde.R.remous(-bateau.pos.z)); if bateau.arrive and etat == Etat.JEU: _finir()
		elif canyon:
			canyon.temps = monde.temps; canyon.actualiser(dt); sons.regler("corde", 0.30 if canyon.descente > 0.3 else 0.0); var g := canyon.etat == Canyon.E.GLISSE; sons.regler("rapide", 0.7 if g else 0.0)
			if canyon.arrive and etat == Etat.JEU: _finir()
	elif etat == Etat.MENU: joueur.placer(joueur.base)
	elif etat == Etat.PAUSE: joueur.placer(joueur.base)
	var tete := joueur.cam.global_position
	if Monde.mobile and joueur.vr: monde.surveiller(dt0, joueur)
	if vie: vie.actualiser(dt, tete, 8.0 if canyon else (13.0 if bateau else 9.0))
	if porte: porte.rotation.z += dt * 0.25
	var sous := canyon != null and canyon.sous_eau(); monde.plonger(sous); sons.sous_eau(sous, dt)
	if panneau: panneau.actualiser(joueur, dt)
	if bulle.visible:
		bulle_t -= dt; var b := joueur.cam.global_transform; var av := -b.basis.z; av.y = 0.0; av = av.normalized(); var but := tete + av * 2.3 + Vector3(0, 0.42, 0)
		bulle.global_position = but if bulle.global_position.distance_to(but) > 6.0 else bulle.global_position.lerp(but, 1.0 - exp(-3.5 * dt)); bulle.look_at(bulle.global_position * 2.0 - tete, Vector3.UP); bulle.modulate.a = clampf(bulle_t, 0, 1); bulle.outline_modulate.a = 0.85 * bulle.modulate.a; (bulle_fond.material_override as ShaderMaterial).set_shader_parameter("opacite", bulle.modulate.a)
		if bulle_t <= 0.0: bulle.visible = false
