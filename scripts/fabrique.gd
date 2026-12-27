class_name Fabrique extends RefCounted
## Construit le decor d'un biome (une seule fois, a la fabrication du jeu ; le resultat est enregistre).
var R: Riviere; var b: Dictionary; var racine: Node3D
var rng := RandomNumberGenerator.new()
var soleil: Vector3
var gx0 := 0.0; var gw := 0; var gh := 0; var gpas := 4.0; var grille := PackedFloat32Array()
var m_sol: ShaderMaterial; var m_feuil: ShaderMaterial; var m_lum: ShaderMaterial; var m_casc: ShaderMaterial; var m_eau: ShaderMaterial
var arbres_places := {}  # ombres douces au sol
var cimes := {}          # tranche de riviere -> cimes des arbres [s, cote, distance a la rive, hauteur]

func mat(nom: String, par := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % nom)
	for k in par: m.set_shader_parameter(k, par[k])
	return m

func ajoute(n: Node3D, nom: String) -> void:
	n.name = nom; racine.add_child(n, true); n.owner = racine

func construire(cle: String) -> Node3D:
	b = Biomes.tous()[cle]; R = Riviere.new(b); rng.seed = b.graine
	racine = Node3D.new(); racine.name = "Decor"
	var bs := Basis.from_euler(Vector3(deg_to_rad(b.soleil.x), deg_to_rad(b.soleil.y), 0)); soleil = bs.z.normalized()
	var br := load("res://assets/bruit.png")
	var ps: Dictionary = b.sol.duplicate(); ps["bruit"] = br; m_sol = mat("sol", ps)
	m_feuil = mat("feuillage", {"atlas": load("res://assets/feuillage.png"), "lueur": b.get("feuille_lueur", 0.0), "jour": 0.40 if cle == "canoe" else 1.0})
	m_lum = mat("lumineux"); m_casc = mat("cascade", {"bruit": br, "lueur": 0.05 if cle != "canoe" else 0.12, "teinte": b.eau.clair.lerp(Color.WHITE, 0.6)})
	var pe: Dictionary = b.eau.duplicate(); pe["bruit"] = br; pe["nrm"] = load("res://assets/eau.png"); pe["vitesse"] = clampf(b.courant, 0.8, 2.6); pe["jour"] = 0.5 if cle == "canoe" else 1.0; m_eau = mat("eau", pe)
	precalcul(); foret(); terrain(); eau(); rochers(); tapis(); cascades(); arches(); iles(); merveilles(); montagnes()
	return racine

func precalcul() -> void:
	var mn := 1e9; var mx := -1e9
	for k in 200:
		var x := R.cx(R.longueur * k / 199.0); mn = minf(mn, x); mx = maxf(mx, x)
	gx0 = mn - 250.0; gw = int((mx - mn + 500.0) / gpas) + 2; gh = int((R.longueur + 360.0) / gpas) + 2
	grille.resize(gw * gh)
	for j in gh:
		for i in gw: grille[j * gw + i] = R.sol(gx0 + i * gpas, -80.0 + j * gpas)

func hg(x: float, s: float) -> float:
	var fx := clampf((x - gx0) / gpas, 0, gw - 1.001); var fy := clampf((s + 80.0) / gpas, 0, gh - 1.001)
	var i := int(fx); var j := int(fy); fx -= i; fy -= j
	return lerpf(lerpf(grille[j * gw + i], grille[j * gw + i + 1], fx), lerpf(grille[(j + 1) * gw + i], grille[(j + 1) * gw + i + 1], fx), fy)

func lumiere(x: float, s: float, y: float) -> float:
	var d := 5.0; var l := 1.0
	while d < 170.0:
		var e := hg(x + soleil.x * d, s - soleil.z * d) - (y + 0.8 + soleil.y * d)
		if e > 0.0: l = minf(l, clampf(1.0 - e / (0.10 * d + 0.6), 0, 1))
		if l <= 0.0: break
		d *= 1.22
	var ao := clampf(1.0 - (maxf(hg(x + 7, s), y) + maxf(hg(x - 7, s), y) + maxf(hg(x, s + 7), y) + maxf(hg(x, s - 7), y) - 4.0 * y) / 70.0, 0.35, 1.0)
	return (0.42 + 0.58 * l) * ao

