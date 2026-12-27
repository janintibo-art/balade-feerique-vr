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
static func kayak() -> Node3D:
	var r := Node3D.new(); r.name = "Kayak"
	var L := 2.25; var W := 0.34; var g := Geo.new(); var ns := 56; var nc := 14
	var creme := Color(0.97, 0.93, 0.86); var corail := Color(0.95, 0.42, 0.42); var ors := Color(0.95, 0.76, 0.36); var rose := Color(0.99, 0.72, 0.76)
	# coque puis pont : une seule section fermee
	for j in ns + 1:
		var u := -1.0 + 2.0 * j / ns; var a := absf(u)
		var w := W * pow(maxf(1.0 - pow(a, 2.3), 0.0), 0.72); var plat := 0.15 + 0.20 * pow(a, 3.0); var quille := -0.13 + 0.30 * pow(a, 4.5)
		for i in nc * 2:
			var an := TAU * i / (nc * 2); var x := -cos(an) * w; var y: float; var col: Color
			if i <= nc:
				y = plat - (plat - quille) * pow(sin(an), 0.75)
				col = creme if i > 1 and i < nc - 1 else ors
			else:
				y = plat + 0.095 * pow(absf(sin(an)), 0.9) * (1.0 - a * 0.6)
				var bord := absf(x) / maxf(w, 0.001)
				col = corail if bord > 0.42 or a > 0.80 else rose
				if a > 0.74 and a < 0.80: col = ors
			g.p(Vector3(x, y, u * L), Vector3.UP, Vector2.ZERO, col)
	for j in ns:
		for i in nc * 2:
			var b := (i + 1) % (nc * 2)
			g.quad(j * nc * 2 + i, j * nc * 2 + b, (j + 1) * nc * 2 + b, (j + 1) * nc * 2 + i)
	g.normales()
	r.add_child(noeud(g.maillage(), peinture(0.28), "Coque"))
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
	# elastiques du pont et petite lanterne de proue
	var e := Geo.new(); var noir := Color(0.16, 0.13, 0.18)
	e.tube([Vector3(-0.21, 0.24, -0.72), Vector3(0, 0.262, -0.92), Vector3(0.19, 0.235, -1.10)], [0.006, 0.006, 0.006], 5, noir)
	e.tube([Vector3(0.21, 0.24, -0.72), Vector3(0, 0.268, -0.92), Vector3(-0.19, 0.235, -1.10)], [0.006, 0.006, 0.006], 5, noir)
	e.normales(); r.add_child(noeud(e.maillage(), peinture(0.8), "Elastiques", false))
	r.add_child(lampion(Vector3(0, 0.30, -1.62), 0.55, Color(1.0, 0.58, 0.42)))
	return r

