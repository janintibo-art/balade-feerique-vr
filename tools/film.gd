extends Node
const Pilote := preload("res://tools/pilote.gd")
# Joue le vrai jeu tout seul et prend des captures : -- mode ordreX,ordreY vitesse prefixe repere[:cap:tangage]...
# repere = temps de jeu en secondes, ou « sN » pour se placer a N metres de la source et naviguer 4 s avant la photo ;
# « fin » pour aller jusqu'a l'arrivee et photographier son panneau ; « sN_M » pour se placer a N et prendre la photo a M metres, « _M » pour continuer jusqu'a M. Ordre « auto » : vise les portes.
var auto := false
var jeu: Node
func _process(_d: float) -> void:
	if not auto or not jeu or jeu.etat != 1: return
	if jeu.bateau: jeu.joueur.ordre_auto = Pilote.bateau(jeu.bateau, jeu.course)
	elif jeu.canyon: jeu.joueur.ordre_auto = Pilote.canyon(jeu.canyon, jeu.course, jeu.joueur)

func _ready() -> void:
	var a := OS.get_cmdline_user_args(); var m = load("res://scenes/main.tscn").instantiate(); var o := a[1].split_floats(",")
	add_child(m); var v := float(a[2])
	while m.etat != 0: await get_tree().process_frame
	if a[0] != "menu":
		m.auto = Vector2(0, 1); m._lancer(a[0]); await get_tree().process_frame
		while m.etat != 1: await get_tree().process_frame
	else: for i in 90: await get_tree().process_frame
	m.joueur.ordre_auto = Vector2(o[0], o[1]) if o.size() > 1 else Vector2.ZERO; Engine.time_scale = v; Engine.max_fps = 0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	auto = a[1] == "auto"; jeu = m
	var debut := Time.get_ticks_msec(); var img := 0
	for k in range(4, a.size()):
		var cible := a[k].split(":"); var T := float(cible[0]); var M := -1.0
		if cible[0].contains("_") and a[0] != "menu": M = float(cible[0].get_slice("_", 1)); T = m.duree + 300.0; cible[0] = cible[0].get_slice("_", 0)
		if cible[0].begins_with("s"):
			var s := float(cible[0].substr(1)); if M < 0.0: T = m.duree + 4.0
			if m.bateau: var b: Embarcation = m.bateau; b.pos = Vector3(b.R.cx(s), b.R.eau_y(s), -s); b.cap = atan2(-b.R.dcx(s), 1.0); b.vit = b.R.courant(b.pos.x, s); b.rot = 0.0
			elif m.canyon: var c: Canyon = m.canyon; c.oeil = Vector3(c.R.cx(s), c.R.eau_y(s) + 0.6, -s); c.idx = 0; c.s_min = s - 1.0; c.etat = Canyon.E.MARCHE; while c.idx < c.R.chutes.size() and c.R.chutes[c.idx][0] < s: c.idx += 1
			m.vie.guide_pos = Vector3.ZERO; m.bulle.visible = false
		if cible[0] == "fin":
			while m.etat == 1: await get_tree().process_frame; img += 1
			Engine.time_scale = 1.0
			var t1 := Time.get_ticks_msec() + 2500
			while Time.get_ticks_msec() < t1: await get_tree().process_frame
		if cible.size() > 2: m.joueur.cap = deg_to_rad(float(cible[1])); m.joueur.tangage = deg_to_rad(float(cible[2]))
		while m.duree < T and a[0] != "menu" and m.etat == 1:
			if M > 0.0 and -(m.bateau.pos.z if m.bateau else m.canyon.oeil.z) >= M: break
			await get_tree().process_frame; img += 1
		if a[0] == "menu":
			if cible[0].begins_with("mode_"): m._choix(cible[0]); m.panneau.ouverture = 1.0
			for l: Label3D in m.panneau.find_children("*", "Label3D", true, false):   # l'image montre le menu du casque, sans le numero de version, qui n'est pose qu'a la fabrication
				if l.text.begins_with("Aucun casque"): l.hide(); (l.get_parent().get_child(l.get_index() - 1) as Node3D).hide()
				if l.text.begins_with("version"): l.hide()
			for i in 20: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://captures/%s_%d.png" % [a[3], k - 3])
		var p: float = m.bateau.progres() if m.bateau else (m.canyon.progres() if m.canyon else 0.0)
		print("%s t=%.0f progres=%.2f etat=%s lotus=%s fps=%.0f%s" % [a[3], m.duree, p, m.etat, m.vie.ouverts if m.vie else 0, Engine.get_frames_per_second(), (" canyon=%d s=%.0f y=%.1f" % [m.canyon.etat, -m.canyon.oeil.z, m.canyon.oeil.y]) if m.canyon else ""])
	print("duree reelle ", (Time.get_ticks_msec() - debut) / 1000.0, " s, images ", img)
	get_tree().quit()
