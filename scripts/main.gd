extends Node3D
## Balade feerique VR : chef d'orchestre (menu, chargement, balades, pause, fin).
enum Etat {MENU, JEU, PAUSE, FIN, CHARGE}
var etat := Etat.CHARGE
var mode := ""               # kayak, canoe, rafting ou canyoning
var parcours := ""           # monde charge : le mode, suivi de _x en Extreme
var joueur: Joueur
var sons: Sons
var monde: Monde
var vie: Vie
var bateau: Embarcation
var pagayeur: Pagayeur
var canyon: Canyon
var course: Course
var panneau: Panneau
var decor_menu: Node3D
var bulle: Label3D
var bulle_t := 0.0
var bulle_fond: MeshInstance3D
var duree := 0.0
var porte: Node3D
var embruns: GPUParticles3D
var a_bord := Transform3D.IDENTITY   # place du panneau d'arrivee par rapport au siege
var reglages := {"tunnel": true, "aide": true, "facile": true, "extreme": false}
var records := {}            # parcours -> meilleur temps, penalites comprises
var auto := Vector2.ZERO       # pilotage automatique (captures et essais)
var absent := false            # casque retire, ou fenetre quittee, pendant un chargement : la partie commencera en pause
const SAUVEGARDE := "user://reglages.cfg"
const METAUX := [Color(1.0, 0.80, 0.28), Color(0.84, 0.88, 0.96), Color(0.88, 0.55, 0.32)]
## Place du chrono sur l'avant de chaque bateau, dans le repere de la coque.
var CADRANS := {"kayak": Transform3D(Basis(Vector3.RIGHT, -0.45), Vector3(0, 0.44, -1.18)), "canoe": Transform3D(Basis(Vector3.RIGHT, -0.30).scaled(Vector3.ONE * 1.6), Vector3(0, 0.60, -1.70)), "rafting": Transform3D(Basis(Vector3.RIGHT, -0.45), Vector3(0, 0.74, -1.12))}

func _ready() -> void:
	Monde.mobile = OS.has_feature("mobile") or OS.get_environment("MOBILE") == "1"
	if Monde.mobile and OS.get_model_name().contains("3"): Monde.niveau = 2
	_lire_reglages()
	joueur = Joueur.new(); add_child(joueur); joueur.casque.connect(_casque); joueur.recentree.connect(_placer_panneau)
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
	for m in ["menu"] + Biomes.ORDRE + Biomes.EXTREMES:
		if m == "menu": _menu()
		else: auto = Vector2(0, 1); _lancer(m)
		var t := 0.0
		while t < 3.0:
			await get_tree().process_frame
			if etat != Etat.CHARGE: t += get_process_delta_time()
		var ok: bool = monde != null and monde.get_node("Decor").get_child_count() > 100 and (m == "menu" or bateau != null or canyon != null) and sons.musique.stream != null
		bons += int(ok); print("VERIF ", m, " : ", "ok" if ok else "ECHEC", ", ", monde.get_node("Decor").get_child_count(), " elements")
	print("VERIF ", "TOUT BON" if bons == 9 else "ECHEC"); get_tree().quit(0 if bons == 9 else 1)

func _lire_reglages() -> void:
	if not OS.get_cmdline_user_args().is_empty(): return   # essais : ni lire ni toucher les reglages du joueur
	var c := ConfigFile.new()
	if c.load(SAUVEGARDE) == OK:
		for k in reglages: reglages[k] = c.get_value("jeu", k, reglages[k])
		for k in Biomes.EXTREMES: if c.has_section_key("records", k): records[k] = float(c.get_value("records", k))

func _ecrire_reglages() -> void:
	if not OS.get_cmdline_user_args().is_empty(): return
	var c := ConfigFile.new()
	for k in reglages: c.set_value("jeu", k, reglages[k])
	for k in records: c.set_value("records", k, records[k])
	c.save(SAUVEGARDE)

# ------------------------------------------------------------------ chargements
func _noir() -> void:
	joueur.fondu_cible = 1.0; joueur.veille = Joueur.Veille.AUCUNE
	while joueur.fondu < 0.999: await get_tree().process_frame

func _nettoyer() -> void:
	bulle_t = 0.0   # un conseil de la partie d'avant ne revient pas dans la suivante
	for n in ["rapide", "corde"]: sons.regler(n, 0.0)
	for n in [bateau, pagayeur, canyon, course, panneau, decor_menu, vie, porte]:
		if is_instance_valid(n): n.queue_free()
	bateau = null; pagayeur = null; canyon = null; course = null; panneau = null; embruns = null; decor_menu = null; vie = null; porte = null

