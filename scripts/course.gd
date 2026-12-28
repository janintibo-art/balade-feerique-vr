class_name Course extends Node3D
## Mode Extreme : compte a rebours, chrono, portes de lumiere, penalites.
signal compte(n: int)                                   # 3, 2, 1, puis 0 = partez
signal porte(ok: bool, n: int, total: int, ou: Vector3)
const PENALITE := 5.0
var R: Riviere
var genre := ""
var portes: Array = []      # {s, e, r, n, m, etat, t} ; etat 0 = a venir, 1 = passee, 2 = ratee
var suivante := 0
var passees := 0
var ratees := 0
var chrono := 0.0
var attente := 3.9
var parti := false
var cadran: Label3D
var teinte := Color.WHITE
var _dernier := 4
var _t := 0.0
var _cap := 0.0

func preparer(riv: Riviere, g: String, c: Color) -> void:
	R = riv; genre = g; teinte = c
	if g == "canyoning": _portes_canyon()
	else: _portes_bateau()
	portes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.s < b.s)
	var places: Dictionary = R.cfg.get("portes", {})   # porte n : ecart choisi a la main
	for k: String in places: portes[int(k)].e = float(places[k])
	for p in portes: _fabriquer(p)
	cadran = Panneau.texte("", 0.092 if g != "canyoning" else 0.060, Color(1, 0.97, 0.88), 0.0, 26); cadran.no_depth_test = g == "canyoning"; add_child(cadran); _ecrire()
	cadran.outline_size = 50; cadran.outline_modulate.a = 1.0   # une bande sombre et pleine : devant l'avant du raft, le soleil ou l'ecume, les lettres blanches se perdaient
	if g == "canyoning":   # le reflet du guide passe juste derriere : sans fond, il efface les chiffres
		var f := Panneau.plaque(Vector2(0.86, 0.105), null, Color(0.07, 0.07, 0.19, 0.62)); f.position.z = -0.010; (f.material_override as ShaderMaterial).render_priority = 18; cadran.add_child(f)

func _poser(s: float, e: float, y: float, r: float) -> void: portes.append({"s": s, "e": e, "y": y, "r": r, "etat": 0, "t": 0.0})

func _portes_bateau() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = int(R.cfg.graine) + 77; var r := 2.6 if genre != "rafting" else 3.2; var s := 56.0; var cote := 1.0
	while s < R.longueur - 42.0:
		var saute := false
		for c in R.chutes: if c[2] < 6.0 and s > c[0] - 26.0 and s < c[0] + c[2] + 40.0: s = c[0] + c[2] + 40.5; saute = true
		if saute: continue
		# il faut quitter le milieu pour passer, mais le bord de la porte suffit
		var e := cote * minf(r + rng.randf_range(0.2, 1.1), maxf(R.demi_largeur(s) - r * 0.55 - 1.0, 1.0))
		for q in R.rochers: # du cote libre du rocher, meme s'il est un peu avant la porte
			if q.y > s - 24.0 and q.y < s + 8.0: e = -signf(R.ecart(q.x, q.y)) * absf(e)
		cote = -signf(e); _poser(s, e, 1.15, r); s += clampf(R.vitesse(s + 20.0) * rng.randf_range(8.6, 10.4), 38.0, 74.0)
	# une porte dans les airs, sur la trajectoire du vol, au bord de chaque grande chute
	for c in R.chutes:
		if c[2] < 6.0:
			var h := R.eau_y(c[0] - 2.0) - R.eau_y(c[0] + 2.2); _poser(c[0] + 2.2, 0.0, maxf(h - minf(0.35 + 0.14 * float(c[1]), 1.5), 1.0), r * 1.25)

func _portes_canyon() -> void:
	var act: Array = R.cfg.activites; var fin := 14.0
	for i in R.chutes.size():
		var c: Array = R.chutes[i]; var c0: float = c[0]
		if c0 - fin > 24.0: _poser(lerpf(fin, c0, 0.55), 1.5 * (1.0 if i % 2 == 0 else -1.0), 0.55, 1.35)
		match act[i]:
			"saut":
				var h: float = 0.45 * c[1]; var t := (1.7 + sqrt(2.89 + 16.4 * h)) / 8.2; var s := c0 - 0.4 + 2.7 * t
				_poser(s, 0.0, R.eau_y(c0 - 1.0) + 1.07 - h - R.eau_y(s), 1.7)
			"toboggan":
				for k in 3:
					var s: float = c0 + float(c[2]) * [0.24, 0.52, 0.80][k]; _poser(s, 1.25 * signf(sin((s - c0) * 0.33)), 0.75, 1.0)
			"tyrolienne":
				var l: float = R.cfg.tyro[str(i)]; var a := Canyon.cable(R, i, 0.0); var b := Canyon.cable(R, i, 1.0)
				for u in [0.30, 0.62]:
					var p := Canyon.cable(R, i, u); _poser(-p.z, R.ecart(p.x, -p.z), p.y - 0.95 - R.eau_y(-p.z), 1.9)
				fin = c0 + l; assert(a != b); continue
		fin = c0 + float(c[2])