func lignes() -> Array:
	var out := []; var s := -72.0
	while s < R.longueur + 260.0:
		out.append(s)
		var pas := 1.7
		if s < -10 or s > R.longueur + 40.0: pas = 6.0
		for c in R.chutes:
			if s > c[0] - 2.0 and s < c[0] + c[2] + 1.0: pas = minf(pas, 0.3 if c[2] < 6.0 else 1.0)
			elif s + pas > c[0] - 2.0 and s < c[0]: pas = minf(pas, 0.8)
		s += pas
	return out

func terrain() -> void:
	var exts := [0.35, 0.9, 1.7, 2.7, 4.0, 5.5, 7.5, 10, 13, 16.5, 20.5, 25, 31, 39, 49, 62, 80, 105, 140, 185, 235]
	var cols := []
	for k in range(exts.size() - 1, -1, -1): cols.append([-1.0, -exts[k]])
	for q in [-1.0, -0.75, -0.4, 0.0, 0.4, 0.75, 1.0]: cols.append([q, 0.0])
	for e in exts: cols.append([1.0, e])
	var L := lignes(); var nc := cols.size()
	var P := PackedVector3Array(); P.resize(L.size() * nc)
	for j in L.size():
		var s: float = L[j]; var w := R.demi_largeur(s); var k := sqrt(1.0 + pow(R.dcx(s), 2.0)); var c := R.cx(s)
		for i in nc:
			var x: float = c + (cols[i][0] * w + cols[i][1]) * k
			P[j * nc + i] = Vector3(x, R.sol(x, s), -s)
	var N := PackedVector3Array(); N.resize(P.size())
	for j in L.size():
		for i in nc:
			var a := P[j * nc + mini(i + 1, nc - 1)] - P[j * nc + maxi(i - 1, 0)]
			var d := P[mini(j + 1, L.size() - 1) * nc + i] - P[maxi(j - 1, 0) * nc + i]
			N[j * nc + i] = a.cross(d).normalized()
			if N[j * nc + i].y < 0: N[j * nc + i] = -N[j * nc + i]
	var pas := 36; var idx := 0
	for j0 in range(0, L.size() - 1, pas):
		var g := Geo.new(); var j1 := mini(j0 + pas, L.size() - 1)
		for j in range(j0, j1 + 1):
			for i in nc:
				var q := P[j * nc + i]; var t: float = absf(cols[i][1])
				var s2 := -q.z
				var sab := 1.0 - smoothstep(0.6, 3.2, t + R.nb.get_noise_2d(q.x * 2.0, s2 * 2.0) * 2.0)
				if t == 0.0: sab = 1.0
				var om: float = 1.0
				for dd in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
					om -= 0.13 * minf(arbres_places.get(Vector2i(int(floor(q.x / 4.0)), int(floor(s2 / 4.0))) + dd, 0.0), 1.0)
				g.p(q, N[j * nc + i], Vector2.ZERO, Color(1.0 - sab * 0.85, sab, clampf(0.5 + R.na.get_noise_2d(q.x * 3.0, s2 * 3.0), 0, 1), lumiere(q.x, s2, q.y) * maxf(om, 0.5)))
		var lit := Geo.new(); lit.v = g.v; lit.n = g.n; lit.u = g.u; lit.c = g.c; var bas := exts.size() + 1
		for j in j1 - j0:
			for i in nc - 1:
				var a := j * nc + i
				if i >= bas and i < bas + 4: lit.quad(a, a + nc, a + nc + 1, a + 1)
				else: g.quad(a, a + nc, a + nc + 1, a + 1)
		var mi := MeshInstance3D.new(); mi.mesh = g.maillage(m_sol); ajoute(mi, "Sol%d" % idx)
		# le fond profond est a part : le Quest ne le dessine pas quand l'eau le cache
		var ut := {}; var net := Geo.new()
		for q in lit.i:
			if not ut.has(q): ut[q] = net.p(lit.v[q], lit.n[q], lit.u[q], lit.c[q])
			net.i.append(ut[q])
		var ml := MeshInstance3D.new(); ml.mesh = net.maillage(m_sol); ml.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ajoute(ml, "Lit%d" % idx); idx += 1