func _charger(cle: String) -> void:
	if monde == null or monde.cle != cle:
		if monde: monde.queue_free(); monde = null
		joueur.attente.visible = true
		await get_tree().process_frame
		var ch := "res://mondes/%s.scn" % cle
		ResourceLoader.load_threaded_request(ch)
		while ResourceLoader.load_threaded_get_status(ch) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: await get_tree().process_frame
		var _tenu := ResourceLoader.load_threaded_get(ch)   # sans cet appel, Godot garde chaque monde visite en memoire, avec ses derniers reglages
		monde = Monde.new(); add_child(monde); monde.charger(cle); Eclats.teinter(monde.b)
		var pts := []
		for m in get_tree().get_nodes_in_group("embrun"): if monde.is_ancestor_of(m): pts.append(m.global_position)
		sons.brancher_cascades(pts); sons.ambiance(cle)
	vie = Vie.new(); add_child(vie); vie.preparer(monde); vie.lotus_ouvert.connect(_lotus); joueur.attente.visible = false

## La premiere fois qu'un effet est dessine, la puce du Quest doit le preparer, et l'image se fige. On dessine donc un objet de
## chaque sorte derriere le voile noir, meme loin ou dans le dos, avec les gerbes, les lotus et la medaille qui ne viendront que plus
## tard ; et une seconde fois a la lueur du lampion s'il voyage avec le bateau, car c'est un autre programme. Les objets viennent peu
## a peu devant la camera, pour que le texte d'attente avance au lieu de rester fige. (Sur PC, Godot s'en charge.)
static var _prets := {}   # parcours deja prepares, et matieres gardees en memoire pour qu'elles le restent
static var _expliques := {}   # activites dont le mode Extreme a deja donne ses consignes
func _preparer_effets() -> void:
	var ici := monde.cle + mode
	if not Monde.mobile or _prets.has(ici): return
	_prets[ici] = true; joueur.attente.visible = true
	var vue := joueur.cam.cull_mask; joueur.cam.cull_mask = Joueur.ETAGE_NOIR   # le voile et le texte seulement
	await get_tree().process_frame   # ce que l'on vient de ranger (le ponton du menu) est encore la jusqu'a la fin de l'image
	for l: Light3D in find_children("*", "Light3D", true, false): l.layers |= Joueur.ETAGE_NOIR   # sans le soleil, ce serait encore un autre programme
	var modeles := [Eclats.gouttes(8, Vector3.UP, 30.0, 0.1, 4.0), Eclats.brume(4, Vector3.UP, 0.1, 0.5, 4.0), Formes.medaille(METAUX[0])]
	for n: Node3D in modeles: add_child(n); n.position = Vector3(0, -400, 0)
	for p: GPUParticles3D in modeles.slice(0, 2): p.emitting = true
	vie._gerbe(Vector3(0, -400, 0))
	if panneau: for l in panneau.lasers: for n in l: n.visible = true
	var vus := {}; var forces := []; var lampes := find_children("*", "OmniLight3D", true, false).filter(func(l: Node3D) -> bool: return l.is_visible_in_tree())
	for n: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree() or n.layers & Joueur.ETAGE_NOIR: continue
		var neuf := false
		for q: Array in _sortes(n): if not vus.has(q[0]): vus[q[0]] = true; _prets[q[0]] = q[1]; neuf = true
		if neuf: forces.append([n, n.extra_cull_margin, n.visibility_range_begin, n.visibility_range_end, n.layers]); n.extra_cull_margin = 16000.0; n.visibility_range_begin = 0.0; n.visibility_range_end = 0.0
	forces.sort_custom(func(x: Array, y: Array) -> bool: return x[0] is GPUParticles3D and not y[0] is GPUParticles3D)   # les jets d'abord : ils durent peu
	var passes := 2 if mode == "canoe" else 1; var debut := Time.get_ticks_msec(); var texte := joueur.attente.text; var manque := joueur.couvert
	for p in passes:
		for l in lampes: l.visible = p == 1
		var i := 0; var lot := 1
		while i < forces.size():
			for f in forces.slice(i, i + lot): if is_instance_valid(f[0]): f[0].layers = f[4] | Joueur.ETAGE_NOIR
			i += lot; var t := Time.get_ticks_msec(); await get_tree().process_frame; manque = manque or joueur.couvert
			lot = 1 if Time.get_ticks_msec() - t > 30 else mini(lot * 2, 16)   # vite, si tout est deja pret
			if Time.get_ticks_msec() - debut > 800: joueur.attente.text = "%s\n%d %%" % [texte, int(100.0 * (float(i) / forces.size() + p) / passes)]
		for k in 3: await get_tree().process_frame
		for f in forces: if is_instance_valid(f[0]): f[0].layers = f[4]
	for l in lampes: l.visible = true
	for f in forces: if is_instance_valid(f[0]): f[0].extra_cull_margin = f[1]; f[0].visibility_range_begin = f[2]; f[0].visibility_range_end = f[3]
	for n in modeles: n.queue_free()
	joueur.cam.cull_mask = vue
	for k in 3: await get_tree().process_frame   # la vraie vue du depart
	joueur.attente.visible = false; joueur.attente.text = texte
	if manque: _prets.erase(ici)   # casque retire : rien n'a peut-etre ete dessine, on recommencera la prochaine fois

