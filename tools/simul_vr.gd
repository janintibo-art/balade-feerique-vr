extends Node
# Joue au vrai jeu avec un faux casque et de fausses manettes : -- mode [photos] [s de fin] [s de depart]
var m: Node; var j: Joueur; var tr := {}; var rates := 0; var debut := 0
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
	await cliquer(1, mode); if a.size() > 1: await photo(mode, 0)
	await attendre(func() -> bool: return m.etat == 1, "balade lancee a la manette : " + mode); verif("bon mode", m.mode == mode)
	await images(10); Engine.time_scale = 4.0
	if mode == "canyoning": await canyoning(a)
	else: await bateau(a, mode)
	Engine.time_scale = 1.0; tr.left_hand.set_input("menu_button", true); await images(4); tr.left_hand.set_input("menu_button", false); verif("pause au bouton menu", m.etat == 2); await images(60)
	if a.size() > 1: await photo(mode, 8)
	await cliquer(0, "reprendre"); await images(4); verif("reprise a la manette gauche", m.etat == 1)
	print("== %s : %s, %.0f s reelles" % [mode, "TOUT BON" if rates == 0 else "%d ECHEC(S)" % rates, (Time.get_ticks_msec() - debut) / 1000.0]); get_tree().quit()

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

## Gestes d'un vrai pagayeur, moins amples que ceux du clavier ; cote : -1 gauche seule, 0 les deux, 1 droite seule.
func gestes(mode: String, t: float, cote: int) -> void:
	var b: Embarcation = m.bateau; var o: Vector3 = (b.c.siege as Vector3) + Vector3(0, b.c.oeil, 0); var th := t * TAU * 0.6; var h := [Vector3.ZERO, Vector3.ZERO]
	match mode:
		"kayak":
			var r := 0.75 * sin(th)
			if cote < 0: r = minf(r, 0.0)
			elif cote > 0: r = maxf(r, 0.0)
			var l := 0.55 * cos(th); var ax := Vector3(cos(r) * cos(l), -sin(r), -cos(r) * sin(l)); var c := o + Vector3(0, -0.38, -0.42); h = [c - ax * 0.36, c + ax * 0.36]
		"canoe":
			var sg := -1.0 if cote < 0 else 1.0; var pale := o + Vector3(sg * 0.72, -0.62 - 0.50 * clampf(sin(th), -0.35, 1.0), -0.70 - 0.45 * cos(th)); var haut := o + Vector3(sg * 0.10, -0.22, -0.55 - 0.08 * cos(th)); var bas := haut + (pale - haut).normalized() * 0.62
			h = [haut, bas] if sg > 0 else [bas, haut]
		_:
			for k in 2:
				var sg := -1.0 if k == 0 else 1.0; var act := cote == 0 or (cote < 0) == (k == 0); var am := 0.85 if act else 0.0
				var piv := Vector3(0.98 * sg, 0.645, -0.42); var ax := Vector3(sg, -0.12 - 0.40 * sin(th) * am + (0.1 if not act else 0.0), -0.62 * cos(th) * am).normalized(); h[k] = piv - ax * 0.62
	for k in 2: var w := b.global_transform * Transform3D(Basis(), h[k]); pose(k, "grip", w); pose(k, "aim", w)

func bateau(a: Array, mode: String) -> void:
	for e in [["des deux cotes", 0, 14.0], ["a gauche seulement", -1, 7.0], ["a droite seulement", 1, 7.0]]:
		var b: Embarcation = m.bateau; b.assistance = 0.0 if e[1] != 0 else 1.0; var s0 := -b.pos.z; var t0: float = m.duree; var c0 := b.cap; var propre := 0.0; var n := 0; var t := 0.0; var clichee := false; var tourne := 0.0; var cap_av := b.cap
		while m.duree - t0 < e[2]:
			await get_tree().process_frame; t = m.duree - t0; gestes(mode, t, e[1]); propre += (b.vit - monde_courant(b)).dot(b.avant()); n += 1; tourne += wrapf(b.cap - cap_av, -PI, PI); cap_av = b.cap
			if a.size() > 1 and not clichee and t > e[2] * 0.62: clichee = true; await photo(mode, 1 + int(e[1]) + 1)
		print("      pagayer %s : %.2f m/s de plus que le courant, %.0f m parcourus, cap %+.0f degres" % [e[0], propre / n, -b.pos.z - s0, rad_to_deg(tourne)])
		if e[1] == 0: verif("les mains font avancer le bateau", propre / n > 0.35)
		else: verif("tourne du bon cote", tourne * e[1] > 0.12)
	# balade sans effort : le stick fait pagayer tout seul
	for e in [[Vector2(0, 1), 0.0], [Vector2(0.9, 0.4), -1.0], [Vector2(-0.9, 0.4), 1.0]]:
		var b: Embarcation = m.bateau; var t0: float = m.duree; var propre := 0.0; var n := 0; var tourne := 0.0; var cap_av := b.cap; b.assistance = 0.0 if e[1] != 0.0 else 1.0; entree(0, "primary", e[0])
		while m.duree - t0 < 6.0: await get_tree().process_frame; propre += (b.vit - monde_courant(b)).dot(b.avant()); n += 1; tourne += wrapf(b.cap - cap_av, -PI, PI); cap_av = b.cap
		entree(0, "primary", Vector2.ZERO); print("      stick %s : %.2f m/s, cap %+.0f degres" % [e[0], propre / n, rad_to_deg(tourne)])
		if e[1] == 0.0: verif("le stick fait avancer", propre / n > 0.35); if a.size() > 1: await photo(mode, 5)
		if e[1] != 0.0: verif("le stick tourne du bon cote", tourne * e[1] > 0.12)