## Hauteur apparente de la rive (falaise ou cimes) vue du milieu de l'eau, ramenee sur un plan a 4 m du bord : sert aux reflets.
func rive(s: float, cote: float) -> float:
	var w := R.demi_largeur(s); var k := sqrt(1.0 + pow(R.dcx(s), 2.0)); var y := R.eau_y(s); var L0 := w + 4.0; var tan_ := 0.02; var d := 2.5
	while d < 110.0:
		tan_ = maxf(tan_, (hg(R.cx(s) + cote * (w + d) * k, s) - y) / (w + d)); d *= 1.25
	for j in [-1, 0, 1]:
		for q in cimes.get(int(floor(s / 6.0)) + j, []):
			if q[1] == cote and absf(q[0] - s) < 5.0: tan_ = maxf(tan_, (q[3] - y) / (w + q[2]) * (1.0 - pow(absf(q[0] - s) / 5.0, 2.0)))
	return tan_ * L0

func eau() -> void:
	var tons := Vector3.ZERO; var poids := 0.0
	for e in b.arbres: var cl: Color = (e[2] as Color).srgb_to_linear(); tons += Vector3(cl.r, cl.g, cl.b) * float(e[1]); poids += float(e[1])
	var hb: Color = (b.sol.herbe_b as Color).srgb_to_linear(); var ra: Color = (b.sol.roche_a as Color).lerp(b.sol.roche_b, 0.45).srgb_to_linear()
	tons = tons / poids * 0.62 + Vector3(hb.r, hb.g, hb.b) * 0.30
	m_eau.set_shader_parameter("rive_v", tons); m_eau.set_shader_parameter("rive_r", Vector3(ra.r, ra.g, ra.b)); m_eau.set_shader_parameter("rive_soleil", soleil)
	var ls: Color = (b.soleil_c as Color).srgb_to_linear() * float(b.soleil_e); var la: Color = (b.ambiante as Color).srgb_to_linear() * float(b.ambiante_e)
	m_eau.set_shader_parameter("rive_cs", Vector3(ls.r, ls.g, ls.b)); m_eau.set_shader_parameter("rive_ca", Vector3(la.r, la.g, la.b))
	var L := []; 
	var s := -72.0
	while s < R.longueur + 260.0:
		L.append(s)
		var pas := 1.6 if s > -5 and s < R.longueur + 20.0 else 5.0
		if R.remous(s) > 0.02: pas = 0.8
		for c in R.chutes:
			if s > c[0] - 1.5 and s < c[0] + c[2] + 0.5: pas = minf(pas, 0.25 if c[2] < 6.0 else 0.7)
			elif s + pas > c[0] - 1.5 and s < c[0]: pas = minf(pas, 0.5)
		s += pas
	var U := [-1.12, -0.98, -0.85, -0.65, -0.4, -0.13, 0.13, 0.4, 0.65, 0.85, 0.98, 1.12]
	var nc := U.size(); var taille := 70; var idx := 0
	for j0 in range(0, L.size() - 1, taille):
		var g := Geo.new(); var j1 := mini(j0 + taille, L.size() - 1); var aabb := AABB()
		for j in range(j0, j1 + 1):
			var sj: float = L[j]; var w := R.demi_largeur(sj); var k := sqrt(1.0 + pow(R.dcx(sj), 2.0)); var y := R.eau_y(sj)
			var ch := 0.0; var bouillon := 0.0
			for c in R.chutes:
				if sj > c[0] - 0.4 and sj < c[0] + c[2] + 0.1: ch = 1.0 if c[2] < 6.0 else 0.35
				bouillon = maxf(bouillon, smoothstep(c[0] - 2.0, c[0] + c[2], sj) * (1.0 - smoothstep(c[0] + c[2] + 1.0, c[0] + c[2] + 9.0, sj)))
			var dy := (R.eau_y(sj + 0.1) - R.eau_y(sj - 0.1)) / 0.2; var rg := rive(sj, -1.0); var rd := rive(sj, 1.0)
			for i in nc:
				var x: float = R.cx(sj) + U[i] * w * k
				var prof := clampf((y - R.sol(x, sj)) / 2.2, 0.0, 1.0)
				for c in R.chutes: prof = maxf(prof, 0.80 * smoothstep(c[0] - 6.5, c[0] - 0.8, sj) * (1.0 - smoothstep(c[0], c[0] + 0.5, sj)) * (1.0 - pow(minf(absf(U[i]), 1.0), 5.0)))
				if ch > 0.0: prof = maxf(prof, 0.6 * (1.0 - smoothstep(0.7, 1.05, absf(U[i]))))
				g.p(Vector3(x, y, -sj), Vector3(0, 1, dy).normalized(), Vector2(U[i] * w, sj), Color(prof, clampf(maxf(R.remous(sj), bouillon * 0.95), 0, 1), ch, lumiere(x, sj, y))); g.perso.append_array([rg, rd, w + 4.0, R.dcx(sj)])
		for j in j1 - j0:
			for i in nc - 1:
				var a := j * nc + i
				g.quad(a, a + nc, a + nc + 1, a + 1)
		var mi := MeshInstance3D.new(); mi.mesh = g.maillage(m_eau); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 1.0; ajoute(mi, "Eau%d" % idx); idx += 1