## Ce qui oblige la puce graphique a preparer un programme de plus : [cle, matiere a garder].
static func _sortes(n: GeometryInstance3D) -> Array:
	var ms := []; var gr := "seul "
	if n is MultiMeshInstance3D: gr = "foule "
	if n.material_override: ms.append(n.material_override)
	elif n is GPUParticles3D or n is MultiMeshInstance3D or n is MeshInstance3D:
		var me: Mesh = n.draw_pass_1 if n is GPUParticles3D else (n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh else (n.mesh if n is MeshInstance3D else null))
		if me: for k in me.get_surface_count(): ms.append(n.get_active_material(k) if n is MeshInstance3D else me.surface_get_material(k))
	else: return [["%s %s %s %s" % [n.get_class(), n.get("no_depth_test"), n.get("billboard"), n.get("shaded")], true]]
	var l := []
	if n is GPUParticles3D: gr = "jet "; l.append(["mouvement " + _traits(n.process_material, ["emission_shape", "color_ramp", "scale_curve", "damping_max", "inherit_velocity_ratio", "turbulence_enabled"]), n.process_material])
	for ma: Material in ms:
		if ma is ShaderMaterial: l.append([gr + str(ma.shader.get_rid().get_id()), ma.shader])
		elif ma: l.append([gr + _traits(ma, ["transparency", "blend_mode", "cull_mode", "depth_draw_mode", "no_depth_test", "shading_mode", "diffuse_mode", "specular_mode", "vertex_color_use_as_albedo", "vertex_color_is_srgb", "albedo_texture", "normal_enabled", "emission_enabled", "emission_texture", "roughness_texture", "metallic_texture", "rim_enabled", "clearcoat_enabled", "billboard_mode", "billboard_keep_scale", "uv1_triplanar", "texture_filter", "texture_repeat", "disable_fog", "disable_receive_shadows", "proximity_fade_enabled", "distance_fade_mode", "grow"]), ma])
	return l

static func _traits(r: Resource, noms: Array) -> String:
	var t := ""
	for k in noms: var v: Variant = r.get(k); t += ("oui," if v is Resource else str(v) + ",")
	return t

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
	_panneau_menu(); await _preparer_effets()
	joueur.recentrer(true); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	joueur.fondu_cible = 0.0; etat = Etat.MENU; joueur.veille = Joueur.Veille.MENU

