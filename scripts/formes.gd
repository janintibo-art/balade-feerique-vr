class_name Formes extends RefCounted
## Embarcations, pagaies, mains : maillages generes. L'avant est vers -Z, l'eau est a y = 0.

static func peinture(rugosite := 0.4, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true
	m.roughness = rugosite; m.metallic = metal; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func masque() -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/masque.gdshader"); m.render_priority = -10
	return m

static func noeud(mesh: Mesh, mat: Material, nom: String, ombre := true) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = mesh; n.material_override = mat; n.name = nom
	if not ombre: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

# ------------------------------------------------------------------ kayak
static func _large_kayak(z: float) -> float: return 0.34 * pow(maxf(1.0 - pow(absf(z) / 2.25, 2.3), 0.0), 0.72)

static func _haut_kayak(x: float, z: float) -> float:
	var a := absf(z) / 2.25; var f := clampf(x / maxf(_large_kayak(z), 0.001), -1.0, 1.0)
	return 0.15 + 0.20 * pow(a, 3.0) + 0.095 * pow(1.0 - f * f, 0.45) * (1.0 - a * 0.6)

## Sommet peint sur le pont du kayak, e au-dessus de la coque.
static func _sur_pont(g: Geo, x: float, z: float, e: float, col: Color) -> void:
	var n := Vector3(_haut_kayak(x - 0.004, z) - _haut_kayak(x + 0.004, z), 0.008, _haut_kayak(x, z - 0.004) - _haut_kayak(x, z + 0.004)).normalized()
	g.p(Vector3(x, _haut_kayak(x, z), z) + n * e, n, Vector2.ZERO, col)

static func kayak() -> Node3D:
	var r := Node3D.new(); r.name = "Kayak"
	var L := 2.25; var W := 0.34; var g := Geo.new(); var ns := 72; var nc := 18
	var creme := Color(0.98, 0.94, 0.87); var corail := Color(0.95, 0.42, 0.42); var ors := Color(0.95, 0.76, 0.36); var rose := Color(0.99, 0.72, 0.76); var noir := Color(0.16, 0.13, 0.18)
	# coque puis pont : une seule section fermee
	for j in ns + 1:
		var u := -1.0 + 2.0 * j / ns; var a := absf(u)
		var w := W * pow(maxf(1.0 - pow(a, 2.3), 0.0), 0.72); var plat := 0.15 + 0.20 * pow(a, 3.0); var quille := -0.13 + 0.30 * pow(a, 4.5)
		for i in nc * 2:
			var an := TAU * i / (nc * 2); var x := -cos(an) * w; var y: float; var col := corail
			if i <= nc:
				y = plat - (plat - quille) * pow(sin(an), 0.75)
				col = creme if i > 1 and i < nc - 1 else ors
			else: y = plat + 0.095 * pow(absf(sin(an)), 0.9) * (1.0 - a * 0.6)
			g.p(Vector3(x, y, u * L), Vector3.UP, Vector2.ZERO, col)
	for j in ns:
		for i in nc * 2:
			var b := (i + 1) % (nc * 2)
			g.quad(j * nc * 2 + i, j * nc * 2 + b, (j + 1) * nc * 2 + b, (j + 1) * nc * 2 + i)
	g.normales()
	r.add_child(noeud(g.maillage(), peinture(0.28), "Coque"))
	# peinture du pont : panneau clair, filets, anneaux d'or et branches de cerisier
	var d := Geo.new(); var pose := func(x: float, z: float, e: float, col: Color) -> void: _sur_pont(d, x, z, e, col)
	for c in [-1.0, 1.0]:
		var z0: float = -1.60 if c < 0.0 else 1.60; var z1: float = -0.24 if c < 0.0 else 0.50
		var demi := func(t: float) -> float: return 0.40 * _large_kayak(lerpf(z0, z1, t)) * sqrt(sin(clampf(t * 2.0, 0.0, 1.0) * PI / 2.0))
		var st := d.v.size()
		for j in 37:
			var t := pow(j / 36.0, 1.5); var w: float = demi.call(t)
			for i in 9: _sur_pont(d, lerpf(-w, w, i / 8.0), lerpf(z0, z1, t), 0.003, rose.lerp(creme, t * 0.65))
		for j in 36:
			for i in 8: Motifs.face(d, st + j * 9 + i, st + j * 9 + i + 1, st + (j + 1) * 9 + i + 1, st + (j + 1) * 9 + i)
		for q in [[0.004, 0.011, creme], [0.021, 0.0055, ors]]:
			var bord: Array[Vector2] = []
			for k in range(-36, 37):
				var t := pow(absf(k) / 36.0, 1.5); bord.append(Vector2(signf(k) * (demi.call(t) + q[0]), lerpf(z0, z1, t) - (-c) * -q[0] * (1.0 - clampf(t * 12.0, 0, 1))))
			Motifs.trace(d, pose, bord, q[1], q[1], 0.0036, q[2])
		for q in [[1.70, 0.055, ors], [1.77, 0.014, creme]]:
			var l: float = _large_kayak(q[0]) * 0.985; var an: Array[Vector2] = []
			for k in 25: an.append(Vector2(-cos(PI * k / 24.0) * l, c * q[0]))
			Motifs.trace(d, pose, an, q[1], q[1], 0.004, q[2])
	var prune := Color(0.42, 0.20, 0.26); var blanc := Color(1.0, 0.95, 0.96); var vif := Color(0.96, 0.52, 0.66)
	for c in [-1.0, 1.0]:
		var br: Array[Vector2] = []
		for k in 15: var t := k / 14.0; br.append(Vector2(c * (lerpf(0.262, 0.118, t) + 0.018 * sin(t * 9.0 + c)), lerpf(-0.86, -1.60, t)))
		Motifs.trace(d, pose, br, 0.011, 0.004, 0.0042, prune)
		for q in [[4, 0.055, -0.075], [8, -0.035, -0.085], [11, 0.030, -0.075]]:
			var p: Vector2 = br[q[0]]; Motifs.trace(d, pose, [p, p + Vector2(c * q[1] * 0.6, q[2] * 0.45), p + Vector2(c * q[1], q[2])], 0.006, 0.0025, 0.0042, prune)
	for q in [[-0.232, -0.93, 0.040, 0.2], [-0.176, -1.03, 0.030, 1.0], [-0.214, -1.14, 0.046, 0.5], [-0.150, -1.24, 0.026, 0.1], [-0.172, -1.37, 0.038, 0.9], [-0.118, -1.49, 0.024, 0.4],
			[0.240, -0.98, 0.028, 0.7], [0.196, -1.08, 0.044, 0.1], [0.222, -1.21, 0.028, 1.1], [0.156, -1.30, 0.040, 0.6], [0.166, -1.44, 0.028, 0.0], [0.112, -1.55, 0.030, 0.8]]:
		Motifs.fleur(d, pose, Vector2(q[0], q[1]), q[2], q[3], 0.0050, blanc, vif, ors)
	Motifs.fleur(d, pose, Vector2(0, -1.16), 0.082, PI / 2.0, 0.0046, ors, ors, ors); Motifs.fleur(d, pose, Vector2(0, -1.16), 0.074, PI / 2.0, 0.0054, blanc, vif, ors)
	r.add_child(noeud(d.maillage(), peinture(0.30), "Decor", false))
	# hiloire et jupe
	var h := Geo.new(); var pts := []; var ry := []
	for k in 33:
		var a := TAU * k / 32.0; pts.append(Vector3(cos(a) * 0.235, 0.262 + 0.012 * sin(a), 0.12 + sin(a) * 0.43)); ry.append(0.018)
	h.tube(pts, ry, 8, ors)
	var tissu := Color(0.20, 0.23, 0.38)
	for k in 33:
		var a := TAU * k / 32.0
		var bas := h.p(Vector3(cos(a) * 0.23, 0.262, 0.12 + sin(a) * 0.42), Vector3.UP, Vector2.ZERO, tissu)
		h.p(Vector3(cos(a) * 0.19, 0.33, 0.22 + sin(a) * 0.24), Vector3.UP, Vector2.ZERO, tissu.lightened(0.08))
		h.p(Vector3(cos(a) * 0.17, 0.46, 0.26 + sin(a) * 0.14), Vector3.UP, Vector2.ZERO, tissu.lightened(0.02))
		if k > 0:
			h.quad(bas - 3, bas, bas + 1, bas - 2); h.quad(bas - 2, bas + 1, bas + 2, bas - 1)
	h.normales()
	r.add_child(noeud(h.maillage(), peinture(0.75), "Jupe"))
	# elastiques et leurs attaches, gourde, ligne de vie, poignee de proue
	var e := Geo.new(); var haut := func(x: float, z: float, y: float) -> Vector3: return Vector3(x, _haut_kayak(x, z) + y, z)
	var poses := func(x: float, z: float, y: float, col: Color) -> void: _sur_pont(e, x, z, y, col)
	for q in [[-0.205, -0.42, 0.190, -0.80], [0.205, -0.42, -0.190, -0.80], [-0.190, -0.80, 0.190, -0.80]]:
		var el := []; var re := []
		for k in 17:
			var t := k / 16.0; var x := lerpf(q[0], q[2], t); el.append(haut.call(x, lerpf(q[1], q[3], t), 0.007 + (0.063 * pow(maxf(1.0 - absf(x - 0.01) / 0.100, 0.0), 0.60) if q[1] != q[3] else 0.0))); re.append(0.0048)
		e.tube(el, re, 6, noir)
	for q in [[-0.205, -0.42], [0.205, -0.42], [-0.190, -0.80], [0.190, -0.80]]:
		Motifs.disque(e, poses, Vector2(q[0], q[1]), 0.019, 0.005, noir); Motifs.disque(e, poses, Vector2(q[0], q[1]), 0.009, 0.011, ors)
	var ga: Vector3 = haut.call(-0.008, -0.50, 0.033); var gb: Vector3 = haut.call(0.026, -0.70, 0.033); var gd := (gb - ga).normalized()
	Motifs.rondin(e, ga, gb, 0.030, 14, Color(0.16, 0.62, 0.66)); Motifs.rondin(e, gb - gd * 0.004, gb + gd * 0.030, 0.019, 12, ors); e.tube([ga + gd * 0.06, ga + gd * 0.075], [0.0306, 0.0306], 14, creme)
	for c in [-1.0, 1.0]:
		var li := []; var rl := []
		for k in 31:
			var z := lerpf(-0.20, -1.98, k / 30.0); li.append(haut.call(c * _large_kayak(z) * 0.90, z, 0.007)); rl.append(0.0036)
		e.tube(li, rl, 5, creme)
		for z in [-0.42, -0.80, -1.20, -1.60]: Motifs.disque(e, poses, Vector2(c * _large_kayak(z) * 0.90, z), 0.012, 0.012, noir)
	Motifs.rondin(e, haut.call(0.0, -1.985, 0.030) - Vector3(0.05, 0, 0), haut.call(0.0, -1.985, 0.030) + Vector3(0.05, 0, 0), 0.011, 10, noir)
	e.tube([haut.call(0.0, -2.05, 0.0), haut.call(0.0, -1.985, 0.030)], [0.004, 0.004], 5, creme)
	r.add_child(noeud(e.maillage(), peinture(0.6), "Accastillage", false))
	r.add_child(lampion(Vector3(0, 0.30, -1.62), 0.55, Color(1.0, 0.58, 0.42)))
	return r

# ------------------------------------------------------------------ canoe
static func bois(rugosite := 0.42) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/bois.gdshader"); m.set_shader_parameter("bruit", load("res://assets/bruit.png")); m.set_shader_parameter("rugosite", rugosite if not Monde.mobile else rugosite + 0.14); m.set_shader_parameter("contraste", 0.6 if Monde.mobile else 1.0)
	return m

static func _large_canoe(z: float) -> float: return 0.46 * pow(maxf(1.0 - pow(absf(z) / 2.5, 2.6), 0.0), 0.62)

## Point de la coque : z le long, an autour (0 = bord gauche, PI / 2 = quille, PI = bord droit), ep vers l'interieur.
static func _canoe(z: float, an: float, ep: float) -> Vector3:
	var a := minf(absf(z) / 2.5, 1.0); var w := maxf(_large_canoe(z) - ep, 0.001); var plat := 0.27 + 0.26 * pow(a, 4.0); var quille := -0.13 + 0.16 * pow(a, 6.0) + ep
	return Vector3(-cos(an) * w, plat - (plat - quille) * pow(maxf(sin(an), 0.0), 0.55), z)

## Sommet pose sur la coque, sens = 1 dehors, -1 dedans, e au-dessus de la surface.
static func _sur_coque(g: Geo, z: float, an: float, sens: float, e: float, uv: Vector2, col: Color) -> void:
	var ep := 0.0 if sens > 0.0 else 0.022
	var da := _canoe(z, minf(an + 0.03, PI), ep) - _canoe(z, maxf(an - 0.03, 0.0), ep); var dz := _canoe(z + 0.01, an, ep) - _canoe(z - 0.01, an, ep)
	var n := da.cross(dz).normalized()
	if n.dot(Vector3(-cos(an), -0.4 * sin(an), 0)) < 0.0: n = -n
	g.p(_canoe(z, an, ep) + n * e * sens, n * sens, uv, col)

static func canoe() -> Node3D:
	var r := Node3D.new(); r.name = "Canoe"
	var L := 2.5; var W := 0.46; var ns := 48
	var b1 := Color(0.72, 0.44, 0.24); var b2 := Color(0.58, 0.33, 0.18); var clair := Color(0.90, 0.68, 0.44); var ors := Color(0.97, 0.80, 0.42); var creme := Color(0.98, 0.93, 0.82); var glyphe := Color(0.16, 0.66, 0.68)
	# lames de cedre, de largeur egale au milieu de la coque
	var lames := 11; var ang := [0.0]; var pas := 0.0; var lg := 0.0; var fin := 400
	for k in fin: pas += _canoe(0, PI * k / fin, 0).distance_to(_canoe(0, PI * (k + 1) / fin, 0))
	for k in fin:
		lg += _canoe(0, PI * k / fin, 0).distance_to(_canoe(0, PI * (k + 1) / fin, 0))
		if lg >= pas * ang.size() / (lames * 2.0) and ang.size() < lames * 2: ang.append(PI * (k + 1) / fin)
	ang.append(PI)
	var g := Geo.new()
	for sens in [1.0, -1.0]:
		for q in lames:
			var alea := absf(sin(q * 12.9898 + (0.0 if sens > 0.0 else 4.1)) * 43758.5453); alea -= floorf(alea)
			var col := b1.lerp(b2, alea) if sens > 0.0 else clair.darkened(0.16 * alea); var st := g.v.size()
			for j in ns + 1:
				var z := lerpf(-L, L, float(j) / ns)
				for i in 3: _sur_coque(g, z, ang[q * 2 + i], sens, 0.0, Vector2(z + q * 1.73, (q * 2 + i) * pas / (lames * 2.0) + q * 0.37), col)
			for j in ns:
				for i in 2: Motifs.face(g, st + j * 3 + i, st + j * 3 + i + 1, st + (j + 1) * 3 + i + 1, st + (j + 1) * 3 + i)
	r.add_child(noeud(g.maillage(), bois(0.36), "Coque"))
	# membrures, plats-bords, barrots, bancs, petits ponts des pointes
	var h := Geo.new()
	for m in 14:
		var z0 := -2.08 + m * 0.32; var st := h.v.size()
		for k in 25:
			var an := lerpf(0.02, PI - 0.02, k / 24.0)
			for q in [[-0.024, 0.0], [-0.019, 0.009], [0.019, 0.009], [0.024, 0.0]]: _sur_coque(h, z0 + q[0], an, -1.0, q[1], Vector2(k * 0.045 + m, q[0] * 1.5 + m * 0.31), b1.darkened(0.12))
		for k in 24:
			for i in 3: Motifs.face(h, st + k * 4 + i, st + k * 4 + i + 1, st + (k + 1) * 4 + i + 1, st + (k + 1) * 4 + i)
	for c in [-1.0, 1.0]:
		var pts := []; var ry := []; var st := h.v.size()
		for j in 41:
			var z := lerpf(-L, L, j / 40.0); pts.append(Vector3(c * _large_canoe(z), 0.275 + 0.26 * pow(absf(z) / L, 4.0), z)); ry.append(0.020)
		h.tube(pts, ry, 10, clair); Motifs.fil(h, st, Vector3.BACK)
	for z in [-0.62, 1.35]:
		var lw := _large_canoe(z) - 0.012; var st := h.v.size()
		h.tube([Vector3(-lw, 0.245, z), Vector3(-lw * 0.55, 0.226, z), Vector3(0, 0.215, z), Vector3(lw * 0.55, 0.226, z), Vector3(lw, 0.245, z)], [0.018, 0.020, 0.026, 0.020, 0.018], 10, b2); Motifs.fil(h, st, Vector3.RIGHT)
	for z in [0.42, -1.45]:
		for k in 5:
			var zz: float = z - 0.13 + 0.065 * k; var lw := _large_canoe(zz) - 0.030
			Motifs.latte(h, Vector3(-lw, 0.180, zz), Vector3(lw, 0.180, zz), Vector3.UP, 0.028, 0.011, clair.darkened(0.10 * (k % 2)))
	for c in [-1.0, 1.0]:
		var st := h.v.size()
		for j in 11:
			var z: float = c * lerpf(2.47, 2.02, j / 10.0); var w := _large_canoe(z) - 0.008
			for i in 9:
				var f := i / 4.0 - 1.0; var zz: float = z - c * 0.05 * (1.0 - f * f) * (j / 10.0)
				h.p(Vector3(f * w, 0.284 + 0.26 * pow(absf(zz) / L, 4.0) + 0.018 * (1.0 - f * f), zz), Vector3(f * 0.25, 1, 0).normalized(), Vector2(zz, f * w), b1)
		for j in 10:
			for i in 8: Motifs.face(h, st + j * 9 + i, st + j * 9 + i + 1, st + (j + 1) * 9 + i + 1, st + (j + 1) * 9 + i)
	r.add_child(noeud(h.maillage(), bois(0.44), "Bois"))
	# frise peinte sur les flancs, fleur sur le pont de proue, couvertures pliees sur le banc
	var d := Geo.new()
	for c in [0.0, 1.0]:
		var pose := func(z: float, v: float, e: float, col: Color) -> void:
			var a := minf(absf(z) / 2.5, 1.0); var an := asin(pow(clampf(v / (0.40 + 0.26 * pow(a, 4.0) - 0.16 * pow(a, 6.0)), 0.0, 1.0), 1.0 / 0.55)); _sur_coque(d, z, an if c == 0.0 else PI - an, 1.0, e, Vector2.ZERO, col)
		for v in [0.052, 0.172]:
			var li: Array[Vector2] = []
			for k in 61: li.append(Vector2(lerpf(-2.28, 2.28, k / 60.0), v))
			Motifs.trace(d, pose, li, 0.007, 0.007, 0.0035, creme)
		var on: Array[Vector2] = []
		for k in 181: var z := lerpf(-2.25, 2.25, k / 180.0); on.append(Vector2(z, 0.112 + 0.026 * sin(z * TAU / 0.30)))
		Motifs.trace(d, pose, on, 0.020, 0.020, 0.0040, glyphe)
		for k in range(-7, 7):
			Motifs.disque(d, pose, Vector2(k * 0.30 + 0.075, 0.100), 0.011, 0.0040, ors); Motifs.disque(d, pose, Vector2(k * 0.30 + 0.225, 0.124), 0.011, 0.0040, ors)
	var pont := func(x: float, z: float, e: float, col: Color) -> void:
		var f := clampf(x / maxf(_large_canoe(z) - 0.008, 0.01), -1.0, 1.0); d.p(Vector3(x, 0.284 + 0.26 * pow(absf(z) / L, 4.0) + 0.018 * (1.0 - f * f) + e + 0.002, z), Vector3.UP, Vector2.ZERO, col)
	Motifs.fleur(d, pont, Vector2(0, -2.085), 0.050, PI / 2.0, 0.002, creme, glyphe.lightened(0.25), ors)
	Motifs.coussin(d, Vector3(-0.10, 0.214, -1.45), Vector3(0.200, 0.024, 0.125), Color(0.14, 0.42, 0.50)); Motifs.coussin(d, Vector3(-0.10, 0.258, -1.45), Vector3(0.192, 0.022, 0.118), Color(0.93, 0.62, 0.36))
	for x in [-0.20, -0.17, 0.0]: Motifs.coussin(d, Vector3(x, 0.258, -1.45), Vector3(0.010 if x < -0.18 else (0.006 if x < 0.0 else 0.014), 0.0228, 0.1190), creme)
	r.add_child(noeud(d.maillage(), peinture(0.55), "Decor", false))
	# potence de proue et sa lanterne
	var p := Geo.new()
	p.tube([Vector3(0, 0.40, -2.22), Vector3(0, 0.62, -2.265), Vector3(0, 0.86, -2.29), Vector3(0, 1.03, -2.26), Vector3(0, 1.13, -2.16), Vector3(0, 1.15, -2.06), Vector3(0, 1.13, -1.98), Vector3(0, 1.128, -1.975)], [0.022, 0.020, 0.018, 0.016, 0.014, 0.012, 0.010, 0.0005], 9, b2)
	p.tube([Vector3(0, 1.135, -1.985), Vector3(0, 1.09, -1.98)], [0.004, 0.004], 5, creme)
	Motifs.fil(p, 0, Vector3.UP); r.add_child(noeud(p.maillage(), bois(0.45), "Potence"))
	r.add_child(lampion(Vector3(0, 0.80, -1.98), 1.0, Color(1.0, 0.66, 0.30)))
	var l := OmniLight3D.new(); l.position = Vector3(0, 0.78, -1.90); l.light_color = Color(1.0, 0.72, 0.40); l.light_energy = 1.5; l.omni_range = 4.6; l.omni_attenuation = 1.2; l.shadow_enabled = false; r.add_child(l)
	r.add_child(couvercle(func(u: float) -> float: return W * pow(maxf(1.0 - pow(absf(u), 2.6), 0.0), 0.62) - 0.012, func(u: float) -> float: return 0.262 + 0.26 * pow(absf(u), 4.0), L * 0.985))
	return r

## Couvercle invisible : empeche l'eau de la riviere d'apparaitre dans la coque.
static func couvercle(largeur: Callable, hauteur: Callable, L: float) -> MeshInstance3D:
	var g := Geo.new()
	for j in 33:
		var u := -1.0 + j / 16.0; var w: float = maxf(largeur.call(u), 0.0); var y: float = hauteur.call(u)
		g.p(Vector3(-w, y, u * L), Vector3.UP, Vector2.ZERO, Color.WHITE); g.p(Vector3(w, y, u * L), Vector3.UP, Vector2.ZERO, Color.WHITE)
	for j in 32: g.quad(j * 2, j * 2 + 1, j * 2 + 3, j * 2 + 2)
	return noeud(g.maillage(), masque(), "Couvercle", false)

# ------------------------------------------------------------------ raft
const BOUDIN := 0.27   # rayon du boudin

## Trace du boudin : [s, centre, dehors] ; s en metres depuis le milieu de la proue, positif a droite.
static func _fil_raft() -> Array:
	var pts: Array[Vector3] = []
	for k in 361:
		var a := -PI / 2.0 + TAU * (k - 180) / 360.0
		var z := signf(sin(a)) * pow(absf(sin(a)), 0.42) * 1.75
		pts.append(Vector3(signf(cos(a)) * pow(absf(cos(a)), 0.42) * 0.80, 0.20 + 0.34 * pow(clampf((absf(z) / 1.75 - 0.55) / 0.45, 0, 1), 2.0), z))
	var longs := []; longs.resize(361); longs[180] = 0.0
	for k in 180:
		longs[181 + k] = longs[180 + k] + pts[180 + k].distance_to(pts[181 + k])
		longs[179 - k] = longs[180 - k] - pts[180 - k].distance_to(pts[179 - k])
	var fil := []
	for k in 361:
		var t := pts[k + 1 if k < 360 else 1] - pts[k - 1 if k > 0 else 359]; t.y = 0.0; t = t.normalized()
		fil.append([longs[k], pts[k], Vector3(t.z, 0, -t.x)])
	return fil

## Coupe du boudin a la longueur s : [centre, dehors].
static func _coupe(fil: Array, s: float) -> Array:
	var s2 := wrapf(s, fil[0][0], fil[360][0]); var i0 := 0; var i1 := 360
	while i1 - i0 > 1:
		var m := (i0 + i1) / 2
		if fil[m][0] <= s2: i0 = m
		else: i1 = m
	var t := inverse_lerp(fil[i0][0], fil[i1][0], s2)
	return [fil[i0][1].lerp(fil[i1][1], t), fil[i0][2].lerp(fil[i1][2], t).normalized()]

## Pose un sommet sur la toile : b autour du boudin (0 = dehors, 90 degres = dessus, 180 = dedans), e au-dessus.
static func _sur(g: Geo, cp: Array, b: float, e: float, col: Color) -> void:
	var o: Vector3 = cp[1]; var c: Vector3 = cp[0]; var d := o * cos(b); d.y += sin(b)
	g.p(c + d * (BOUDIN + e), d, Vector2.ZERO, col)

## Morceau de toile colle sur le boudin, de s0 a s1 et de b0 a b1 ; bosse = hauteur au milieu (poignees).
static func _ruban(g: Geo, fil: Array, s0: float, s1: float, b0: float, b1: float, e: float, ns: int, nb: int, col: Color, bosse := 0.0) -> void:
	var st := g.v.size()
	for k in ns + 1:
		var t := float(k) / ns; var cp := _coupe(fil, lerpf(s0, s1, t))
		for i in nb + 1: _sur(g, cp, lerpf(b0, b1, float(i) / nb), e + bosse * sin(PI * t), col)
	for k in ns:
		for i in nb: Motifs.face(g, st + k * (nb + 1) + i, st + k * (nb + 1) + i + 1, st + (k + 1) * (nb + 1) + i + 1, st + (k + 1) * (nb + 1) + i)

static func _pastille(g: Geo, fil: Array, s: float, b: float, rayon: float, e: float, col: Color) -> void:
	var st := g.v.size()
	for j in 3:
		for k in 15:
			var a := TAU * k / 14; _sur(g, _coupe(fil, s + cos(a) * rayon * j / 2.0), b + sin(a) * rayon * j / 2.0 / BOUDIN, e, col)
	for j in 2:
		for k in 14: Motifs.face(g, st + (j + 1) * 15 + k, st + (j + 1) * 15 + k + 1, st + j * 15 + k + 1, st + j * 15 + k)

## Petale peint : part du pied du lotus (s = 0, angle b0), se penche de "ang" et se redresse vers la pointe ; sens = 1 dedans, -1 dehors.
static func _petale(g: Geo, fil: Array, b0: float, sens: float, ang: float, l: float, w: float, e: float, pied: Color, pointe: Color) -> void:
	var st := g.v.size(); var p := Vector2.ZERO; var n := 12
	for j in n + 1:
		var t := float(j) / n; var a := ang * (1.0 - 0.38 * t); var dir := Vector2(sin(a), cos(a)); var cote := Vector2(cos(a), -sin(a))
		var ww := w * pow(sin(PI * pow(t, 0.78)), 0.85)
		for i in 5:
			var u := -1.0 + i * 0.5; var q := p + cote * ww * u
			_sur(g, _coupe(fil, q.x), b0 - sens * q.y / BOUDIN, e, pied.lerp(pointe, clampf(t * 0.95 + absf(u) * 0.22, 0, 1)))
		p += dir * l / n
	for j in n:
		for i in 4: Motifs.face(g, st + j * 5 + i, st + j * 5 + i + 1, st + (j + 1) * 5 + i + 1, st + (j + 1) * 5 + i)

static func raft() -> Node3D:
	var r := Node3D.new(); r.name = "Raft"
	var turq := Color(0.10, 0.62, 0.66); var orange := Color(0.98, 0.58, 0.20); var ors := Color(0.96, 0.78, 0.36); var creme := Color(0.98, 0.94, 0.85); var noir := Color(0.15, 0.18, 0.23)
	var g := Geo.new(); var hw := 0.80; var hl := 1.75; var n := 128; var nc := 20
	var fil := _fil_raft(); var demi: float = fil[360][0]; var pas := 2.0 * demi / n
	var coupe := (floorf(0.76 / pas) + 0.5) * pas   # couture entre l'orange et le turquoise
	for k in n + 1:
		var s := -demi + k * pas; var teinte := orange if absf(s) < coupe or absf(s) > demi - coupe else turq; var cp := _coupe(fil, s)
		for i in nc + 1: _sur(g, cp, TAU * i / nc, 0.0, teinte)
		if k > 0:
			for i in nc:
				var q := g.v.size() - nc - 1 + i; g.quad(q, q + 1, q - nc, q - nc - 1)
	# renforts, passepoils et coutures
	_ruban(g, fil, -demi, demi, deg_to_rad(-8), deg_to_rad(20), 0.0090, n, 2, ors)
	_ruban(g, fil, -demi, demi, deg_to_rad(118), deg_to_rad(123), 0.004, n, 1, creme)
	for c in [-1.0, 1.0]:
		for q in [coupe, demi - coupe]: _ruban(g, fil, c * q - pas * 0.72, c * q + pas * 0.72, 0.0, TAU, 0.005, 2, nc, creme)
		for q in [1.75, 2.45, 3.15]: _ruban(g, fil, c * q - 0.035, c * q + 0.035, 0.0, TAU, 0.0035, 1, nc, turq.darkened(0.22))
		# poignees de la proue
		_ruban(g, fil, c * 0.46 - 0.105, c * 0.46 + 0.105, deg_to_rad(133), deg_to_rad(139), 0.006, 10, 1, noir, 0.040)
		for q in [-0.105, 0.105]: _pastille(g, fil, c * 0.46 + q, deg_to_rad(136), 0.040, 0.005, orange.darkened(0.28))
	# corde de vie, passee dans ses anneaux
	var na := 15; var co := []; var rc := []
	for k in na:
		var s := (k + 0.5) * 2.0 * demi / na - demi
		_pastille(g, fil, s, deg_to_rad(74), 0.042, 0.005, noir if absf(absf(s) - demi * 0.5) < demi * 0.5 - coupe else orange.darkened(0.28))
	for k in na * 10 + 1:
		var cp := _coupe(fil, k * 2.0 * demi / (na * 10) - demi); var b := deg_to_rad(74.0 - 17.0 * pow(absf(cos(PI * k / 10.0)), 1.4))
		co.append(cp[0] + (cp[1] * cos(b) + Vector3.UP * sin(b)) * (BOUDIN + 0.013)); rc.append(0.0085)
	g.tube(co, rc, 6, creme)
	# le lotus peint a la proue, dedans et dehors
	for sens in [1.0, -1.0]:
		var pied := deg_to_rad(149.0 if sens > 0.0 else 27.0); var rang := 0
		for q in [[1.32, 0.135], [0.88, 0.155], [0.45, 0.172], [0.0, 0.182]]:
			for c in ([-1.0, 1.0] if q[0] > 0.0 else [1.0]):
				_petale(g, fil, pied, sens, c * q[0], q[1] * 1.07, 0.036, 0.0045 + rang * 0.0008, creme, creme)
				_petale(g, fil, pied + 0.012 * sens, sens, c * q[0], q[1], 0.028, 0.0049 + rang * 0.0008, Color(0.95, 0.36, 0.56), Color(1.0, 0.86, 0.90))
			rang += 1
		_pastille(g, fil, 0.0, pied, 0.020, 0.0085, ors)
		if sens < 0.0: continue
		for c in [0.030, 0.052]:
			var st := g.v.size()
			for k in 25:
				var x := lerpf(-1.0, 1.0, k / 24.0) * (0.20 if c < 0.04 else 0.13); var cp := _coupe(fil, x)
				for q in [-1.0, 1.0]: _sur(g, cp, pied + (c + 0.006 * sin(x * 46.0) + q * 0.0045) / BOUDIN, 0.005, creme)
			for k in 24: Motifs.face(g, st + k * 2, st + k * 2 + 1, st + k * 2 + 3, st + k * 2 + 2)
	# traverses gonflees et leurs sangles
	for z in [-0.92, 0.78]:
		g.tube([Vector3(-0.72, 0.21, z), Vector3(0.72, 0.21, z)], [0.20, 0.20], 20, turq.lightened(0.10))
		for x in [-0.36, 0.36]: g.tube([Vector3(x - 0.03, 0.21, z), Vector3(x + 0.03, 0.21, z)], [0.2035, 0.2035], 20, turq.darkened(0.25))
		g.tube([Vector3(-0.035, 0.21, z), Vector3(0.035, 0.21, z)], [0.2035, 0.2035], 20, creme)
	r.add_child(noeud(g.maillage(), peinture(0.46), "Boudins", false))
	# l'ombre est portee par une chambre a air un peu plus mince : la toile ne se fait plus d'ombre a elle-meme
	var o := Geo.new()
	for k in 65:
		var cp := _coupe(fil, -demi + k * 2.0 * demi / 64)
		for i in 11: _sur(o, cp, TAU * i / 10, -0.025, noir)
		if k > 0:
			for i in 10:
				var q := o.v.size() - 11 + i; o.quad(q, q + 1, q - 10, q - 11)
	for z in [-0.92, 0.78]: o.tube([Vector3(-0.72, 0.21, z), Vector3(0.72, 0.21, z)], [0.175, 0.175], 10, noir)
	var om := noeud(o.maillage(), peinture(), "Ombre"); om.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; r.add_child(om)
	# plancher gonflable a gros bourrelets
	var f := Geo.new(); var nx := 54
	for j in 13:
		var w := lerpf(-1.0, 1.0, j / 12.0); var y0 := 0.32 * pow(clampf((absf(w) - 0.55) / 0.45, 0, 1), 2.0)
		for i in nx + 1:
			var h := absf(sin(PI * 9.0 * i / nx)); f.p(Vector3(lerpf(-0.76, 0.76, float(i) / nx), y0 + 0.05 * sqrt(h), 1.76 * w), Vector3.UP, Vector2.ZERO, Color(0.16, 0.25, 0.32).lerp(Color(0.40, 0.55, 0.60), sqrt(h)))
	for j in 12:
		for i in nx: f.quad(j * (nx + 1) + i, j * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i + 1, (j + 1) * (nx + 1) + i)
	# cadre de rames, siege et tolets
	var alu := Color(0.78, 0.80, 0.84)
	for z in [-0.42, 0.42]: Motifs.rondin(f, Vector3(-1.02, 0.50, z), Vector3(1.02, 0.50, z), 0.022, 12, alu)
	for x in [-0.84, 0.84]: Motifs.rondin(f, Vector3(x, 0.50, -0.56), Vector3(x, 0.50, 0.56), 0.022, 12, alu)
	for c in [-1.0, 1.0]:
		f.tube([Vector3(c * 0.98, 0.49, -0.42), Vector3(c * 0.98, 0.60, -0.42)], [0.026, 0.020], 8, ors)
		var an := []; var ra := []
		for k in 13: an.append(Vector3(c * 0.98, 0.645 + 0.052 * sin(TAU * k / 12), -0.42 + 0.052 * cos(TAU * k / 12))); ra.append(0.010)
		f.tube(an, ra, 6, ors)
	var si := Geo.new()
	for k in 6: Motifs.rondin(si, Vector3(-0.34, 0.47, 0.22 + k * 0.07), Vector3(0.34, 0.47, 0.22 + k * 0.07), 0.037, 12, Color(0.80, 0.55, 0.33).darkened(0.08 * (k % 2)))
	Motifs.fil(si, 0, Vector3.RIGHT); r.add_child(noeud(si.maillage(), bois(0.5), "Siege"))
	# sac etanche cale a la proue
	var jaune := Color(0.99, 0.80, 0.26); var sac := Vector3(-0.14, 0.235, -1.33)
	f.tube([sac + Vector3(-0.27, 0, 0), sac + Vector3(-0.26, 0, 0), sac + Vector3(-0.23, 0, 0), sac + Vector3(0.16, 0, 0), sac + Vector3(0.21, 0, 0), sac + Vector3(0.24, 0, 0), sac + Vector3(0.30, 0.01, 0)], [0.002, 0.085, 0.108, 0.108, 0.090, 0.055, 0.045], 16, jaune)
	for x in [-0.15, 0.09]: f.tube([sac + Vector3(x - 0.014, 0, 0), sac + Vector3(x + 0.014, 0, 0)], [0.1105, 0.1105], 16, noir)
	f.tube([sac + Vector3(0.285, 0.01, -0.06), sac + Vector3(0.285, 0.01, 0.06)], [0.026, 0.026], 8, noir)
	f.normales()
	r.add_child(noeud(f.maillage(), peinture(0.60), "Cadre"))
	r.add_child(lampion(Vector3(0, 0.80, -1.72), 0.7, Color(1.0, 0.70, 0.32)))
	r.add_child(couvercle(func(u: float) -> float: return hw * pow(maxf(1.0 - pow(absf(u), 5.0), 0.0), 0.42), func(u: float) -> float: return 0.44 + 0.34 * pow(clampf((absf(u) - 0.55) / 0.45, 0, 1), 2.0), hl))
	return r

static func lampion(pos: Vector3, e: float, teinte: Color) -> MeshInstance3D:
	var g := Plantes.lanterne()
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.albedo_color = teinte; m.emission_enabled = true; m.emission = teinte; m.emission_energy_multiplier = 0.55
	m.roughness = 0.6; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var n := noeud(g, m, "Lampion", false); n.position = pos; n.scale = Vector3.ONE * e * 0.62
	return n

# ------------------------------------------------------------------ pagaies (axe = X, centre = origine)
static func pale(g: Geo, c: Vector3, axe: Vector3, plat: Vector3, l: float, w: float, c1: Color, c2: Color) -> void:
	var nor := axe.cross(plat).normalized(); var n := 20
	var large := func(t: float) -> float: return w * (0.17 + 0.83 * smoothstep(0.0, 0.48, t)) * sqrt(maxf(1.0 - pow(maxf(t - 0.52, 0.0) / 0.48, 2.5), 0.0))
	for face in 2:
		var sg := 1.0 if face == 0 else -1.0
		var pose := func(s: float, x: float, e: float, col: Color) -> void:
			var t := s / l; var ww := maxf(large.call(t), 0.0005); var u := clampf(x / ww, -1.0, 1.0)
			var h := sg * 0.008 * (1.0 - u * u) * minf(1.0, ww / 0.03) + 0.022 * u * u * ww / w - 0.03 * t * t
			var nn := (nor - plat * (u * (0.044 * ww / w - 0.016 * sg) / ww) + axe * (0.06 * t / l)).normalized() * sg
			g.p(c + axe * s + plat * u * ww + nor * h + nn * e, nn, Vector2.ZERO, col)
		var st := g.v.size()
		for j in n + 1:
			var t := 1.0 - pow(1.0 - float(j) / n, 1.8); var ww: float = large.call(t); var k := clampf((minf(ww, (1.0 - t) * l) - 0.012) / maxf(ww, 0.0005), 0.0, 1.0)
			for q in [[-1.0, c2], [-k, c2], [-k, c1], [-k * 0.5, c1], [0.0, c1], [k * 0.5, c1], [k, c1], [k, c2], [1.0, c2]]: pose.call(t * l, q[0] * ww, 0.0, q[1])
		for j in n:
			for i in [0, 2, 3, 4, 5, 7]: Motifs.face(g, st + j * 9 + i, st + j * 9 + i + 1, st + (j + 1) * 9 + i + 1, st + (j + 1) * 9 + i)
		Motifs.fleur(g, pose, Vector2(l * 0.60, 0.0), w * 0.42, 0.0, 0.0016, Color(1.0, 0.96, 0.90), c2, c1.darkened(0.15))

static func pagaie_double() -> MeshInstance3D:
	var g := Geo.new(); var ors := Color(0.95, 0.76, 0.36)
	g.tube([Vector3(-0.72, 0, 0), Vector3(-0.2, 0, 0), Vector3(0.2, 0, 0), Vector3(0.72, 0, 0)], [0.0155, 0.0165, 0.0165, 0.0155], 10, Color(0.96, 0.92, 0.86))
	for x in [-0.70, -0.16, 0.16, 0.70]: g.tube([Vector3(x - 0.02, 0, 0), Vector3(x + 0.02, 0, 0)], [0.0195, 0.0195], 10, ors)
	pale(g, Vector3(0.68, 0, 0), Vector3.RIGHT, Vector3.UP, 0.46, 0.095, Color(0.96, 0.45, 0.45), ors)
	pale(g, Vector3(-0.68, 0, 0), Vector3.LEFT, Vector3.UP, 0.46, 0.095, Color(0.96, 0.45, 0.45), ors)
	return noeud(g.maillage(), peinture(0.32), "Pagaie")

## Pagaie simple : la poignee est a l'origine, la pale vers +X.
static func pagaie_simple() -> MeshInstance3D:
	var g := Geo.new(); var teck := Color(0.78, 0.52, 0.29)
	g.tube([Vector3(0, 0, 0), Vector3(0.45, 0, 0), Vector3(0.92, 0, 0)], [0.015, 0.0165, 0.0165], 10, teck)
	Motifs.rondin(g, Vector3(0, -0.058, 0), Vector3(0, 0.058, 0), 0.0185, 14, teck.darkened(0.2))
	pale(g, Vector3(0.88, 0, 0), Vector3.RIGHT, Vector3.UP, 0.56, 0.105, teck.lightened(0.12), Color(0.30, 0.80, 0.78))
	Motifs.fil(g, 0, Vector3.RIGHT); return noeud(g.maillage(), bois(0.38), "Pagaie")

## Rame : le tolet est a l'origine, la pale vers +X, la poignee vers -X.
static func rame() -> MeshInstance3D:
	var g := Geo.new(); var frene := Color(0.93, 0.75, 0.49); var ors := Color(0.96, 0.78, 0.36)
	g.tube([Vector3(-0.70, 0, 0), Vector3(0, 0, 0), Vector3(1.36, 0, 0)], [0.018, 0.022, 0.019], 10, frene)
	Motifs.rondin(g, Vector3(-0.725, 0, 0), Vector3(-0.54, 0, 0), 0.0225, 14, Color(0.16, 0.18, 0.24))
	g.tube([Vector3(-0.06, 0, 0), Vector3(0.06, 0, 0)], [0.030, 0.030], 10, ors)
	pale(g, Vector3(1.32, 0, 0), Vector3.RIGHT, Vector3.UP, 0.62, 0.105, Color(0.98, 0.56, 0.20), ors)
	Motifs.fil(g, 0, Vector3.RIGHT); return noeud(g.maillage(), bois(0.36), "Rame")

## Passage de la pose « grip » de la manette (-Z = du petit doigt vers le pouce, +Y = vers le coude) au gant.
static func prise(gauche: bool) -> Transform3D:
	var x := Vector3.FORWARD * (1.0 if gauche else -1.0); var z := Vector3.UP
	return Transform3D(Basis(x, z.cross(x), z), Vector3.ZERO)

# ------------------------------------------------------------------ main gantee, serree autour d'un axe X passant par l'origine
static func main(gauche: bool) -> MeshInstance3D:
	var g := Geo.new(); var c := Color(0.17, 0.44, 0.54); var cuir := Color(0.93, 0.72, 0.50); var bord := Color(0.97, 0.80, 0.44); var creme := Color(0.98, 0.94, 0.86); var s := -1.0 if gauche else 1.0
	# dos et paume : sections du poignet aux jointures [z, demi-largeur, demi-epaisseur, y du centre]
	var sec := [[0.108, 0.0278, 0.0275, 0.0108], [0.092, 0.0278, 0.0272, 0.0110], [0.072, 0.0350, 0.0250, 0.0150], [0.046, 0.0460, 0.0238, 0.0195], [0.028, 0.0485, 0.0205, 0.0245], [0.013, 0.0480, 0.0150, 0.0300], [0.003, 0.0450, 0.0085, 0.0325], [0.000, 0.0420, 0.0005, 0.0330]]
	var nt := 22; var st := g.v.size()
	for j in sec.size():
		for k in nt + 1:
			var a := TAU * k / nt; var x := signf(cos(a)) * pow(absf(cos(a)), 0.72); var y := signf(sin(a)) * pow(absf(sin(a)), 0.80)
			g.p(Vector3(x * sec[j][1], sec[j][3] + y * sec[j][2], sec[j][0]), Vector3(x, y * 1.6, -0.4 if j > 4 else 0.0).normalized(), Vector2.ZERO, c if y > -0.30 else cuir)
	for j in sec.size() - 1:
		for k in nt: Motifs.face(g, st + j * (nt + 1) + k, st + j * (nt + 1) + k + 1, st + (j + 1) * (nt + 1) + k + 1, st + (j + 1) * (nt + 1) + k)
	# doigts replies : premiere phalange en tissu, le reste en cuir
	for k in 4:
		var x := -s * (0.0355 - 0.0237 * k); var fin: float = [292.0, 300.0, 296.0, 278.0][k]; var gros: float = [1.0, 1.04, 1.0, 0.88][k]
		var pts := []; var ry := []
		for a in 13:
			var t := a / 12.0; var an := deg_to_rad(lerpf(74.0, fin, t)); var R := 0.0290 + 0.0016 * sin(t * PI * 3.0)
			pts.append(Vector3(x * (1.0 - 0.10 * t), sin(an) * R, cos(an) * R)); ry.append(gros * 0.0117 * (1.0 + 0.055 * cos(t * PI * 5.0)) * (1.0 - 0.16 * t) * (1.0 if a < 11 else (0.80 if a == 11 else 0.05)))
		g.tube(pts.slice(0, 6), ry.slice(0, 6), 10, c, Vector3.RIGHT); g.tube(pts.slice(5), ry.slice(5), 10, cuir, Vector3.RIGHT)
		g.tube([pts[5].lerp(pts[4], 0.35), pts[5].lerp(pts[6], 0.35)], [ry[5] * 1.05, ry[5] * 1.05], 10, bord, Vector3.RIGHT)
	var po := []; var rp := []
	for a in 9:
		var t := a / 8.0; var an := deg_to_rad(lerpf(36.0, -112.0, t))
		po.append(Vector3(-s * lerpf(0.040, 0.030, t) - s * 0.020 * sin(t * PI * 0.8), sin(an) * lerpf(0.022, 0.0315, t) + 0.006 * (1.0 - t), cos(an) * lerpf(0.050, 0.0315, t))); rp.append((0.0145 - 0.0022 * t) * (1.0 if a < 7 else (0.80 if a == 7 else 0.05)))
	g.tube(po.slice(0, 5), rp.slice(0, 5), 10, c, Vector3.RIGHT); g.tube(po.slice(4), rp.slice(4), 10, cuir, Vector3.RIGHT); g.tube([po[4].lerp(po[3], 0.22), po[4].lerp(po[5], 0.22)], [rp[4] * 1.07, rp[4] * 1.07], 10, bord, Vector3.RIGHT)
	# poignet serre par une sangle, manchette evasee, doublure sombre
	st = g.v.size()
	for j in 4:
		for k in nt + 1:
			var a := TAU * k / nt; var x := signf(cos(a)) * pow(absf(cos(a)), 0.72); var y := signf(sin(a)) * pow(absf(sin(a)), 0.80); var e := 0.0002 if j == 0 or j == 3 else 0.0022
			g.p(Vector3(x * (0.0278 + e), 0.0108 + y * (0.0275 + e), [0.0945, 0.0955, 0.1080, 0.1090][j]), Vector3(x, y, 0).normalized(), Vector2.ZERO, bord)
	for j in 3:
		for k in nt: Motifs.face(g, st + j * (nt + 1) + k, st + j * (nt + 1) + k + 1, st + (j + 1) * (nt + 1) + k + 1, st + (j + 1) * (nt + 1) + k)
	g.tube([Vector3(0, 0.011, 0.100), Vector3(0, 0.009, 0.116), Vector3(0, 0.006, 0.134), Vector3(0, 0.002, 0.152), Vector3(0, -0.002, 0.168)], [0.0262, 0.0300, 0.0348, 0.0398, 0.0432], 20, c)
	var an := []; var ra := []; var ax := Vector3(0, -0.25, 1.0).normalized(); var lat := Vector3.RIGHT; var hau := ax.cross(lat).normalized()
	for k in 25: an.append(Vector3(0, -0.002, 0.168) + (lat * cos(TAU * k / 24.0) + hau * sin(TAU * k / 24.0)) * 0.0432); ra.append(0.0040)
	var br := Geo.new(); br.tube(an, ra, 8, bord, ax)
	# la manchette est fermee par un medaillon bombe, brode de la meme fleur : on la voit de face quand le bras s'aligne avec le regard
	var medaillon := func(gg: Geo, u: float, v: float, e: float, col: Color) -> void:
		var q := (u * u + v * v) / (0.0430 * 0.0430); gg.p(Vector3(0, -0.002, 0.168) + lat * u + hau * v + ax * (0.0065 * (1.0 - q) - 0.004 + e), (ax + (lat * u + hau * v) * 9.0).normalized(), Vector2.ZERO, col)
	st = g.v.size()
	for j in 5:
		for k in 25: var a := TAU * k / 24.0; medaillon.call(g, cos(a) * 0.0430 * j / 4.0, sin(a) * 0.0430 * j / 4.0, 0.0, c.lerp(creme, 0.10 if j < 3 else 0.0))
	for j in 4:
		for k in 24: Motifs.face(g, st + (j + 1) * 25 + k, st + (j + 1) * 25 + k + 1, st + j * 25 + k + 1, st + j * 25 + k)
	Motifs.fleur(br, func(u: float, v: float, e: float, col: Color) -> void: medaillon.call(br, u, v, e, col), Vector2.ZERO, 0.0250, PI / 2.0, 0.0010, bord.lightened(0.35), bord, bord)
	# petite fleur d'or au dos du gant
	var pose := func(u: float, v: float, e: float, col: Color) -> void:
		var t := clampf(absf(u) / 0.047, 0.0, 1.0); br.p(Vector3(u, 0.0195 + 0.0238 * pow(1.0 - pow(t, 2.8), 0.40) + 0.004 * (0.046 - v) / 0.02 * 0.35 + e, v), Vector3(u * 6.0, 1, 0).normalized(), Vector2.ZERO, col)
	Motifs.fleur(br, pose, Vector2(0, 0.045), 0.0165, PI / 2.0, 0.0012, bord.lightened(0.35), bord, bord)
	var fil_d_or := peinture(0.45); fil_d_or.emission_enabled = true; fil_d_or.emission = Color(1.0, 0.76, 0.38); fil_d_or.emission_energy_multiplier = 0.55
	var m := noeud(g.maillage(), peinture(0.62), "Main" + ("G" if gauche else "D")); m.add_child(noeud(br.maillage(), fil_d_or, "Broderie", false))
	return m

# ------------------------------------------------------------------ ponton de depart, potence de rappel, porte d'arrivee
static func ponton() -> Node3D:
	var r := Node3D.new(); r.name = "Ponton"
	var g := Geo.new(); var bois := Color(0.60, 0.42, 0.28); var n := 15
	for k in n:
		var z := -1.55 + 3.1 * k / (n - 1); var c := bois.lightened(0.10 * ((k * 7) % 5) / 5.0).darkened(0.10 * ((k * 3) % 4) / 4.0); var h := 0.42 + 0.006 * ((k * 5) % 3)
		_boite(g, Vector3(0, h, z), Vector3(1.75, 0.022, 0.098), c)
	for x in [-1.4, 0.0, 1.4]: _boite(g, Vector3(x, 0.36, 0), Vector3(0.06, 0.045, 1.6), bois.darkened(0.3))
	for x in [-1.62, 1.62]:
		for z in [-1.45, 1.45]: g.tube([Vector3(x, -2.6, z), Vector3(x, 1.25 if z < 0 else 0.95, z)], [0.075, 0.068], 9, bois.darkened(0.22))
		g.tube([Vector3(x, 0.86, 1.45), Vector3(x * 1.01, 0.72, 0.0), Vector3(x, 0.86, -1.45)], [0.016, 0.016, 0.016], 6, Color(0.92, 0.84, 0.66))
	g.normales(); r.add_child(noeud(g.maillage(), peinture(0.75), "Bois"))
	for x in [-1.62, 1.62]: r.add_child(lampion(Vector3(x, 1.27, -1.45), 1.05, Color(1.0, 0.68, 0.34)))
	return r

static func _boite(g: Geo, c: Vector3, d: Vector3, col: Color) -> void:
	for ax in 3:
		for s in [-1.0, 1.0]:
			var n := Vector3.ZERO; n[ax] = s; var u := Vector3.ZERO; u[(ax + 1) % 3] = 1.0; var v := n.cross(u)
			var q := []
			for k in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]: q.append(g.p(c + (n + u * k.x + v * k.y) * d, n, Vector2.ZERO, col))
			g.quad(q[0], q[1], q[2], q[3])