func multi(mesh: Mesh, tr: Array, cust: Array, nom: String, m: Material, deb := 0.0, fin := 0.0, ombre := true) -> void:
	if tr.is_empty(): return
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = tr.size()
	# origine locale au paquet : distances de visibilite justes
	var c := Vector3.ZERO
	for t in tr: c += t.origin
	c /= tr.size()
	for k in tr.size():
		var t: Transform3D = tr[k]; t.origin -= c
		mm.set_instance_transform(k, t); mm.set_instance_color(k, Color.WHITE); mm.set_instance_custom_data(k, cust[k])
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.position = c; n.material_override = m
	if fin > 0.0: n.visibility_range_end = fin
	if deb > 0.0: n.visibility_range_begin = deb
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombre else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ajoute(n, nom)

func base_rot(e: float, penche := 0.06) -> Basis:
	return (Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-penche, penche))).scaled(Vector3(e, e * rng.randf_range(0.9, 1.12), e))

func pt(s: float, cote: float, t: float) -> Vector3:
	var k := sqrt(1.0 + pow(R.dcx(s), 2.0))
	var x := R.cx(s) + cote * (R.demi_largeur(s) + t) * k
	return Vector3(x, R.sol(x, s), -s)

func pente_ok(q: Vector3, mx: float) -> bool:
	var dx := R.sol(q.x + 0.7, -q.z) - R.sol(q.x - 0.7, -q.z); var dz := R.sol(q.x, -q.z + 0.7) - R.sol(q.x, -q.z - 0.7)
	return Vector2(dx, dz).length() / 1.4 < mx

func teinte(c: Color, v := 0.10) -> Color:
	return Color.from_hsv(fposmod(c.h + rng.randf_range(-0.018, 0.018), 1.0), clampf(c.s * rng.randf_range(0.85, 1.1), 0, 1), clampf(c.v * rng.randf_range(1.0 - v, 1.0 + v), 0, 1))

func foret() -> void:
	var esp: Array = b.arbres
	var pres := []; var loin := []
	for e in esp:
		var r2 := RandomNumberGenerator.new(); r2.seed = b.graine + pres.size() * 17
		pres.append(Plantes.feuillu(r2, false) if e[0] == "feuillu" else Plantes.sapin(r2, false))
		r2.seed = b.graine + loin.size() * 17
		loin.append(Plantes.feuillu(r2, true) if e[0] == "feuillu" else Plantes.sapin(r2, true))
	var ch := 0; var s0 := -60.0
	while s0 < R.longueur + 200.0:
		for cote in [-1.0, 1.0]:
			var T := []; var C := []; var T2 := []; var C2 := []
			for e in esp: T.append([]); C.append([]); T2.append([]); C2.append([])
			for k in int(34 * b.densite):
				var s := s0 + rng.randf() * 50.0; var t := 3.2 + pow(rng.randf(), 1.5) * 46.0
				if R.na.get_noise_2d(s * 1.6 + 900.0, t * 1.6 * cote) < -0.22 and t > 6.0: continue
				var q := pt(s, cote, t)
				if not pente_ok(q, 0.85): continue
				var cle := Vector2i(int(floor(q.x / 4.0)), int(floor(s / 4.0)))
				if arbres_places.has(cle): continue
				arbres_places[cle] = 1.0
				var z := rng.randf(); var e := 0
				while e < esp.size() - 1 and z > esp[e][1]: z -= esp[e][1]; e += 1
				var tr := Transform3D(base_rot(rng.randf_range(0.75, 1.35) * (0.8 if t < 6 else 1.0)), q)
				var cc := teinte(esp[e][2])
				T[e].append(tr); C[e].append(cc)
				var tr_s := int(floor(s / 6.0)); if not cimes.has(tr_s): cimes[tr_s] = []
				cimes[tr_s].append([s, cote, t, q.y + tr.basis.y.length() * (6.6 if esp[e][0] == "feuillu" else 9.5)])
			for k in int(75 * minf(b.densite, 1.2)):
				var s := s0 + rng.randf() * 50.0; var t := 46.0 + rng.randf() * 130.0
				var q := pt(s, cote, t)
				if not pente_ok(q, 1.1): continue
				var e := rng.randi() % esp.size()
				var cc := teinte((esp[e][2] as Color).lerp(b.arbres_loin, 0.65))
				T2[e].append(Transform3D(base_rot(rng.randf_range(1.0, 1.7)), q)); C2[e].append(cc)
			for e in esp.size():
				multi(pres[e], T[e], C[e], "Arbres%d_%d_%d" % [ch, int(cote), e], m_feuil, 0, 85)
				multi(loin[e], T[e], C[e], "ArbresL%d_%d_%d" % [ch, int(cote), e], m_feuil, 85, 0, false)
				multi(loin[e], T2[e], C2[e], "Foret%d_%d_%d" % [ch, int(cote), e], m_feuil, 0, 0, false)
		s0 += 50.0; ch += 1