func _panneau_menu() -> void:
	panneau = Panneau.new(); add_child(panneau); panneau.global_transform = Transform3D(joueur.base.basis, joueur.base.origin)
	var bi := Biomes.tous(); var rayon := 2.35; var ex: bool = reglages.extreme; var liste: Array = Biomes.EXTREMES if ex else Biomes.ORDRE
	for k in 4:
		var cle: String = liste[k]; var a := deg_to_rad((k - 1.5) * 25.5); var t := Transform3D(Basis(Vector3.UP, -a), Vector3(sin(a) * rayon, -0.02, -cos(a) * rayon))
		panneau.bouton(cle, bi[cle].titre, t, Vector2(0.98, 1.22), load("res://assets/vignettes/%s.jpg" % cle), "%s\n%s" % [bi[cle].lieu, bi[cle].ambiance])
		if records.has(cle):
			var re := Panneau.texte("Record  " + Course.temps(records[cle]), 0.050, METAUX[Course.medaille(cle, records[cle])], 0.0, 24); re.outline_modulate.a = 1.0; re.position = Vector3(0, 0.53, 0.014); (panneau.boutons[-1].noeud as Node3D).add_child(re)
	# le choix du mode, au-dessus des cartes
	for q in [["mode_balade", "Balade", -1.0, not ex], ["mode_extreme", "Extrême", 1.0, ex]]:
		var n := panneau.bouton(q[0], q[1], Transform3D(Basis(Vector3.UP, -0.16 * q[2]), Vector3(0.41 * q[2], 0.755, -2.50)), Vector2(0.78, 0.17))
		var mp := (n.get_child(0) as MeshInstance3D).material_override as ShaderMaterial; mp.set_shader_parameter("fond", (Color(0.78, 0.30, 0.14, 0.95) if ex else Color(0.72, 0.38, 0.50, 0.95)) if q[3] else Color(0.08, 0.08, 0.20, 0.86)); (n.get_child(1) as Label3D).modulate = Color(1, 1, 1) if q[3] else Color(0.90, 0.88, 0.96)
	var fo := Panneau.plaque(Vector2(2.35, 0.50), null, Color(0.10, 0.08, 0.24, 0.62)); fo.position = Vector3(0, 1.165, -2.62); (fo.material_override as ShaderMaterial).render_priority = 18; panneau.add_child(fo)
	var ti := Panneau.texte("Balade féerique", 0.25, Color(1.0, 0.93, 0.80), 0.0, 14); ti.position = Vector3(0, 1.23, -2.6); panneau.add_child(ti)
	var st := Panneau.texte(("Vitesse, grandes chutes et chrono" if ex else "Choisissez votre balade") + ("" if joueur.vr else "  ·  clic : choisir  ·  clic droit : regarder"), 0.066, Color(1.0, 0.90, 0.82)); st.position = Vector3(0, 1.015, -2.6); panneau.add_child(st)
	var bas := [["tunnel", _txt("tunnel")], ["facile", _txt("facile")], ["aide", _txt("aide")], ["recentrer", "Recentrer"], ["quitter", "Quitter"]]
	for k in bas.size():
		var a := deg_to_rad((k - 2.0) * 17.0); panneau.bouton(bas[k][0], bas[k][1], Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, -0.35), Vector3(sin(a) * 2.05, -0.80, -cos(a) * 2.05)), Vector2(0.58, 0.15))
	var pied := Node3D.new(); pied.position = Vector3(0, -1.03, -1.95); pied.rotation.x = -0.45; panneau.add_child(pied)
	if not joueur.vr and not Monde.mobile:
		var fp := Panneau.plaque(Vector2(1.96, 0.115), null, Color(0.10, 0.08, 0.24, 0.94)); (fp.material_override as ShaderMaterial).render_priority = 18; pied.add_child(fp)
		pied.add_child(Panneau.texte("Aucun casque détecté : lancez Quest Link ou SteamVR, puis relancez le jeu", 0.050, Color(1.0, 0.93, 0.86)))
	var ve := Panneau.texte("version " + str(ProjectSettings.get_setting("application/config/version", "")), 0.040, Color(1.0, 0.90, 0.82)); ve.position = Vector3(0, -0.10 if pied.get_child_count() > 0 else 0.04, 0); pied.add_child(ve)
	panneau.choisi.connect(_choix)

func _txt(k: String) -> String:
	if k == "tunnel": return "Tunnel de confort : " + ("oui" if reglages.tunnel else "non")
	if k == "facile": return "Conduite : " + ("facile" if reglages.facile else "réaliste")
	return "Aide au pilotage : " + ("oui" if reglages.aide else "non")