# ------------------------------------------------------------------ canoe
static func canoe() -> Node3D:
	var r := Node3D.new(); r.name = "Canoe"
	var L := 2.5; var W := 0.46; var ns := 48; var nc := 18
	var b1 := Color(0.72, 0.44, 0.24); var b2 := Color(0.60, 0.34, 0.18); var clair := Color(0.88, 0.66, 0.42); var glyphe := Color(0.30, 0.80, 0.78)
	var g := Geo.new()
	for couche in 2:
		var st := g.v.size(); var ep := 0.0 if couche == 0 else 0.022
		for j in ns + 1:
			var u := -1.0 + 2.0 * j / ns; var a := absf(u)
			var w := maxf(W * pow(maxf(1.0 - pow(a, 2.6), 0.0), 0.62) - ep, 0.001)
			var plat := 0.27 + 0.26 * pow(a, 4.0); var quille := -0.13 + 0.16 * pow(a, 6.0) + ep
			for i in nc + 1:
				var an := PI * i / nc
				var y := plat - (plat - quille) * pow(sin(an), 0.55)
				var lame := (i / 2) % 2 == 0
				var col := (b1 if lame else b2) if couche == 0 else (clair if lame else clair.darkened(0.12))
				if couche == 1 and j % 4 == 0: col = b2
				if couche == 0 and (i == 2 or i == nc - 2) and a < 0.9: col = glyphe if j % 3 != 0 else clair
				g.p(Vector3(-cos(an) * w, y, u * L), Vector3.UP, Vector2.ZERO, col)
		for j in ns:
			for i in nc:
				var q := st + j * (nc + 1) + i
				if couche == 0: g.quad(q, q + 1, q + nc + 2, q + nc + 1)
				else: g.quad(q, q + nc + 1, q + nc + 2, q + 1)
	g.normales()
	r.add_child(noeud(g.maillage(), peinture(0.42), "Coque"))
	var h := Geo.new()
	for c in [-1.0, 1.0]:
		var pts := []; var ry := []
		for j in 33:
			var u := -1.0 + j / 16.0; var a := absf(u)
			pts.append(Vector3(c * W * pow(maxf(1.0 - pow(a, 2.6), 0.0), 0.62), 0.275 + 0.26 * pow(a, 4.0), u * L)); ry.append(0.019)
		h.tube(pts, ry, 7, clair)
	for z in [-0.62, 1.35]: h.tube([Vector3(-W * 0.93, 0.245, z), Vector3(0, 0.215, z), Vector3(W * 0.93, 0.245, z)], [0.018, 0.024, 0.018], 7, b2)
	for z in [0.42, -1.45]:
		var lw: float = W * (0.97 if z > 0 else 0.86)
		for k in 5:
			var zz: float = z - 0.12 + 0.06 * k
			h.tube([Vector3(-lw, 0.18, zz), Vector3(0, 0.165, zz), Vector3(lw, 0.18, zz)], [0.026, 0.026, 0.026], 6, clair.darkened(0.06 * (k % 2)))
	h.normales()
	r.add_child(noeud(h.maillage(), peinture(0.5), "Bois"))
	# potence de proue et sa lanterne
	var p := Geo.new()
	p.tube([Vector3(0, 0.42, -2.22), Vector3(0, 0.86, -2.30), Vector3(0, 1.12, -2.18), Vector3(0, 1.14, -1.98)], [0.022, 0.018, 0.014, 0.010], 7, b2)
	p.normales(); r.add_child(noeud(p.maillage(), peinture(0.5), "Potence"))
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
static func raft() -> Node3D:
	var r := Node3D.new(); r.name = "Raft"
	var turq := Color(0.10, 0.62, 0.66); var orange := Color(0.98, 0.58, 0.20); var gris := Color(0.36, 0.40, 0.46); var ors := Color(0.96, 0.78, 0.36)
	var g := Geo.new(); var RT := 0.27; var hw := 0.80; var hl := 1.75; var n := 72; var nc := 14
	for k in n + 1:
		var a := TAU * k / n
		var e := 0.42
		var x := signf(cos(a)) * pow(absf(cos(a)), e) * hw; var z := signf(sin(a)) * pow(absf(sin(a)), e) * hl
		var a2 := a + 0.02
		var t := (Vector3(signf(cos(a2)) * pow(absf(cos(a2)), e) * hw, 0, signf(sin(a2)) * pow(absf(sin(a2)), e) * hl) - Vector3(x, 0, z)).normalized()
		var dehors := Vector3(t.z, 0, -t.x)
		if dehors.dot(Vector3(x, 0, z)) < 0.0: dehors = -dehors
		var y := 0.20 + 0.34 * pow(clampf((absf(z) / hl - 0.55) / 0.45, 0, 1), 2.0)
		for i in nc + 1:
			var b := TAU * i / nc; var d := dehors * cos(b) + Vector3.UP * sin(b)
			var col := turq
			if absf(z) > 1.50: col = orange
			elif absf(sin(b) - 0.15) < 0.22 and cos(b) > 0.0: col = ors
			g.p(Vector3(x, y, z) + d * RT, d, Vector2.ZERO, col)
		if k > 0:
			for i in nc:
				var q := g.v.size() - nc - 1 + i; g.quad(q, q + 1, q - nc, q - nc - 1)
	for z in [-0.92, 0.78]: g.tube([Vector3(-0.72, 0.21, z), Vector3(0.72, 0.21, z)], [0.20, 0.20], 14, turq.lightened(0.10))
	r.add_child(noeud(g.maillage(), peinture(0.38), "Boudins"))
	var f := Geo.new()
	for j in 9:
		for i in 9: f.p(Vector3(lerpf(-0.76, 0.76, i / 8.0), 0.02 + 0.020 * absf(sin(i * PI / 2.0)) + 0.32 * pow(clampf((absf(j / 4.0 - 1.0) - 0.55) / 0.45, 0, 1), 2.0), lerpf(-1.76, 1.76, j / 8.0)), Vector3.UP, Vector2.ZERO, gris if i % 2 == 0 else gris.lightened(0.10))
	for j in 8:
		for i in 8: f.quad(j * 9 + i, j * 9 + i + 1, (j + 1) * 9 + i + 1, (j + 1) * 9 + i)
	# cadre de rames, siege et tolets
	var alu := Color(0.78, 0.80, 0.84)
	for z in [-0.42, 0.42]: f.tube([Vector3(-1.02, 0.50, z), Vector3(1.02, 0.50, z)], [0.022, 0.022], 8, alu)
	for x in [-0.84, 0.84]: f.tube([Vector3(x, 0.50, -0.56), Vector3(x, 0.50, 0.56)], [0.022, 0.022], 8, alu)
	for c in [-1.0, 1.0]:
		f.tube([Vector3(c * 0.98, 0.49, -0.42), Vector3(c * 0.98, 0.60, -0.42)], [0.026, 0.020], 8, ors)
		var an := []; var ra := []
		for k in 13: an.append(Vector3(c * 0.98, 0.645 + 0.052 * sin(TAU * k / 12), -0.42 + 0.052 * cos(TAU * k / 12))); ra.append(0.010)
		f.tube(an, ra, 6, ors)
	for k in 6: f.tube([Vector3(-0.34, 0.47, 0.22 + k * 0.07), Vector3(0.34, 0.47, 0.22 + k * 0.07)], [0.037, 0.037], 8, Color(0.72, 0.48, 0.28).darkened(0.08 * (k % 2)))
	# corde de vie
	for c in [-1.0, 1.0]:
		var co := []; var rc := []
		for k in 25:
			var t := k / 24.0; co.append(Vector3(c * (hw + RT * 0.90 + 0.015), 0.30 - 0.10 * absf(sin(t * PI * 5.0)), lerpf(-1.2, 1.2, t))); rc.append(0.009)
		f.tube(co, rc, 5, Color(0.97, 0.95, 0.88))
	f.normales()
	r.add_child(noeud(f.maillage(), peinture(0.55), "Cadre"))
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
	var nor := axe.cross(plat).normalized(); var n := 12; var m := 8
	for face in 2:
		var st := g.v.size(); var sg := 1.0 if face == 0 else -1.0
		for j in n + 1:
			var t := float(j) / n; var ww := w * pow(sin(PI * clampf(0.10 + 0.80 * t, 0, 1)), 0.55) * (0.72 + 0.28 * t)
			for i in m + 1:
				var u := -1.0 + 2.0 * i / m
				var p := c + axe * (t - 0.0) * l + plat * u * ww + nor * (sg * 0.008 * (1.0 - u * u) + 0.022 * u * u - 0.03 * t * t)
				g.p(p, nor * sg, Vector2.ZERO, c2 if absf(u) > 0.74 or t > 0.90 else c1)
		for j in n:
			for i in m:
				var q := st + j * (m + 1) + i
				if face == 0: g.quad(q, q + 1, q + m + 2, q + m + 1)
				else: g.quad(q, q + m + 1, q + m + 2, q + 1)