func rochers() -> void:
	var ms := [Plantes.rocher(3), Plantes.rocher(8), Plantes.rocher(15)]
	var ch := 0; var s0 := -40.0
	while s0 < R.longueur + 60.0:
		var T := [[], [], []]; var C := [[], [], []]
		for k in 74:
			var s := s0 + rng.randf() * 50.0; var cote := -1.0 if rng.randf() < 0.5 else 1.0
			var t := rng.randf_range(-1.2, 2.8) if rng.randf() < 0.75 else rng.randf_range(3.0, 24.0)
			var e := pow(rng.randf(), 2.2) * 1.15 + 0.16
			if t < 0.0: e *= 0.7
			var q := pt(s, cote, t)
			if not pente_ok(q, 1.3): continue
			q.y -= e * 0.25
			var m := k % 3
			T[m].append(Transform3D(base_rot(e, 0.4), q)); C[m].append(Color.WHITE)
		for r in R.rochers:
			if r.y >= s0 and r.y < s0 + 50.0:
				T[0].append(Transform3D(Basis(Vector3.UP, r.y).scaled(Vector3(r.z, r.z * 1.35, r.z) * 1.1), Vector3(r.x, R.eau_y(r.y) - 0.35, -r.y))); C[0].append(Color.WHITE)
		for m in 3: multi(ms[m], T[m], C[m], "Rochers%d_%d" % [ch, m], m_sol, 0, 130)
		s0 += 50.0; ch += 1

func tapis() -> void:
	var h := Plantes.herbe(); var f := Plantes.fleur(rng); var ch := 0; var s0 := -20.0
	while s0 < R.longueur + 30.0:
		for cote in [-1.0, 1.0]:
			var T := []; var C := []; var Tf := []; var Cf := []
			for k in 330:
				var s := s0 + rng.randf() * 20.0; var t := 0.7 + pow(rng.randf(), 1.4) * 15.0
				var q := pt(s, cote, t)
				if not pente_ok(q, 0.95): continue
				q.y -= 0.04
				T.append(Transform3D(base_rot(rng.randf_range(0.6, 1.5) * (0.75 if t < 1.6 else 1.0), 0.15), q)); C.append(teinte(b.herbe, 0.18))
			for a in 5:
				var cs := s0 + rng.randf() * 20.0; var ct := rng.randf_range(1.5, 12.0); var col: Color = b.fleurs[rng.randi() % b.fleurs.size()]
				for k in 14:
					var q := pt(cs + rng.randfn() * 1.1, cote, maxf(1.0, ct + rng.randfn() * 1.1))
					if pente_ok(q, 0.9): Tf.append(Transform3D(base_rot(rng.randf_range(0.8, 1.5)), q)); Cf.append(teinte(col, 0.05))
			multi(h, T, C, "Herbe%d_%d" % [ch, int(cote)], m_feuil, 0, 48, false)
			multi(f, Tf, Cf, "Fleurs%d_%d" % [ch, int(cote)], m_feuil, 0, 48, false)
		s0 += 20.0; ch += 1