## Potence de rappel : le pied est a l'origine, la corde pend a (0, haut, -portee).
static func potence(portee: float, haut: float, corde: float) -> Node3D:
	var r := Node3D.new(); r.name = "Potence"; var g := Geo.new(); var bois := Color(0.52, 0.35, 0.22)
	for x in [-0.95, 0.95]:
		g.tube([Vector3(x, -1.2, 0.35), Vector3(x * 0.92, haut, 0.0)], [0.085, 0.070], 9, bois)
		g.tube([Vector3(x * 0.92, haut - 0.10, 0.02), Vector3(0, haut + 0.05, -portee)], [0.062, 0.050], 9, bois.lightened(0.06))
	g.tube([Vector3(-1.05, haut - 0.02, 0.0), Vector3(1.05, haut - 0.02, 0.0)], [0.066, 0.066], 9, bois.lightened(0.04))
	var ors := Color(0.96, 0.80, 0.42); var an := []; var ra := []
	for k in 17: an.append(Vector3(0.075 * cos(TAU * k / 16), haut - 0.09 + 0.075 * sin(TAU * k / 16), -portee)); ra.append(0.012)
	g.tube(an, ra, 7, ors)
	var cp := []; var cr := []; var n := int(corde / 0.5) + 2
	for k in n: cp.append(Vector3(0, haut - 0.15 - (corde - 0.15) * k / (n - 1), -portee)); cr.append(0.009)
	g.tube(cp, cr, 7, Color(0.98, 0.90, 0.72))
	for k in int(corde / 0.55): g.tube([Vector3(0, haut - 0.6 - k * 0.55, -portee), Vector3(0, haut - 0.655 - k * 0.55, -portee)], [0.0120, 0.0120], 7, Color(0.95, 0.52, 0.45))
	g.normales(); r.add_child(noeud(g.maillage(), peinture(0.7), "Bois")); r.add_child(lampion(Vector3(-1.05, haut + 0.02, 0.0), 0.9, Color(1.0, 0.68, 0.34)))
	return r