static func pagaie_double() -> MeshInstance3D:
	var g := Geo.new(); var ors := Color(0.95, 0.76, 0.36)
	g.tube([Vector3(-0.72, 0, 0), Vector3(-0.2, 0, 0), Vector3(0.2, 0, 0), Vector3(0.72, 0, 0)], [0.0155, 0.0165, 0.0165, 0.0155], 10, Color(0.96, 0.92, 0.86))
	for x in [-0.70, -0.16, 0.16, 0.70]: g.tube([Vector3(x - 0.02, 0, 0), Vector3(x + 0.02, 0, 0)], [0.0195, 0.0195], 10, ors)
	pale(g, Vector3(0.68, 0, 0), Vector3.RIGHT, Vector3.UP, 0.46, 0.095, Color(0.96, 0.45, 0.45), ors)
	pale(g, Vector3(-0.68, 0, 0), Vector3.LEFT, Vector3.UP, 0.46, 0.095, Color(0.96, 0.45, 0.45), ors)
	return noeud(g.maillage(), peinture(0.32), "Pagaie")

## Pagaie simple : la poignee est a l'origine, la pale vers +X.
static func pagaie_simple() -> MeshInstance3D:
	var g := Geo.new(); var bois := Color(0.74, 0.48, 0.26)
	g.tube([Vector3(0, 0, 0), Vector3(0.45, 0, 0), Vector3(0.92, 0, 0)], [0.015, 0.0165, 0.0165], 10, bois)
	g.tube([Vector3(0, -0.055, 0), Vector3(0, 0, 0), Vector3(0, 0.055, 0)], [0.017, 0.019, 0.017], 10, bois.darkened(0.2))
	pale(g, Vector3(0.88, 0, 0), Vector3.RIGHT, Vector3.UP, 0.56, 0.105, bois.lightened(0.12), Color(0.30, 0.80, 0.78))
	return noeud(g.maillage(), peinture(0.38), "Pagaie")

## Rame : le tolet est a l'origine, la pale vers +X, la poignee vers -X.
static func rame() -> MeshInstance3D:
	var g := Geo.new(); var bois := Color(0.90, 0.72, 0.46); var ors := Color(0.96, 0.78, 0.36)
	g.tube([Vector3(-0.70, 0, 0), Vector3(0, 0, 0), Vector3(1.36, 0, 0)], [0.018, 0.022, 0.019], 10, bois)
	g.tube([Vector3(-0.72, 0, 0), Vector3(-0.54, 0, 0)], [0.022, 0.022], 10, Color(0.16, 0.18, 0.24))
	g.tube([Vector3(-0.06, 0, 0), Vector3(0.06, 0, 0)], [0.030, 0.030], 10, ors)
	pale(g, Vector3(1.32, 0, 0), Vector3.RIGHT, Vector3.UP, 0.62, 0.105, Color(0.98, 0.56, 0.20), ors)
	return noeud(g.maillage(), peinture(0.36), "Rame")