func bande(pts: Array, lat: Vector3, w0: float, w1: float, nom: String, fondu := false) -> void:
	var g := Geo.new(); var d := 0.0
	for j in pts.size():
		if j > 0: d += pts[j].distance_to(pts[j - 1])
		var w := lerpf(w0, w1, float(j) / (pts.size() - 1))
		var al := 1.0 - (smoothstep(0.35, 1.0, float(j) / (pts.size() - 1)) if fondu else 0.0)
		var nor: Vector3 = lat.cross(pts[mini(j + 1, pts.size() - 1)] - pts[maxi(j - 1, 0)]).normalized()
		for i in 5:
			var u := i / 4.0
			g.p(pts[j] + lat * (u - 0.5) * w + nor * 0.35 * sin(u * PI), nor, Vector2(u, d), Color(1, 1, 1, al))
	for j in pts.size() - 1:
		for i in 4:
			var a := j * 5 + i
			g.quad(a, a + 5, a + 6, a + 1)
	var mi := MeshInstance3D.new(); mi.mesh = g.maillage(m_casc); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ajoute(mi, nom)

func embrun(p: Vector3, taille: float) -> void:
	var m := Marker3D.new(); m.position = p; m.set_meta("taille", taille); ajoute(m, "Embrun"); m.add_to_group("embrun", true)

func cascades() -> void:
	var sites := []
	for g in R.gorges:
		var s: float = g[0] + 18.0
		while s < g[1] - 12.0: sites.append(s); s += 23.0
	var n := 0
	for k in b.cascades:
		if sites.is_empty(): break
		var s: float = sites.pop_at(rng.randi() % sites.size()); var cote := 1.0 if k % 2 == 0 else -1.0
		var pts := []; var t := 27.0
		var tg := R.tangente(s)
		while t >= -1.2:
			var q := pt(s, cote, t)
			for o in [-1.6, 1.6]: q.y = maxf(q.y, R.sol(q.x + tg.x * o, s - tg.z * o))
			q.y = maxf(q.y, R.eau_y(s)) + 0.30
			if pts.size() > 0: q.y = minf(q.y, pts[-1].y - 0.02)
			pts.append(q); t -= 0.8
		var l := rng.randf_range(3.4, 5.4)
		bande(pts, tg, l * 0.75, l, "Cascade%d" % n); n += 1
		var bas := pt(s, cote, -1.0); bas.y = R.eau_y(s) + 0.3; embrun(bas, 2.6)
	for c in R.chutes:
		if c[2] < 6.0:
			var s: float = c[0] + c[2]; embrun(Vector3(R.cx(s), R.eau_y(s) + 0.4, -s - 1.0), 2.4)

func arches() -> void:
	var br := FastNoiseLite.new(); br.seed = b.graine; br.frequency = 0.16; br.fractal_octaves = 3
	var n := 0
	for s in b.arches:
		var c := R.cx(s); var W := R.demi_largeur(s) + 5.5; var y := R.eau_y(s); var H := 13.0 if W < 14 else 16.0
		var lat := R.tangente(s).cross(Vector3.UP).normalized(); var g := Geo.new(); var prev := -1; var nq := 14
		for k in 31:
			var a := PI * k / 30.0; var ctr := Vector3(c, y - 2.0, -s) + lat * cos(a) * W + Vector3.UP * sin(a) * (H + 2.0)
			var ra := lat * cos(a) + Vector3.UP * sin(a); var fw := lat.cross(Vector3.UP).normalized()
			var ep := lerpf(3.6, 1.7, sin(a))
			var st := g.v.size()
			for q in nq + 1:
				var an := TAU * (q % nq) / nq; var d := ra * cos(an) + fw * sin(an) * 1.25
				var pos := ctr + d * ep; pos += d * br.get_noise_3dv(pos) * 1.8
				g.p(pos, d, Vector2.ZERO, Color(smoothstep(-0.2, 0.7, d.y), 0, 0.5, lerpf(0.5, 1.0, smoothstep(-0.8, 0.5, d.y))))
			if prev >= 0:
				for q in nq: g.quad(prev + q, prev + q + 1, st + q + 1, st + q)
			prev = st
		g.normales()
		if g.n[7 * 0 + 15 * 15 + 0].dot(Vector3.UP) < 0.0:
			for q in g.n.size(): g.n[q] = -g.n[q]
			for q in range(0, g.i.size(), 3): var z := g.i[q]; g.i[q] = g.i[q + 1]; g.i[q + 1] = z
		var mi := MeshInstance3D.new(); mi.mesh = g.maillage(m_sol); ajoute(mi, "Arche%d" % n); n += 1
		var T := []; var C := []; var m := Plantes.herbe()
		for k in 60:
			var a := rng.randf_range(0.5, PI - 0.5)
			var pos := Vector3(c, y - 2.0, -s) + lat * cos(a) * (W - 1.2) + Vector3.UP * sin(a) * (H + 0.5) + Vector3(0, 0, rng.randf_range(-1.6, 1.6))
			T.append(Transform3D(Basis(Vector3.RIGHT, PI).rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.6, rng.randf_range(1.5, 5.0), 1.6)), pos)); C.append(teinte(b.herbe, 0.1))
		multi(m, T, C, "Lianes%d" % n, m_feuil, 0, 120, false)