func _fabriquer(p: Dictionary) -> void:
	var s: float = p.s; var k := sqrt(1.0 + pow(R.dcx(s), 2.0)); var calme := R.eau_y(s - 14.0) - R.eau_y(s + 1.0) < 0.2 and maxf(maxf(R.remous(s), R.remous(s - 6.0)), R.remous(s - 12.0)) < 0.05
	var n := Formes.porte(p.r, teinte, float(p.y) if calme else 0.0); var an: MeshInstance3D = n.get_node("Anneau")
	n.position = Vector3(R.cx(s) + float(p.e) * k, R.eau_y(s) + float(p.y), -s); n.rotation.y = atan2(-R.dcx(s), 1.0); add_child(n)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.disable_fog = true; m.albedo_color = teinte; m.render_priority = 5
	an.material_override = m; p["n"] = n; p["m"] = m; p["l"] = []
	for q: MeshInstance3D in n.get_children():
		q.visibility_range_end = 170.0
		if q != an: p.l.append(q.material_override)

## p = position du joueur ; rend vrai tant que le depart n'est pas donne.
func actualiser(dt: float, p: Vector3) -> bool:
	_t += dt
	if not parti:
		attente -= dt; var q := int(ceil(attente))
		if q < _dernier: _dernier = q; compte.emit(maxi(q, 0))
		if attente <= 0.0: parti = true
	else: chrono += dt
	var s := -p.z
	while suivante < portes.size() and s >= float(portes[suivante].s):
		var g: Dictionary = portes[suivante]; var ok := absf(R.ecart(p.x, s) - float(g.e)) < float(g.r)
		g.etat = 1 if ok else 2; g.t = 0.0; suivante += 1
		if ok: passees += 1
		else: ratees += 1
		porte.emit(ok, passees, portes.size(), (g.n as Node3D).global_position)
	for i in range(maxi(suivante - 3, 0), mini(suivante + 6, portes.size())):
		var g: Dictionary = portes[i]; var n: Node3D = g.n; var m: StandardMaterial3D = g.m; n.rotation.z += dt * (0.5 if i == suivante else 0.2)
		var pres := smoothstep(0.4, 3.4, float(g.s) - s) if g.etat == 0 else 1.0
		if g.etat == 0:
			var f := (1.55 + 0.45 * sin(_t * 5.0)) * (0.58 if Monde.mobile else 1.0) if i == suivante else (0.85 if Monde.mobile else 0.55)   # sans halo, trop vif vire au blanc
			m.albedo_color = Color(teinte.r * f, teinte.g * f, teinte.b * f, (0.96 if i == suivante else 0.55) * pres)
		else:
			g.t += dt; var f := clampf(1.0 - float(g.t) / 0.7, 0.0, 1.0); n.visible = f > 0.0
			if g.etat == 1: n.scale = Vector3.ONE * (1.0 + 0.9 * (1.0 - f)); m.albedo_color = Color(teinte.r * 1.6, teinte.g * 1.6, teinte.b * 1.6, f * 0.8)
			else: m.albedo_color = Color(1.0, 0.16, 0.12, f * 0.8)
		for l: ShaderMaterial in g.l: l.set_shader_parameter("teinte", m.albedo_color)
	_ecrire()
	return not parti

## En bateau, le cadran tient a la coque : ni la houle ni la vitesse ne l'en decollent.
func fixer(coque: Node3D, t: Transform3D) -> void: cadran.reparent(coque, false); cadran.transform = t
## A pied, il flotte bas devant le regard ; il suit la tete, et tourne avec un peu de retard. A appeler une fois le joueur place.
func suivre(dt: float, joueur: Joueur) -> void:
	var b := joueur.cam.global_transform; var but := atan2(b.basis.z.x, b.basis.z.z); _cap = lerp_angle(_cap, but, 1.0 - exp(-7.0 * dt)) if absf(wrapf(but - _cap, -PI, PI)) < 1.2 else but
	cadran.global_transform = Transform3D(Basis(Vector3.UP, _cap) * Basis(Vector3.RIGHT, -0.36), b.origin + Basis(Vector3.UP, _cap) * Vector3(0, -0.52, -1.35))

func prochaine(k := 0) -> Vector3: return (portes[suivante + k].n as Node3D).global_position if suivante + k < portes.size() else Vector3.ZERO
func total() -> float: return chrono + ratees * PENALITE
func _ecrire() -> void: cadran.text = "%s    portes %d/%d" % [temps(chrono), passees, portes.size()] + ("    +%d s" % int(ratees * PENALITE) if ratees > 0 else "")
## 0 = or, 1 = argent, 2 = bronze.
static func medaille(cle: String, t: float) -> int:
	var m: Array = Biomes.tous()[cle].get("medailles", [0.0, 0.0]); return 0 if t <= m[0] else (1 if t <= m[1] else 2)
static func temps(t: float) -> String:
	var d := int(round(t * 10.0)); return "%d:%02d.%d" % [d / 600, d / 10 % 60, d % 10]