## Passage de la pose « grip » de la manette (-Z = du petit doigt vers le pouce, +Y = vers le coude) au gant.
static func prise(gauche: bool) -> Transform3D:
	var x := Vector3.FORWARD * (1.0 if gauche else -1.0); var z := Vector3.UP
	return Transform3D(Basis(x, z.cross(x), z), Vector3.ZERO)

# ------------------------------------------------------------------ main gantee, serree autour d'un axe X passant par l'origine
static func main(gauche: bool) -> MeshInstance3D:
	var g := Geo.new(); var c := Color(0.22, 0.42, 0.52); var bord := Color(0.95, 0.80, 0.48); var s := -1.0 if gauche else 1.0
	# paume (cote joueur, +Z)
	var ps := Geo.icosphere(2); var st := g.v.size()
	for q in ps.v.size(): g.p(ps.v[q] * Vector3(0.047, 0.030, 0.044) + Vector3(0, 0.016, 0.042), ps.v[q], Vector2.ZERO, c)
	for q in ps.i: g.i.append(st + q)
	for k in 4:
		var x := (-0.036 + 0.024 * k); var pts := []; var ry := []; var R := 0.029
		for a in 8:
			var an := deg_to_rad(lerpf(65.0, 300.0, a / 7.0))
			pts.append(Vector3(x, sin(an) * R, cos(an) * R)); ry.append(0.0115 * (1.0 if a < 6 else 0.86))
		g.tube(pts, ry, 7, c.lightened(0.05 * (k % 2)))
	var po := []; var rp := []
	for a in 5:
		var an := deg_to_rad(lerpf(20.0, -110.0, a / 4.0))
		po.append(Vector3(-s * (0.052 - 0.006 * a), sin(an) * 0.032, cos(an) * 0.032)); rp.append(0.0135 - 0.0008 * a)
	g.tube(po, rp, 7, c)
	# poignet et manchette
	g.tube([Vector3(0, 0.018, 0.068), Vector3(0, 0.012, 0.105), Vector3(0, 0.004, 0.145)], [0.029, 0.031, 0.037], 12, c)
	g.tube([Vector3(0, 0.004, 0.138), Vector3(0, 0.002, 0.160)], [0.041, 0.043], 12, bord)
	g.tube([Vector3(0, 0.002, 0.158), Vector3(0, -0.004, 0.205), Vector3(0, -0.011, 0.250), Vector3(0, -0.014, 0.272), Vector3(0, -0.015, 0.284), Vector3(0, -0.016, 0.289)], [0.040, 0.043, 0.045, 0.039, 0.024, 0.002], 12, c)
	g.normales()
	return noeud(g.maillage(), peinture(0.7), "Main" + ("G" if gauche else "D"))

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
static func porte(rayon: float, teinte: Color) -> Node3D:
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
	var m := StandardMaterial3D.new(); m.albedo_color = teinte; m.vertex_color_use_as_albedo = true; m.emission_enabled = true; m.emission = teinte; m.emission_energy_multiplier = 1.5; m.roughness = 0.4
	r.add_child(noeud(g.maillage(), m, "Anneau", false))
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

## Medaille de fin de parcours : un disque, sa couronne et son ruban.
static func medaille(metal: Color) -> Node3D:
	var r := Node3D.new(); r.name = "Medaille"; var g := Geo.new(); var pts := []; var ry := []
	for k in 41: var a := TAU * k / 40.0; pts.append(Vector3(cos(a), sin(a), 0) * 0.112); ry.append(0.014)
	g.tube(pts, ry, 8, metal)
	for k in 12: # petits rayons
		var a := TAU * k / 12.0; g.tube([Vector3(cos(a), sin(a), 0) * 0.050 + Vector3(0, 0, 0.012), Vector3(cos(a), sin(a), 0) * (0.092 if k % 2 == 0 else 0.076) + Vector3(0, 0, 0.012)], [0.010, 0.003], 6, metal.lightened(0.25))
	r.add_child(noeud(g.maillage(), peinture(0.28, 0.55), "Couronne", false))
	var c := CylinderMesh.new(); c.top_radius = 0.108; c.bottom_radius = 0.108; c.height = 0.016; c.radial_segments = 40; var m := StandardMaterial3D.new(); m.albedo_color = metal.darkened(0.12); m.metallic = 0.55; m.roughness = 0.32; m.emission_enabled = true; m.emission = metal; m.emission_energy_multiplier = 0.22
	var d := noeud(c, m, "Disque", false); d.rotation.x = PI * 0.5; r.add_child(d); return r