func iles() -> void:
	var r2 := RandomNumberGenerator.new(); r2.seed = b.graine
	var arbre := Plantes.feuillu(r2, false); var br := FastNoiseLite.new(); br.seed = b.graine + 2; br.frequency = 0.9; br.fractal_octaves = 4
	var T := []; var C := []
	for k in b.iles:
		var s: float = R.longueur * (k + 0.55) / b.iles + 60.0; var cote := -1.0 if k % 2 == 0 else 1.0
		var ray := rng.randf_range(9.0, 17.0)
		var x := R.cx(s) + cote * rng.randf_range(18.0, 60.0); var y := R.eau_y(s) + rng.randf_range(44.0, 68.0)
		var g := Geo.icosphere(4)
		for q in g.v.size():
			var d := g.v[q]; var p := d
			var bb := br.get_noise_3dv(d * 1.4 + Vector3(k * 7, 0, 0))
			if d.y > 0.0: p = Vector3(d.x, d.y * 0.16 + bb * 0.05, d.z) * Vector3(1.0 + bb * 0.35, 1, 1.0 + bb * 0.35)
			else:
				var rad := Vector2(d.x, d.z).length()
				p = Vector3(d.x * (1.0 + bb * 0.35), -pow(1.0 - rad, 0.75) * 1.25 * (1.0 + bb * 0.9) + bb * 0.14 * rad, d.z * (1.0 + bb * 0.35))
			g.v[q] = p * ray
			g.c[q] = Color(1.0 if d.y > -0.03 else 0.0, 0, 0.5, 1.0 if d.y > 0 else lerpf(0.55, 0.95, 1.0 + d.y))
		g.normales()
		var mi := MeshInstance3D.new(); mi.mesh = g.maillage(m_sol); mi.position = Vector3(x, y, -s); ajoute(mi, "Ile%d" % k)
		for a in 9:
			var an := rng.randf() * TAU; var rr := sqrt(rng.randf()) * ray * 0.72
			T.append(Transform3D(base_rot(rng.randf_range(0.8, 1.35)), mi.position + Vector3(cos(an) * rr, ray * 0.10, sin(an) * rr))); C.append(teinte(b.arbres[0][2]))
		var bord := mi.position + Vector3(-cote * ray * 0.95, ray * 0.05, ray * 0.15); var pts := []
		for q in 14: pts.append(bord + Vector3(-cote * 3.2 * pow(q / 13.0, 0.5), -pow(q / 13.0, 1.3) * 42.0, 0))
		bande(pts, Vector3(0.25 * cote, 0, 1).normalized(), 2.6, 5.5, "CascadeIle%d" % k, true)
	multi(arbre, T, C, "ArbresIles", m_feuil, 0, 0, false)