func monde_courant(b: Embarcation) -> Vector3: return m.monde.R.courant(b.pos.x, -b.pos.z)

func canyoning(a: Array) -> void:
	var c: Canyon = m.canyon; var R: Riviere = m.monde.R; var vu := {}; var t := 0.0; var debut_ := Time.get_ticks_msec()
	if a.size() > 3:
		var sd := float(a[3]); c.oeil = Vector3(R.cx(sd), R.eau_y(sd) + 0.5, -sd); c.idx = 0; while c.idx < R.chutes.size() and R.chutes[c.idx][0] < sd: c.idx += 1
		c.s_min = sd - 1.0
	while m.etat == 1 and Time.get_ticks_msec() - debut_ < 46000 and not (a.size() > 2 and -c.oeil.z > float(a[2])):
		await get_tree().process_frame; t = m.duree; var s := -c.oeil.z; var d := Vector3(R.cx(s + 3.0), 0, -(s + 3.0)) - c.oeil; var cap := atan2(-d.x, -d.z); var lb := Basis(Vector3.UP, cap - c.cap)
		tr.head.set_pose("default", Transform3D(Basis(Vector3.UP, regard + cap - c.cap), tete), Vector3.ZERO, Vector3.ZERO, XRPose.XR_TRACKING_CONFIDENCE_HIGH)
		var h := [lb * Vector3(-0.22, -0.55, -0.25), lb * Vector3(0.22, -0.55, -0.25)]; var st := Vector2(0, 1); var gr := [0.0, 0.0]
		var incl := deg_to_rad(40.0); var bord: bool = c.type() == "rappel" and R.chutes[c.idx][0] - s < 1.5
		if c.etat == Canyon.E.MARCHE and c.nage() and not bord:
			st = Vector2.ZERO; var ph := fposmod(t / 1.3, 1.0); var z := lerpf(-0.65, 0.05, ph / 0.55) if ph < 0.55 else lerpf(0.05, -0.65, (ph - 0.55) / 0.45); var y := -0.62 if ph < 0.55 else -0.25; h = [lb * Vector3(-0.25, y, z), lb * Vector3(0.25, y, z)]
		elif c.etat == Canyon.E.RAPPEL or bord:
			var ph := fposmod(t, 1.0); var q := fposmod(ph * 2.0, 1.0); var k := 0 if ph < 0.5 else 1; gr[k] = 1.0; incl = PI * 0.5; h[k] = lb * Vector3(-0.08 + 0.16 * k, lerpf(-0.55, 0.05, q), -0.35); h[1 - k] = lb * Vector3(0.08 - 0.16 * k, lerpf(0.05, -0.55, q), -0.35)
		entree(0, "primary", st)
		for k in 2: var w := j.base * Transform3D(lb * Basis(Vector3.RIGHT, incl), h[k]); pose(k, "grip", w); pose(k, "aim", w); entree(k, "grip", gr[k])
		var cle := "%d_%d" % [c.etat, c.idx]
		if a.size() > 1 and not vu.has(cle) and c.t_etat > [2.5, 0.35, 0.5, 0.8, 2.0, 2.2][c.etat]: vu[cle] = 1; await photo("canyoning_" + ["marche", "saut", "plongee", "accroche", "rappel", "glisse"][c.etat], c.idx)
	entree(0, "primary", Vector2.ZERO)
	if a.size() > 2 and float(a[2]) < 400.0: verif("arrive a s=%.0f" % -c.oeil.z, -c.oeil.z > float(a[2])); return
	verif("canyon termine", c.arrive); await images(90); await photo("canyoning_fin", 0); verif("panneau de fin", m.etat == 3)
	await cliquer(1, "recommencer"); await attendre(func() -> bool: return m.etat == 1, "balade relancee depuis la fin")