## Porte de lumiere qui marque la fin de la balade.
## haut : hauteur du centre au-dessus de l'eau (par defaut celle de l'arrivee) ; calme : l'eau est assez lisse pour un reflet peint.
static func porte(rayon: float, teinte: Color, haut := 1.6, calme := true) -> Node3D:
	var r := Node3D.new(); r.name = "Porte"; var g := Geo.new(); var pts := []; var ry := []
	for k in 65:
		var a := TAU * k / 64.0; pts.append(Vector3(cos(a) * rayon, sin(a) * rayon, 0)); ry.append(0.085)
	g.tube(pts, ry, 10, Color(1, 1, 1, 1))
	for t in 3:
		var p2 := []; var r2 := []
		for k in 129:
			var a := TAU * k / 128.0; var e := 0.22 + 0.05 * sin(a * 6.0); var b := a * 8.0 + TAU * t / 3.0
			p2.append(Vector3(cos(a), sin(a), 0) * (rayon + cos(b) * e) + Vector3(0, 0, sin(b) * e)); r2.append(0.022)
		g.tube(p2, r2, 5, Color(1, 0.96, 0.9, 1))
	var m := StandardMaterial3D.new(); m.albedo_color = teinte; m.vertex_color_use_as_albedo = true; m.emission_enabled = true; m.emission = teinte; m.emission_energy_multiplier = 1.0 if Monde.mobile else 1.5; m.roughness = 0.4
	r.add_child(noeud(g.maillage(), m, "Anneau", false))
	if not Monde.mobile: return r
	var h := Geo.new(); var n := 72   # le Quest n'a ni halo d'image ni vrais reflets : on les peint
	for k in n + 1:
		var a := TAU * k / n; var o := Vector3(cos(a), sin(a), 0); var i := h.v.size()
		for c in [-1.0, 1.0]: h.p(o * rayon, Vector3(-o.y, o.x, 0), Vector2(c, 0), Color.WHITE)
		if k > 0: h.quad(i - 2, i - 1, i + 1, i)
	var ruban := h.maillage()
	for e: float in ([0.0, haut] if calme else [0.0]):
		var ml := ShaderMaterial.new(); ml.shader = load("res://shaders/lueur_porte.gdshader"); ml.set_shader_parameter("teinte", teinte); ml.set_shader_parameter("eau", e); ml.set_shader_parameter("centre", haut); ml.render_priority = 4
		var l := noeud(ruban, ml, "Reflet" if e > 0.0 else "Halo", false); l.extra_cull_margin = 2.0 * e + 1.0; r.add_child(l)
	return r