func _lancer(cle: String) -> void:
	etat = Etat.CHARGE; absent = false; await _noir(); _nettoyer(); parcours = cle; mode = Biomes.genre(cle); var m := mode; duree = 0.0
	await _charger(cle)
	var R := monde.R; var sp := R.longueur - 12.0
	porte = Formes.porte(5.2 if m != "canyoning" else 4.0, vie_couleur()); add_child(porte); porte.position = Vector3(R.cx(sp), R.eau_y(sp) + 1.6, -sp); porte.rotation.y = atan2(-R.dcx(sp), 1.0)
	if m == "canyoning":
		canyon = Canyon.new(); add_child(canyon); canyon.preparer(R, joueur, 6.0); canyon.temps = monde.temps
		canyon.plouf.connect(_plouf); canyon.indice.connect(_dire); canyon.pas.connect(func() -> void: sons.jouer("pagaie%d" % (1 + randi() % 3), null, 0.13, randf_range(0.8, 1.1)))
		canyon.actualiser(0.001)
	else:
		bateau = Embarcation.new(); add_child(bateau); bateau.preparer(m, R, 6.0); bateau.temps = monde.temps; bateau.assistance = 1.0 if reglages.aide else 0.0
		pagayeur = Pagayeur.new(); add_child(pagayeur); pagayeur.preparer(bateau, joueur); pagayeur.facile = reglages.facile; vie.bateau = bateau
		bateau.choc.connect(_choc); bateau.coup_de_pagaie.connect(_coup); joueur.placer(bateau.yeux())
	if monde.b.get("extreme", false):
		course = Course.new(); add_child(course); course.preparer(R, m, vie_couleur()); course.compte.connect(_compte); course.porte.connect(_porte)
		if bateau: course.fixer(bateau.coque, CADRANS[m]); bateau.tenu = true; bateau.envol.connect(func() -> void: sons.jouer("envol", null, 0.55, randf_range(0.9, 1.1))); bateau.retombee.connect(_gerbe); _creer_embruns()
	await _preparer_effets(); joueur.recentrer(true)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if not joueur.vr and not absent and auto == Vector2.ZERO else Input.MOUSE_MODE_VISIBLE
	joueur.fondu_cible = 0.0; etat = Etat.JEU; joueur.veille = Joueur.Veille.JEU
	var gestes := {
		"kayak": "Tenez la pagaie à deux mains et plongez les pales de chaque côté\n(ou poussez le stick gauche pour vous laisser porter)", "canoe": "Une main en haut, une main en bas : plongez la pale et tirez l'eau\n(ou poussez le stick gauche pour vous laisser porter)",
		"rafting": "Une rame dans chaque main : levez les poignées, poussez, recommencez\n(ou poussez le stick gauche pour vous laisser porter)", "canyoning": "Avancez au stick gauche ou à la gâchette droite, tournez au stick droit.\nDans les bassins, nagez avec les bras"}
	if reglages.facile and m != "canyoning": gestes[m] = CONSIGNE
	var clavier := "Z Q S D ou flèches : %s  ·  souris : regarder  ·  Échap : menu" % ("marcher et nager" if m == "canyoning" else ("avancer, tourner, freiner  ·  Maj : accélérer" if reglages.facile else "pagayer"))
	if course:   # la premiere fois, le depart attend que l'on ait lu
		if not _expliques.has(m): _expliques[m] = true; course.attente = 10.9; _dire((gestes[m] if joueur.vr else clavier) + "\nPassez dans les portes de lumière : chaque porte manquée coûte 5 secondes", 8.0)
	else: _dire((gestes[m] if joueur.vr else clavier) + "\nSuivez la lumière et éveillez les lotus", 9.0)
	if absent: _pause()

const CONSIGNE := "Gâchette droite : avancer et accélérer\nGâchette gauche : freiner  ·  Stick : tourner\n(ou pagayez vous-même, si le cœur vous en dit)"

func vie_couleur() -> Color:
	if monde and monde.b.has("couleur"): return monde.b.couleur
	return {"kayak": Color(1.0, 0.70, 0.80), "canoe": Color(0.55, 0.95, 1.0), "rafting": Color(1.0, 0.80, 0.42), "canyoning": Color(0.62, 1.0, 0.86)}[mode]

# ------------------------------------------------------------------ evenements
func _choix(id: String) -> void:
	sons.jouer("valider", null, 0.55)
	if Biomes.tous().has(id): _lancer(id); return
	match id:
		"mode_balade", "mode_extreme":
			reglages.extreme = id == "mode_extreme"; _ecrire_reglages(); panneau.queue_free(); _panneau_menu(); panneau.ouverture = 0.75
		"tunnel": reglages.tunnel = not reglages.tunnel; joueur.tunnel_actif = reglages.tunnel; panneau.renommer(id, _txt(id)); _ecrire_reglages()
		"aide":
			reglages.aide = not reglages.aide; panneau.renommer(id, _txt(id)); _ecrire_reglages()
			if bateau: bateau.assistance = 1.0 if reglages.aide else 0.0
		"facile":
			reglages.facile = not reglages.facile; panneau.renommer(id, _txt(id)); _ecrire_reglages()
			if pagayeur: pagayeur.facile = reglages.facile
		"recentrer": joueur.recentrer()
		"quitter": get_tree().quit()
		"reprendre": _fermer_pause()
		"recommencer": _lancer(parcours)
		"menu": _menu()

## Casque retire, menu du systeme par-dessus le jeu, ou sans casque fenetre quittee : la partie attend.
func _casque(porte_: bool) -> void:
	absent = not porte_ and etat == Etat.CHARGE
	if not porte_ and etat == Etat.JEU: _pause()

func _notification(q: int) -> void:
	if joueur == null or joueur.vr or auto != Vector2.ZERO: return
	if q == NOTIFICATION_APPLICATION_FOCUS_OUT: _casque.call_deferred(false)   # plus tard : pendant une annonce, add_child est refuse
	elif q == NOTIFICATION_APPLICATION_FOCUS_IN:
		_casque.call_deferred(true); if panneau: panneau.ouverture = 0.0   # le clic qui ramene dans la fenetre n'appuie sur aucun bouton