func merveilles() -> void:
	# cristaux
	var cm := Plantes.cristal(rng); var T := []; var C := []
	var cc := [Color(0.45, 0.9, 1.0), Color(0.75, 0.5, 1.0), Color(1.0, 0.55, 0.85), Color(0.5, 1.0, 0.8)]
	for k in b.cristaux:
		var q := pt(rng.randf() * R.longueur, -1.0 if rng.randf() < 0.5 else 1.0, rng.randf_range(0.6, 5.0))
		if not pente_ok(q, 1.1): continue
		var col: Color = cc[rng.randi() % 4]; col.a = 0.0
		for a in 3:
			T.append(Transform3D(base_rot(rng.randf_range(0.8, 2.4), 0.5), q + Vector3(rng.randfn() * 0.6, -0.15, rng.randfn() * 0.6))); C.append(col)
	paquets(cm, T, C, "Cristaux", 140)
	T = []; C = []
	var ch := Plantes.champignon()
	for k in b.champignons:
		var s := rng.randf() * R.longueur; var cote := -1.0 if rng.randf() < 0.5 else 1.0; var t := rng.randf_range(1.2, 9.0)
		var col := Color.from_hsv(rng.randf_range(0.46, 0.80), 0.55, 1.0); col.a = 0.0
		var gros := rng.randf_range(1.2, 4.2) if k % 3 == 0 else rng.randf_range(0.5, 1.3)
		for a in 1 + rng.randi() % 4:
			var q := pt(s + rng.randfn() * 0.9 * (1 if a else 0), cote, maxf(0.8, t + rng.randfn() * 0.9 * (1 if a else 0)))
			if not pente_ok(q, 0.9): continue
			T.append(Transform3D(base_rot(gros * (1.0 if a == 0 else rng.randf_range(0.25, 0.55)), 0.15), q)); C.append(col)
	paquets(ch, T, C, "Champignons", 130)
	T = []; C = []
	var lm := Plantes.lanterne()
	for k in b.lanternes:
		var s: float = R.longueur * (k + rng.randf()) / float(b.lanternes); var cote := -1.0 if rng.randf() < 0.5 else 1.0
		var x := R.cx(s) + cote * rng.randf_range(0.55, 1.3) * R.demi_largeur(s)
		T.append(Transform3D(base_rot(rng.randf_range(1.0, 1.9)), Vector3(x, R.eau_y(s) + rng.randf_range(2.8, 11.0), -s)))
		var col := Color(1.0, rng.randf_range(0.50, 0.70), 0.24); col.a = 1.0; C.append(col)
	paquets(lm, T, C, "Lanternes", 170)

func paquets(m: Mesh, T: Array, C: Array, nom: String, fin: float) -> void:
	var par := {}
	for k in T.size():
		var c := int(floor(-T[k].origin.z / 60.0))
		if not par.has(c): par[c] = [[], []]
		par[c][0].append(T[k]); par[c][1].append(C[k])
	for c in par: multi(m, par[c][0], par[c][1], "%s%d" % [nom, c], m_lum, 0, fin, false)

func montagnes() -> void:
	var br := FastNoiseLite.new(); br.seed = b.graine; br.fractal_octaves = 5; br.frequency = 0.9
	br.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var parent := Node3D.new(); ajoute(parent, "Lointain")
	for c in 3:
		var g := Geo.new(); var ray := 1500.0 - c * 330.0; var n := 260
		for k in n + 1:
			var a := TAU * k / n; var d := Vector3(cos(a), 0, sin(a))
			var h := ray * (0.085 + (0.20 - 0.045 * c) * pow(clampf(0.5 + 0.55 * br.get_noise_3d(d.x * 1.6 + c * 9, 0, d.z * 1.6), 0, 1), 1.7))
			g.p(d * ray + Vector3(0, -160, 0), -d, Vector2(float(k) / n, 0), Color.WHITE); g.p(d * ray + Vector3(0, h, 0), -d, Vector2(float(k) / n, h / (ray * 0.27)), Color.WHITE)
		for k in n: g.quad(k * 2, k * 2 + 1, k * 2 + 3, k * 2 + 2)
		var t := c / 2.0
		var m := mat("lointain", {"bruit": load("res://assets/bruit.png"), "base": (b.brume as Color).lerp(b.montagnes[0], 0.35 + 0.3 * t), "crete": (b.montagnes[0] as Color).lerp(b.montagnes[1], 0.25 + 0.6 * t), "neige": b.montagnes[2], "neiges": 0.75 - 0.25 * t})
		var mi := MeshInstance3D.new(); mi.mesh = g.maillage(m); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi); mi.owner = racine
