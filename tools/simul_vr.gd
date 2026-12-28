extends Node
const Pilote := preload("res://tools/pilote.gd")
# Joue au vrai jeu avec un faux casque et de fausses manettes : -- parcours [photos] [s de fin] [s de depart]
# parcours = kayak, canoe, rafting, canyoning, ou le meme suivi de _x pour le mode Extreme
var m: Node; var j: Joueur; var tr := {}; var rates := 0; var debut := 0
var relance := false   # la partie vient d'etre recommencee depuis le panneau de fin
var tete := Vector3(0.35, 1.62, 0.25); var regard := 0.6

func _ready() -> void:
	debut = Time.get_ticks_msec(); var a := OS.get_cmdline_user_args(); var mode := a[0]
	for n in [["head", XRServer.TRACKER_HEAD], ["left_hand", XRServer.TRACKER_CONTROLLER], ["right_hand", XRServer.TRACKER_CONTROLLER]]:
		var t := XRPositionalTracker.new() if n[0] == "head" else XRControllerTracker.new(); t.name = n[0]; t.type = n[1]
		if n[0] != "head": t.hand = XRPositionalTracker.TRACKER_HAND_LEFT if n[0] == "left_hand" else XRPositionalTracker.TRACKER_HAND_RIGHT
		XRServer.add_tracker(t); tr[n[0]] = t
	tr.head.set_pose("default", Transform3D(Basis(Vector3.UP, regard), tete), Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
	m = load("res://scenes/main.tscn").instantiate(); add_child(m); j = m.joueur; j.vr = true; Engine.max_fps = 0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await attendre(func() -> bool: return m.etat == 0, "menu affiche"); await images(20)
	verif("tete recentree sur le ponton", j.cam.global_position.distance_to(j.base.origin) < 0.02 and absf(wrapf(j.cam.global_transform.basis.get_euler().y - j.base.basis.get_euler().y, -PI, PI)) < 0.02)
	var genre := Biomes.genre(mode)
	if mode.ends_with("_x"): await cliquer(0, "mode_extreme"); await images(4); verif("cartes du mode Extreme", m.panneau.boutons[0].id == "kayak_x")
	await cliquer(1, mode); if a.size() > 1: await photo(mode, 0)
	await attendre(func() -> bool: return m.etat == 1, "balade lancee a la manette : " + mode); verif("bon parcours", m.parcours == mode and m.mode == genre)
	await images(10); if a.size() > 1: await images(60); await photo(mode, 4)
	if m.course: # compte a rebours : on ne bouge pas, puis le chrono part
		var p0: Vector3 = m.bateau.pos if m.bateau else m.canyon.oeil; var t1: float = m.duree
		while not m.course.parti: await get_tree().process_frame
		var p1: Vector3 = m.bateau.pos if m.bateau else m.canyon.oeil; verif("depart retenu pendant le compte a rebours (%.1f s)" % (m.duree - t1), Vector2(p1.x - p0.x, p1.z - p0.z).length() < 0.15)
		if a.size() > 1: await photo(mode, 9)
	Engine.time_scale = 4.0
	if genre == "canyoning": await canyoning(a, mode)
	else: await bateau(a, mode)
	if m.course and not relance: verif("chrono en marche : " + m.course.cadran.text, m.course.chrono > 5.0 and m.course.suivante > 0)
	if m.course: verif("chrono a sa place, a %.1f mm pres" % (ecart_chrono * 1000.0), ecart_chrono < 0.01)
	Engine.time_scale = 1.0; tr.left_hand.set_input("menu_button", true); await images(4); tr.left_hand.set_input("menu_button", false); verif("pause au bouton menu", m.etat == 2); await images(60)
	if a.size() > 1: await photo(mode, 8)
	await cliquer(0, "reprendre"); await images(4); verif("reprise a la manette gauche", m.etat == 1)
	print("== %s : %s, %.0f s reelles" % [mode, "TOUT BON" if rates == 0 else "%d ECHEC(S)" % rates, (Time.get_ticks_msec() - debut) / 1000.0]); get_tree().quit()

var ecart_chrono := 0.0   # le chrono ne doit jamais trainer derriere le bateau ou le regard
func _process(_dt: float) -> void:
	if m == null or m.etat != 1 or m.course == null or not m.course.parti: return
	var p: Vector3 = m.course.cadran.global_position
	ecart_chrono = maxf(ecart_chrono, p.distance_to(m.bateau.coque.global_transform * (m.CADRANS[m.mode] as Transform3D).origin) if m.bateau else absf(p.distance_to(j.cam.global_position) - Vector2(0.52, 1.35).length()))

func verif(quoi: String, ok: bool) -> void:
	if not ok: rates += 1
	print("   ", "ok   " if ok else "ECHEC", "  ", quoi)
func images(n: int) -> void: for i in n: await get_tree().process_frame
func attendre(f: Callable, quoi: String) -> void:
	var t := Time.get_ticks_msec()
	while not f.call() and Time.get_ticks_msec() - t < 15000: await get_tree().process_frame
	verif(quoi, f.call())
func photo(p: String, n: int) -> void:
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("res://captures/vr_%s_%d.png" % [p, n])
func pose(k: int, nom: String, monde: Transform3D) -> void: tr["left_hand" if k == 0 else "right_hand"].set_pose(nom, j.global_transform.affine_inverse() * monde, Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
func entree(k: int, nom: String, v: Variant) -> void: tr["left_hand" if k == 0 else "right_hand"].set_input(nom, v)

func cliquer(k: int, id: String) -> void:
	while m.panneau.ouverture < 0.95: await get_tree().process_frame
	var cible: Node3D = null
	for b in m.panneau.boutons: if b.id == id: cible = b.noeud
	if cible == null: verif("bouton present : " + id, false); return
	var mains := [j.base * Vector3(-0.25, -0.45, -0.30), j.base * Vector3(0.25, -0.45, -0.30)]
	for i in 45:
		for q in 2:
			var but: Vector3 = cible.global_position if q == k else j.base * Vector3(-3.0 + 6.0 * q, -1.4, -1.5)
			var t := Transform3D(Basis(), mains[q]).looking_at(but, Vector3.UP); pose(q, "aim", t); pose(q, "grip", t)
		await get_tree().process_frame
	verif("laser sur le bouton " + id, m.panneau.survol >= 0 and m.panneau.boutons[m.panneau.survol].id == id)
	entree(k, "trigger", 1.0); await images(3); entree(k, "trigger", 0.0)

var poignets := 0.0
func gestes(mode: String, t: float, cote: int) -> void:
	var b: Embarcation = m.bateau; var h := Pilote.mains(mode, b.c, t * TAU * 0.6, cote)
	# comme une vraie manette tenue avant-bras a l'horizontale : -Z vers le haut (petit doigt -> pouce), +Y vers le coude
	for k in 2: var w := b.global_transform * Transform3D(Basis(Vector3.RIGHT, PI * 0.5 + poignets), h[k]); pose(k, "grip", w); pose(k, "aim", b.global_transform * Transform3D(Basis(), h[k]))

func bateau(a: Array, mode: String) -> void:
	for e in [["des deux cotes", 0, 14.0], ["a gauche seulement", -1, 7.0], ["a droite seulement", 1, 7.0]]:
		var b: Embarcation = m.bateau; b.assistance = 0.0 if e[1] != 0 else 1.0; var s0 := -b.pos.z; var t0: float = m.duree; var c0 := b.cap; var propre := 0.0; var n := 0; var t := 0.0; var clichee := false; var tourne := 0.0; var cap_av := b.cap; var lacet := 0.0; var dev0 := ecart_cap(b); var virage := 0.0
		while m.duree - t0 < e[2]:
			await get_tree().process_frame; t = m.duree - t0; gestes(m.mode, t, e[1]); propre += (b.vit - monde_courant(b)).dot(b.avant()); n += 1; tourne += wrapf(b.cap - cap_av, -PI, PI); cap_av = b.cap; lacet += absf(b.rot); if t < 5.0: virage = maxf(virage, (ecart_cap(b) - dev0) * float(e[1]))
			if a.size() > 1 and not clichee and t > e[2] * 0.62: clichee = true; await photo(mode, 1 + int(e[1]) + 1)
		print("      pagayer %s : %.2f m/s de plus que le courant, %.0f m parcourus, cap %+.0f degres, rotation moyenne %.0f degres/s, virage en 5 s %.0f degres" % [e[0], propre / n, -b.pos.z - s0, rad_to_deg(tourne), rad_to_deg(lacet / n), rad_to_deg(virage)])
		if e[1] == 0: verif("les mains font avancer le bateau", propre / n > 0.35)
		else: verif("tourne du bon cote", virage > 0.12)
		if m.mode == "kayak": var pc := rad_to_deg(asin(clampf((m.pagayeur.outils[0] as Node3D).transform.basis.z.y, -1.0, 1.0))); verif("pales bien droites dans l'eau (%.0f degres)" % pc, absf(pc) < 20.0)
	# balade sans effort : le stick fait pagayer tout seul
	for e in [[Vector2(0, 1), 0.0], [Vector2(0.9, 0.4), -1.0], [Vector2(-0.9, 0.4), 1.0]]:
		var b: Embarcation = m.bateau; var t0: float = m.duree; var propre := 0.0; var n := 0; var tourne := 0.0; var dev0 := ecart_cap(b); var virage := 0.0; var cap_av := b.cap; b.assistance = 0.0 if e[1] != 0.0 else 1.0; entree(0, "primary", e[0])
		while m.duree - t0 < 6.0: await get_tree().process_frame; propre += (b.vit - monde_courant(b)).dot(b.avant()); n += 1; tourne += wrapf(b.cap - cap_av, -PI, PI); cap_av = b.cap; virage = maxf(virage, (ecart_cap(b) - dev0) * float(e[1]))
		entree(0, "primary", Vector2.ZERO); print("      stick %s : %.2f m/s, cap %+.0f degres" % [e[0], propre / n, rad_to_deg(tourne)])
		if e[1] == 0.0: verif("le stick fait avancer", propre / n > 0.35); if a.size() > 1: await photo(mode, 5)
		if e[1] != 0.0: verif("le stick tourne du bon cote (%.0f degres)" % rad_to_deg(virage), virage > 0.12)
	# conduite facile : gachette droite pour avancer, gauche pour freiner, stick droit pour tourner
	var b: Embarcation = m.bateau; b.assistance = 1.0; var al := {}
	for e in [["la gachette droite fait avancer", 1, 5.0], ["la gachette gauche freine", 0, 5.0]]:
		entree(e[1], "trigger", 1.0); var t0: float = m.duree
		while m.duree - t0 < e[2]: await get_tree().process_frame
		al[e[1]] = [(b.vit - monde_courant(b)).dot(b.avant()), b.vit.length()]; print("      %s : %.2f m/s de plus que le courant, %.2f m/s sur la rive" % [e[0], al[e[1]][0], al[e[1]][1]])
		if a.size() > 1: await photo(mode, 6 + int(e[1] == 0))
		entree(e[1], "trigger", 0.0)
	verif("les gachettes font avancer et freiner", al[1][0] > 1.0 and al[0][1] < al[1][1] * 0.75)
	entree(1, "trigger", 1.0); entree(1, "primary", Vector2(0.9, 0.0)); var d0 := ecart_cap(b); var t1: float = m.duree; var vi := 0.0; b.assistance = 0.0
	while m.duree - t1 < 4.0: await get_tree().process_frame; vi = maxf(vi, d0 - ecart_cap(b))
	entree(1, "trigger", 0.0); entree(1, "primary", Vector2.ZERO); b.assistance = 1.0; verif("le stick droit tourne aussi (%.0f degres)" % rad_to_deg(vi), vi > 0.12)
## Cap par rapport a la riviere : la berge redresse le bateau, seul le virage du debut compte.
func ecart_cap(b: Embarcation) -> float: return wrapf(b.cap - atan2(-b.R.dcx(-b.pos.z), 1.0), -PI, PI)
func monde_courant(b: Embarcation) -> Vector3: return m.monde.R.courant(b.pos.x, -b.pos.z)

func canyoning(a: Array, mode: String) -> void:
	var c: Canyon = m.canyon; var R: Riviere = m.monde.R; var vu := {}; var t := 0.0; var debut_ := Time.get_ticks_msec()
	if a.size() > 3:
		var sd := float(a[3]); c.oeil = Vector3(R.cx(sd), R.eau_y(sd) + 0.5, -sd); c.idx = 0; while c.idx < R.chutes.size() and R.chutes[c.idx][0] < sd: c.idx += 1
		c.s_min = sd - 1.0
	while m.etat == 1 and Time.get_ticks_msec() - debut_ < 46000 and not (a.size() > 2 and -c.oeil.z > float(a[2])):
		await get_tree().process_frame; t = m.duree; var s := -c.oeil.z; var d := Vector3(R.cx(s + 3.0), 0, -(s + 3.0)) - c.oeil; var cap := atan2(-d.x, -d.z); var lb := Basis(Vector3.UP, cap - c.cap)
		tr.head.set_pose("default", Transform3D(Basis(Vector3.UP, regard + cap - c.cap), tete), Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
		var h := [lb * Vector3(-0.22, -0.55, -0.25), lb * Vector3(0.22, -0.55, -0.25)]; var st := Vector2(0, 1); var gr := [0.0, 0.0]
		var incl := deg_to_rad(40.0); var bord: bool = c.type() in ["rappel", "tyrolienne"] and c.idx < R.chutes.size() and R.chutes[c.idx][0] - s < 1.5
		if c.etat == Canyon.E.MARCHE and c.nage() and not bord:
			st = Vector2.ZERO; var ph := fposmod(t / 1.3, 1.0); var z := lerpf(-0.65, 0.05, ph / 0.55) if ph < 0.55 else lerpf(0.05, -0.65, (ph - 0.55) / 0.45); var y := -0.62 if ph < 0.55 else -0.25; h = [lb * Vector3(-0.25, y, z), lb * Vector3(0.25, y, z)]
		elif c.etat == Canyon.E.RAPPEL or bord:
			if c.etat == Canyon.E.RAPPEL: st = Vector2.ZERO   # stick lache : seules les mains font descendre
			var ph := fposmod(t, 1.0); var q := fposmod(ph * 2.0, 1.0); var k := 0 if ph < 0.5 else 1; gr[k] = 1.0; incl = PI * 0.5; h[k] = lb * Vector3(-0.08 + 0.16 * k, lerpf(-0.55, 0.05, q), -0.35); h[1 - k] = lb * Vector3(0.08 - 0.16 * k, lerpf(0.05, -0.55, q), -0.35)
		entree(0, "primary", st)
		for k in 2: var w := j.base * Transform3D(lb * Basis(Vector3.RIGHT, incl), h[k]); pose(k, "grip", w); pose(k, "aim", w); entree(k, "grip", gr[k])
		var cle := "%d_%d" % [c.etat, c.idx]
		if a.size() > 1 and not vu.has(cle) and c.t_etat > [2.5, 0.35, 0.5, 0.8, 2.0, 2.2, 3.4][c.etat]: vu[cle] = 1; await photo(mode + "_" + ["marche", "saut", "plongee", "accroche", "rappel", "glisse", "tyro"][c.etat], c.idx)
	entree(0, "primary", Vector2.ZERO)
	if a.size() > 2 and float(a[2]) < R.longueur - 30.0: verif("arrive a s=%.0f" % -c.oeil.z, -c.oeil.z > float(a[2])); return
	verif("canyon termine", c.arrive); await images(90); await photo(mode + "_fin", 0); verif("panneau de fin", m.etat == 3); if m.course: verif("chrono arrete a l'arrivee : " + m.course.cadran.text, m.course.chrono > 5.0); relance = true
	await cliquer(1, "recommencer"); await attendre(func() -> bool: return m.etat == 1, "balade relancee depuis la fin")