func _pause() -> void:
	etat = Etat.PAUSE; bulle.visible = false; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; sons.regler("corde", 0.0)
	if canyon: sons.regler("rapide", 0.0)
	if course: sons.regler("vent", 0.12)
	var liste := [["reprendre", "Reprendre la course" if course else "Reprendre la balade"], ["recommencer", "Recommencer"], ["menu", "Changer de parcours" if course else "Changer de balade"], ["recentrer", "Recentrer la vue"], ["tunnel", _txt("tunnel")]]
	if bateau: liste.append(["facile", _txt("facile")]); liste.append(["aide", _txt("aide")])
	_petit_panneau("Pause", "", liste)

func _petit_panneau(titre: String, sous: String, liste: Array) -> void:
	panneau = Panneau.new(); add_child(panneau)
	var h := 0.30 + 0.175 * liste.size() + (0.075 * (1 + sous.count("\n")) + 0.07 if sous != "" else 0.0)
	panneau.set_meta("haut", h); _placer_panneau()
	var f := Panneau.plaque(Vector2(1.10, h), null, Color(0.07, 0.07, 0.19, 0.72)); f.position = Vector3(0, 0, -1.72); (f.material_override as ShaderMaterial).render_priority = 18; panneau.add_child(f)
	var y := h * 0.5 - 0.13; var t := Panneau.texte(titre, 0.12, Color(1.0, 0.92, 0.78)); t.position = Vector3(0, y, -1.70); panneau.add_child(t); y -= 0.16
	if sous != "": var u := Panneau.texte(sous, 0.055, Color(1.0, 0.93, 0.88), 0.98); var hs := 0.075 * (1 + sous.count("\n")); u.position = Vector3(0, y - hs * 0.5 + 0.025, -1.70); panneau.add_child(u); y -= hs + 0.07
	for b in liste: panneau.bouton(b[0], b[1], Transform3D(Basis(), Vector3(0, y, -1.69)), Vector2(0.92, 0.145)); y -= 0.172
	panneau.choisi.connect(_choix)

## Le petit panneau se place devant le regard ; dans l'eau jusqu'au cou, il remonte pour ne pas tremper.
func _placer_panneau() -> void:
	if panneau == null or not panneau.has_meta("haut") or monde == null: return
	if not joueur.vr: joueur.tangage = 0.0; joueur.placer(joueur.base)   # a l'ecran, qui regardait l'eau ou le ciel ne verrait pas le panneau
	var h: float = panneau.get_meta("haut"); var o := joueur.cam.global_position; o.y += clampf(monde.R.eau_y(-o.z) + 0.08 + h * 0.5 - o.y, 0.0, 0.6)
	panneau.global_transform = Transform3D(Basis(Vector3.UP, joueur.cam.global_transform.basis.get_euler().y), o); a_bord = joueur.base.affine_inverse() * panneau.global_transform

func _fermer_pause() -> void:
	if panneau: panneau.queue_free(); panneau = null
	etat = Etat.JEU; bulle.visible = bulle_t > 0.0   # le conseil interrompu revient
	if not joueur.vr: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _finir() -> void:
	etat = Etat.FIN; bulle.visible = false; sons.jouer("fin", null, 0.8); Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if course: _finir_course(); return
	var m := int(duree / 60.0); var t := ("%d min %02d s" % [m, int(duree) % 60]) if m > 0 else "%d s" % int(duree)
	_petit_panneau("Belle balade !", "%d lotus éveillé%s sur %d\n%s au fil de l'eau" % [vie.ouverts, "s" if vie.ouverts > 1 else "", vie.lotus.size(), t], [["menu", "Choisir une autre balade"], ["recommencer", "Refaire cette balade"]])

func _finir_course() -> void:
	var t := course.total(); var avant: float = records.get(parcours, 0.0); var record := avant <= 0.0 or t < avant
	if record: records[parcours] = t; _ecrire_reglages()
	var l := "Portes : %d sur %d" % [course.passees, course.portes.size()] + ("   ·   pénalités : %d s" % int(course.ratees * Course.PENALITE) if course.ratees > 0 else "   ·   sans faute !")
	var md := Course.medaille(parcours, t); l = ["Médaille d'or", "Médaille d'argent", "Médaille de bronze"][md] + "\n" + l
	_petit_panneau(Course.temps(t), l + "\n" + (("Nouveau record !" if avant > 0.0 else "Premier record enregistré !") if record else "Votre record : " + Course.temps(avant)), [["recommencer", "Rejouer"], ["menu", "Choisir un autre parcours"]])
	var me := Formes.medaille(METAUX[md]); me.position = Vector3(0, 0.62, -1.68); panneau.add_child(me)