## Tyrolienne : deux portiques, un cable et un chariot a poignee.
static func tyrolienne(a: Vector3, b: Vector3, f: Callable) -> Node3D:
	var r := Node3D.new(); r.name = "Tyrolienne"; var g := Geo.new(); var pts := []; var ry := []; var av := (b - a); av.y = 0.0; av = av.normalized(); var lat := av.cross(Vector3.UP).normalized()
	for k in 41: pts.append(f.call(k / 40.0)); ry.append(0.016)
	pts.push_front(a - av * 1.6 + Vector3(0, 0.05, 0)); ry.append(0.016); pts.append(b + av * 9.0 + Vector3(0, 0.6, 0)); ry.append(0.016); g.tube(pts, ry, 6, Color(0.62, 0.66, 0.74))
	r.add_child(noeud(g.maillage(), peinture(0.35, 0.6), "Cable", false)); g = Geo.new()
	for q in [[a - av * 0.5, 2.9], [b + av * 9.0 + Vector3(0, 0.6, 0), 5.5]]:
		var o: Vector3 = q[0]; var h: float = q[1]
		for sg in [-1.0, 1.0]: g.tube([o + lat * sg * 1.7 + Vector3.DOWN * h, o + lat * sg * 1.25 + Vector3.UP * 0.12], [0.10, 0.075], 8, Color(0.46, 0.30, 0.20))
		g.tube([o - lat * 1.55 + Vector3.UP * 0.02, o + lat * 1.55 + Vector3.UP * 0.02], [0.085, 0.085], 8, Color(0.52, 0.34, 0.22))
	g.normales(); r.add_child(noeud(g.maillage(), peinture(0.75), "Portiques")); g = Geo.new()
	var cn := Node3D.new(); cn.name = "Chariot"; cn.position = a; cn.rotation.y = atan2(-av.x, -av.z); r.add_child(cn)
	for z in [-0.13, 0.13]: g.tube([Vector3(-0.02, 0.05, z), Vector3(0.02, 0.05, z)], [0.055, 0.055], 12, Color(0.92, 0.74, 0.34))
	g.tube([Vector3(0, 0.05, -0.17), Vector3(0, 0.05, 0.17)], [0.018, 0.018], 6, Color(0.80, 0.82, 0.88)); g.tube([Vector3(0, 0.03, 0), Vector3(0, -0.46, 0)], [0.013, 0.013], 6, Color(0.75, 0.30, 0.24)); g.tube([Vector3(-0.27, -0.46, 0), Vector3(0.27, -0.46, 0)], [0.017, 0.017], 8, Color(0.16, 0.16, 0.20))
	cn.add_child(noeud(g.maillage(), peinture(0.3, 0.5), "Poulie", false)); return r