func _compte(n: int) -> void:
	if n > 0: _dire(str(n), 1.05); sons.jouer("note", null, 0.8, 0.75); bulle.pixel_size = 0.0034
	else:
		_dire("Partez !", 1.3); sons.jouer("note", null, 1.0, 1.5); bulle.pixel_size = 0.0026
		if bateau: bateau.tenu = false
	for k in 2: joueur.vibrer(k, 0.3 if n > 0 else 0.7, 0.06 if n > 0 else 0.2)

func _porte(ok: bool, n: int, _total: int, ou: Vector3) -> void:
	if ok:
		sons.note(parcours, n - 1, ou); sons.jouer("envol", null, 0.30, 1.35)
		if bateau: bateau.pousser(1.1)
	else: sons.jouer("choc", null, 0.35, 0.6)
	for k in 2: joueur.vibrer(k, 0.45 if ok else 0.2, 0.10)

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
	var q := 1 if Monde.mobile else 2
	Eclats.lancer(self, Eclats.gouttes(int(90 * q * (0.5 + 0.5 * f)), Vector3.UP * (2.6 + 2.0 * f), 38.0, 0.5), ou)
	Eclats.lancer(self, Eclats.brume(5 * q, Vector3.UP * (1.0 + 0.8 * f), 0.6, 1.1), ou)

## Retombee d'un bateau : deux gerbes s'ouvrent de part et d'autre de la proue.
func _gerbe(f: float, ou: Vector3) -> void:
	sons.jouer("plouf", null, 0.20 + 0.75 * f, randf_range(0.80, 0.98)); if f > 0.55: sons.jouer("choc", null, 0.25 * f, 0.55)
	for k in 2: joueur.vibrer(k, 0.25 + 0.75 * f, 0.10 + 0.20 * f)
	var av := bateau.avant(); var dr := bateau.droite(); var la: float = bateau.c.dw
	var q := 1 if Monde.mobile else 2
	for sg: float in [-1.0, 1.0]:
		var ici := ou + av * 1.6 + dr * sg * (la + 0.35); var vers := dr * sg * (1.6 + 1.8 * f) + Vector3.UP * (1.8 + 3.4 * f)
		Eclats.lancer(self, Eclats.gouttes(int((60 + 120 * f) * q), bateau.vit * 1.02 + av * 0.8 + vers, 14.0, 0.40), ici)
		Eclats.lancer(self, Eclats.brume(int((2 + 3 * f) * q), bateau.vit * 0.95 + vers * 0.6, 0.5, 1.2), ici)

## Embruns a la proue dans les rapides, en Extreme.
func _creer_embruns() -> void:
	embruns = GPUParticles3D.new(); embruns.amount = 80 if Monde.mobile else 160; embruns.lifetime = 0.8; embruns.local_coords = false; embruns.amount_ratio = 0.0; embruns.visibility_aabb = AABB(Vector3(-12, -4, -12), Vector3(24, 8, 24))
	var pm := ParticleProcessMaterial.new(); pm.direction = Vector3(0, 1, -0.25); pm.spread = 62.0; pm.initial_velocity_min = 0.9; pm.initial_velocity_max = 3.4; pm.inherit_velocity_ratio = 0.97; pm.gravity = Vector3(0, -8.5, 0); pm.scale_min = 0.4; pm.scale_max = 1.7; pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(float(bateau.c.dw) + 0.35, 0.05, 0.5); embruns.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	embruns.process_material = pm; embruns.draw_pass_1 = Eclats.voile(Vector2(0.022, 0.070)); embruns.position = Vector3(0, 0.12, -2.0 if mode != "rafting" else -1.8); bateau.add_child(embruns)

func _dire(t: String, d := 6.5) -> void:
	bulle.pixel_size = 0.066 / 64.0; bulle.text = t; bulle_t = d; bulle.visible = true; bulle_fond.visible = false
	for i in 2: await get_tree().process_frame
	bulle_fond.visible = false; var bo := bulle.get_aabb().size; bulle_fond.visible = true
	var ta := Vector2(bo.x + 0.16, bo.y + 0.11); (bulle_fond.mesh as QuadMesh).size = ta; (bulle_fond.material_override as ShaderMaterial).set_shader_parameter("taille", ta)