## Medaille de fin de parcours : un disque bombe, sa couronne et ses rayons, d'un metal peint qui garde sa couleur dans tous les paysages.
static func medaille(metal: Color) -> Node3D:
	var r := Node3D.new(); r.name = "Medaille"; var g := Geo.new(); var pts := []; var ry := []
	for k in 43: var a := TAU * (k - 1) / 40.0; pts.append(Vector3(cos(a), sin(a), 0) * 0.112); ry.append(0.014)
	g.tube(pts, ry, 10, Color.WHITE)
	for k in 12: # petits rayons
		var a := TAU * k / 12.0; g.tube([Vector3(cos(a), sin(a), 0) * 0.050 + Vector3(0, 0, 0.012), Vector3(cos(a), sin(a), 0) * (0.092 if k % 2 == 0 else 0.076) + Vector3(0, 0, 0.009)], [0.010, 0.003], 6, Color.WHITE)
	for j in 7: # bombe, le disque a un degrade ; contre la couronne, il est dans l'ombre
		for k in 41:
			var o := Vector3(cos(TAU * k / 40.0), sin(TAU * k / 40.0), 0) * j / 6.0; var l := 0.86 if j < 5 else (0.74 if j == 5 else 0.35)
			var i := g.p(o * 0.108 + Vector3(0, 0, 0.012 - 0.008 * o.length_squared()), (o * 0.42 + Vector3.BACK).normalized(), Vector2.ZERO, Color(l, l, l))
			if j > 0 and k > 0: g.quad(i - 42, i - 41, i, i - 1)
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/medaille.gdshader"); m.set_shader_parameter("metal", metal)
	r.add_child(noeud(g.maillage(), m, "Metal", false)); return r