# ------------------------------------------------------------------ boucle
func _process(dt0: float) -> void:
	var dt := clampf(dt0, 0.0005, 0.04)
	if monde: monde.fige = etat == Etat.CHARGE
	if etat == Etat.CHARGE or monde == null: return
	if joueur.presse("recentrer"): joueur.recentrer()
	if joueur.presse("menu"):
		if etat == Etat.JEU: _pause()
		elif etat == Etat.PAUSE: _fermer_pause()
	monde.fige = etat == Etat.PAUSE
	if etat == Etat.JEU:
		if duree < 20.0 and duree + dt >= 20.0 and joueur.vr and pagayeur and pagayeur.facile and not pagayeur.a_avance: _dire(CONSIGNE, 9.0)   # toujours pas parti : on le redit une fois
		duree += dt
	if etat == Etat.JEU or etat == Etat.FIN:
		var retenu := false
		if course and etat == Etat.JEU:
			retenu = course.actualiser(dt, bateau.pos if bateau else canyon.oeil)
		if bateau:
			bateau.temps = monde.temps; bateau.avancer(dt, pagayeur.actualiser(dt)); joueur.placer(bateau.yeux())
			var rel := absf(bateau.rot); joueur.tunnel = lerpf(joueur.tunnel, clampf(rel * 0.9 - 0.12, 0.0, 0.55) + 0.25 * monde.R.remous(-bateau.pos.z) + (0.35 if bateau.en_air and bateau.t_air > 0.12 else 0.0), 1.0 - exp(-4.0 * dt))
			if embruns: embruns.amount_ratio = 0.0 if bateau.en_air else clampf(monde.R.remous(-bateau.pos.z) * 1.3 - 0.15, 0.0, 1.0)
			if course: sons.regler("vent", clampf((bateau.vit.length() - 2.5) * 0.045, 0.06, 0.42) + (0.30 if bateau.en_air else 0.0))
			sons.regler("rapide", 0.75 * monde.R.remous(-bateau.pos.z)); if bateau.arrive and etat == Etat.JEU: _finir()
		elif canyon:
			canyon.temps = monde.temps
			if not retenu: canyon.actualiser(dt)
			else: canyon.patienter(dt)
			if canyon.etat in [Canyon.E.SAUT, Canyon.E.PLONGEE, Canyon.E.TYRO] or canyon.descente > 0.3: bulle_t = minf(bulle_t, 1.0)   # consigne obeie : elle s'efface
			if course: course.suivre(dt, joueur)
			sons.regler("corde", 0.30 if canyon.descente > 0.3 or canyon.etat == Canyon.E.TYRO else 0.0); if course: sons.regler("vent", 0.10 + clampf(canyon.allure() * 0.035, 0.0, 0.50))
			var g := canyon.etat == Canyon.E.GLISSE; sons.regler("rapide", 0.7 if g else 0.0)
			if canyon.arrive and etat == Etat.JEU: _finir()
		if etat == Etat.FIN and panneau: panneau.global_transform = joueur.base * a_bord   # le bateau glisse encore : le panneau reste a bord
	elif etat == Etat.MENU: joueur.placer(joueur.base)
	elif etat == Etat.PAUSE: joueur.placer(joueur.base); joueur.tunnel = lerpf(joueur.tunnel, 0.0, 1.0 - exp(-6.0 * dt))
	var tete := joueur.cam.global_position
	if etat == Etat.PAUSE or joueur.couvert: pass   # rien a mesurer : casque pose, l'image tourne au ralenti
	elif not Monde.mobile: monde.surveiller_pc(dt0, joueur.lire_cadence() if joueur.vr else 60.0)
	elif joueur.vr: monde.surveiller(dt0, joueur)
	if course: course.cadran.visible = etat == Etat.JEU   # rien ne se dessine par-dessus le menu de pause
	if vie and course: vie.viser = course.prochaine(); vie.apres = course.prochaine(1)
	if vie: vie.actualiser(dt, tete, 8.0 if canyon else (13.0 if bateau else 9.0))
	if porte: porte.rotation.z += dt * 0.25
	var sous := canyon != null and canyon.sous_eau(); monde.plonger(sous); sons.sous_eau(sous, dt)
	if panneau: panneau.actualiser(joueur, dt)
	if bulle.visible:
		bulle_t -= dt; var b := joueur.cam.global_transform; var av := -b.basis.z; av.y = 0.0; av = av.normalized(); var but := tete + av * 2.3 + Vector3(0, 0.42, 0)
		var suit := bulle.global_position + tete - _tete_avant   # le texte voyage avec le joueur ; seul le regard l'entraine en douceur
		bulle.global_position = suit.lerp(but, 1.0 - exp(-3.5 * dt)) if _bulle_la else but; bulle.look_at(bulle.global_position * 2.0 - tete, Vector3.UP); bulle.modulate.a = clampf(bulle_t, 0, 1); bulle.outline_modulate.a = 0.85 * bulle.modulate.a; (bulle_fond.material_override as ShaderMaterial).set_shader_parameter("opacite", bulle.modulate.a)
		if bulle_t <= 0.0: bulle.visible = false
	_bulle_la = bulle.visible; _tete_avant = tete
var _tete_avant := Vector3.ZERO
var _bulle_la := false
