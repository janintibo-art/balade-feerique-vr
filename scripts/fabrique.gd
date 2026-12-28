class_name Fabrique extends RefCounted
## Construit le decor d'un biome (une seule fois, a la fabrication du jeu ; le resultat est enregistre).
var R: Riviere; var b: Dictionary; var racine: Node3D; var monde := ""
var rng := RandomNumberGenerator.new()
var soleil: Vector3
var gx0 := 0.0; var gw := 0; var gh := 0; var gpas := 4.0; var grille := PackedFloat32Array()
var m_sol: ShaderMaterial; var m_feuil: ShaderMaterial; var m_herbe: ShaderMaterial; var m_lum: ShaderMaterial; var m_casc: ShaderMaterial; var m_eau: ShaderMaterial; var m_lave: ShaderMaterial
var arbres_places := {}  # ombres douces au sol
var lueurs := {}         # tranche de riviere -> halos poses sur la roche [position, couleur, rayon]
var coulees := []        # cascades et laves deja posees [s, cote, largeur]
var passages := []       # portes de lumiere : centre et rayon
var joyaux := []         # grands cristaux a poser : maillage, puis tirages
var trame := []          # terrain dessine : lignes, points, colonnes
var voiles := FastNoiseLite.new()   # rideaux de plantes sur les parois
var cimes := {}          # tranche de riviere -> cimes des arbres [s, cote, distance a la rive, hauteur]

func mat(nom: String, par := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % nom)
	for k in par: m.set_shader_parameter(k, par[k])
	return m

func ajoute(n: Node3D, nom: String) -> void:
	n.name = nom; racine.add_child(n, true); n.owner = racine

func construire(cle: String) -> Node3D:
	monde = cle; b = Biomes.tous()[cle]; R = Riviere.new(b); rng.seed = b.graine
	racine = Node3D.new(); racine.name = "Decor"
	var bs := Basis.from_euler(Vector3(deg_to_rad(b.soleil.x), deg_to_rad(b.soleil.y), 0)); soleil = bs.z.normalized()
	var br := load("res://assets/bruit.png")
	var ps: Dictionary = b.sol.duplicate(); ps["bruit"] = br; m_sol = mat("sol", ps)
	var pf := {"atlas": load("res://assets/feuillage.png"), "lueur": b.get("feuille_lueur", 0.0), "jour": 0.40 if b.get("nuit", false) else 1.0, "givre": b.get("givre", 0.0)}; m_feuil = mat("feuillage", pf)
	pf["pousse"] = 52.0; pf["borne"] = 0.42 if b.get("nuit", false) and not b.has("givre") else 99.0; m_herbe = mat("feuillage", pf)   # un lot d'herbe de 20 m surgissait d'un bloc : charge de plus loin, il pousse touffe par touffe
	m_lum = mat("lumineux", {"force": b.get("eclat", 0.75)}); m_casc = mat("cascade", {"bruit": br, "lueur": 0.12 if b.get("nuit", false) else 0.05, "teinte": b.eau.clair.lerp(Color.WHITE, 0.6)})
	var pe: Dictionary = b.eau.duplicate(); pe["bruit"] = br; pe["nrm"] = load("res://assets/eau.png"); pe["vitesse"] = clampf(b.courant, 0.8, 2.6); pe["jour"] = 0.5 if b.get("nuit", false) else 1.0; pe["houle"] = R.houle; m_eau = mat("eau", pe); m_lave = mat("lave", {"bruit": br})
	voiles.seed = b.graine + 12; voiles.frequency = 0.05
	precalcul(); foret(); gemmes()
	if b.has("laves"): cascades()   # avant le terrain : la lave eclaire la roche
	terrain(); eau(); rochers(); tapis()
	if not b.has("laves"): cascades()
	poser_gemmes(); arches(); iles(); merveilles(); montagnes()
	orgues(); piliers(); glacons(); tunnels(); arcs(); murs()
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

## Part du soleil que les falaises laissent passer en un point.
func au_soleil(x: float, s: float, y: float) -> float:
	var d := 5.0; var l := 1.0
	while d < 170.0 and l > 0.0:
		var e := hg(x + soleil.x * d, s - soleil.z * d) - (y + 0.8 + soleil.y * d)
		if e > 0.0: l = minf(l, clampf(1.0 - e / (0.10 * d + 0.6), 0, 1))
		d *= 1.22
	return l

func lumiere(x: float, s: float, y: float, voutes := false) -> float:
	var l := au_soleil(x, s, y)
	if voutes and l > 0.0: l = minf(l, 1.0 - voute(Vector3(x, y, -s)) * (0.5 if b.get("nuit", false) else 1.0))   # ombre plus legere sous la lune
	var ao := clampf(1.0 - (maxf(hg(x + 7, s), y) + maxf(hg(x - 7, s), y) + maxf(hg(x, s + 7), y) + maxf(hg(x, s - 7), y) - 4.0 * y) / 70.0, 0.35, 1.0)
	return (0.42 + 0.58 * l) * ao * (1.0 - 0.72 * R.tunnel(s) * (1.0 - smoothstep(6.0, 14.0, y - R.eau_y(s))))

## Part du soleil cachee par les arches : le Quest n'a pas d'autre ombre pour les poser dans la gorge.
func voute(p: Vector3) -> float:
	var o := 0.0
	for a: float in b.arches:
		var fw := R.tangente(a); fw = Vector3(fw.x, 0, fw.z).normalized(); var v := soleil.dot(fw)
		if absf(-p.z - a) > 60.0 or absf(v) < 0.05: continue
		var lat := fw.cross(Vector3.UP); var W := R.demi_largeur(a) + 4.0; var H := 15.0 if W < 12.5 else 18.0; var q := p - Vector3(R.cx(a), R.eau_y(a) - 2.0, -a)
		var d1 := maxf((-6.0 * signf(v) - q.dot(fw)) / v, 0.2); var d2 := (6.0 * signf(v) - q.dot(fw)) / v
		for k in 13 if d2 > d1 else 0:
			var u := q + soleil * lerpf(d1, d2, k / 12.0); var x := u.dot(lat); var an := atan2(maxf(u.y, 0.0) / H, x / W)
			o = maxf(o, smoothstep(1.25, 0.85, Vector3(x - cos(an) * W, u.y - sin(an) * H, u.dot(fw) / 1.25).length() / lerpf(4.6, 1.7, sin(an))))
	return o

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

## Distances a la rive des colonnes du terrain dessine.
const EXTS := [0.35, 0.9, 1.7, 2.7, 4.0, 5.5, 7.5, 10.0, 13.0, 16.5, 20.5, 25.0, 31.0, 39.0, 49.0, 62.0, 80.0, 105.0, 140.0, 185.0, 235.0]

## Hauteur du terrain tel qu'il est dessine, tout droit d'une colonne a l'autre : le sol exact passe parfois vingt metres plus haut, et un arbre pose dessus pendrait dans le ciel.
func dessine(s: float, cote: float, t: float) -> float:
	if t < EXTS[0]: return pt(s, cote, t).y
	var k := 1
	while k < EXTS.size() - 1 and EXTS[k] < t: k += 1
	return lerpf(pt(s, cote, EXTS[k - 1]).y, pt(s, cote, EXTS[k]).y, (t - EXTS[k - 1]) / (EXTS[k] - EXTS[k - 1]))

func terrain() -> void:
	var exts := EXTS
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
	trame = [L, P, nc]
	var N := PackedVector3Array(); N.resize(P.size())
	for j in L.size():
		for i in nc:
			var a := P[j * nc + mini(i + 1, nc - 1)] - P[j * nc + maxi(i - 1, 0)]
			var d := P[mini(j + 1, L.size() - 1) * nc + i] - P[maxi(j - 1, 0) * nc + i]
			N[j * nc + i] = a.cross(d).normalized()
			if N[j * nc + i].y < 0: N[j * nc + i] = -N[j * nc + i]
	var pas := 36; var idx := 0; var perso := b.has("murs") or not lueurs.is_empty(); var rid := []
	for s: float in L if b.has("murs") else []: rid.append([rideau(s, -1.0), rideau(s, 1.0)])
	for j0 in range(0, L.size() - 1, pas):
		var g := Geo.new(); var j1 := mini(j0 + pas, L.size() - 1)
		for j in range(j0, j1 + 1):
			var ref := [reflet(L[j], -1.0), reflet(L[j], 1.0)]
			for i in nc:
				var q := P[j * nc + i]; var t: float = absf(cols[i][1])
				var s2 := -q.z
				var sab := 1.0 - smoothstep(0.6, 3.2, t + R.nb.get_noise_2d(q.x * 2.0, s2 * 2.0) * 2.0)
				if t == 0.0: sab = 1.0
				var om: float = 1.0
				for dd in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
					om -= 0.13 * minf(arbres_places.get(Vector2i(int(floor(q.x / 4.0)), int(floor(s2 / 4.0))) + dd, 0.0), 1.0)
				var lu := lumiere(q.x, s2, q.y, true)
				if perso:
					var hl := halo(q); var mo := 0.0
					for o in range(-3, 4) if t > 1.5 and t < 18.0 and not rid.is_empty() else []:   # mousse : la roche verdit et s'eclaire autour des rideaux de plantes, en fondu le long de la rive
						var r: Array = rid[clampi(j + o, 0, L.size() - 1)][int(cols[i][0] > 0.0)]
						if not r.is_empty(): var h: float = q.y - r[3]; mo += (4 - absi(o)) / 16.0 * float(r[0]) * smoothstep(r[2] - 4.0, r[2] + 2.0, h) * (1.0 - smoothstep(r[1], r[1] + 5.0, h))
					if mo > 0.0: hl += (b.murs.mousse as Vector3) * mo * clampf(0.85 + 1.3 * R.nb.get_noise_3d(q.x * 4.0, q.y * 4.0, q.z * 4.0), 0.25, 1.3) * (1.0 - lu) * (1.0 - smoothstep(0.6, 0.9, N[j * nc + i].y))
					if t > 0.3: hl += (ref[int(cols[i][0] > 0.0)] as Vector3) * (1.0 - lu) * (1.0 - smoothstep(15.0, 40.0, q.y - R.eau_y(s2))) * (1.0 - 0.6 * smoothstep(0.6, 0.9, N[j * nc + i].y))
					g.perso.append_array([hl.x, hl.y, hl.z, 0.0])
				g.p(q, N[j * nc + i], Vector2.ZERO, Color(1.0 - sab * 0.85, sab, clampf(0.5 + R.na.get_noise_2d(q.x * 3.0, s2 * 3.0), 0, 1), lu * maxf(om, 0.5)))
		var lit := Geo.new(); lit.perso = g.perso; lit.v = g.v; lit.n = g.n; lit.u = g.u; lit.c = g.c; var bas := exts.size() + 1
		for j in j1 - j0:
			for i in nc - 1:
				var a := j * nc + i
				if i >= bas and i < bas + 4: lit.quad(a, a + nc, a + nc + 1, a + 1)
				else: g.quad(a, a + nc, a + nc + 1, a + 1)
		var mi := MeshInstance3D.new(); mi.mesh = g.maillage(m_sol); ajoute(mi, "Sol%d" % idx)
		# le fond profond est a part : le Quest ne le dessine pas quand l'eau le cache
		var ut := {}; var net := Geo.new()
		for q in lit.i:
			if not ut.has(q):
				ut[q] = net.p(lit.v[q], lit.n[q], lit.u[q], lit.c[q])
				if not lit.perso.is_empty(): net.perso.append_array(lit.perso.slice(q * 4, q * 4 + 4))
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
	var U := Riviere.COLONNES   # et les teintes posees plus bas : Riviere.vague refait le meme calcul pour les bateaux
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
				g.p(Vector3(x, y, -sj), Vector3(0, 1, dy).normalized(), Vector2(U[i] * w, sj), Color(prof, clampf(maxf(R.remous(sj), bouillon * 0.95), 0, 1), ch, lumiere(x, sj, y, true))); g.perso.append_array([rg, rd, w + 4.0, R.dcx(sj)])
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

## Distance a la rive (negative = au-dessus de l'eau) a partir de laquelle rien ne gene : ni la coque ni la tete, ni le marcheur du canyon.
func passage(s: float, cote: float) -> float:
	if not b.has("activites"): return -0.10 if Biomes.genre(monde) == "rafting" else -0.30
	var lim := R.demi_largeur(s) + 0.35; var k := sqrt(1.0 + pow(R.dcx(s), 2.0))   # le marcheur s'arrete avant : voir Canyon.limite
	while lim > 0.8 and maxf(R.sol(R.cx(s) + cote * (lim + 0.6) * k, s), R.sol(R.cx(s - 0.5) + cote * (lim + 0.6) * k, s - 0.5)) > R.eau_y(s) + 0.75: lim -= 0.25
	return lim - R.demi_largeur(s) + 0.30

## De combien les pointes d'un cristal ou d'un rocher depassent de son pied vers la riviere, a hauteur de joueur (sous « bas », rien ne touche : c'est sous l'eau).
func avance(pointes: PackedVector3Array, bs: Basis, vers: Vector3, haut: float, bas := -99.0) -> float:
	var d := 0.0
	for p in pointes: var q := bs * p; if q.y < haut and q.y > bas: d = maxf(d, q.dot(vers))
	return d

func pointes_de(m: ArrayMesh) -> PackedVector3Array:
	var v: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]; var r := PackedVector3Array()
	for k in range(0, v.size(), 5): r.append(v[k]); r.append(v[k + 2]); r.append(v[k + 4])
	return r

## Point de la rive ou poser un cristal : la paroi monte des le bord, alors le pied redescend vers l'eau au lieu de rester accroche en l'air.
func pied(s: float, cote: float, t: float) -> Vector3:
	var q := pt(s, cote, t)
	while q.y > R.eau_y(s) + 0.4 and t > -0.6: t -= 0.25; q = pt(s, cote, t)
	return q

## Place libre la plus proche le long de la rive : ni dans la nappe d'une chute, ni dans le pied d'une arche.
func degage(s: float, cote: float, large: float) -> float:
	for k in 90:
		var x := s + 0.25 * ((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0); var ok := true
		for q in coulees: if q[1] == cote and absf(x - q[0]) < q[2] * 0.5 + large: ok = false
		for a in b.arches: if absf(x - a) < 5.6 + large: ok = false
		if ok: return x
	return s

## Largeur de rive libre entre la limite du passage et la paroi : la place qu'un grand cristal a pour se montrer.
func largeur_rive(s: float, cote: float) -> float:
	var m := 2.4
	for d: float in [-0.8, 0.0, 0.8]:
		var t0 := passage(s + d, cote); var l := 0.0
		while l < m and pt(s + d, cote, t0 + l).y < R.eau_y(s + d) + 1.0: l += 0.2
		m = l
	return m

## Un grand cristal cherche la rive la plus large a quelques metres de la : contre une paroi a pic, la roche l'avalerait.
func abri(s: float, cote: float, large: float, loin: float) -> float:
	var x0 := degage(s, cote, large); var r := x0; var mieux := -99.0
	if passages.is_empty(): passages = anneaux()
	for k in int(loin * 4.0) + 1:
		var x := x0 + 0.5 * ((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0); var n := largeur_rive(x, cote) - 0.06 * absf(x - x0)
		if n < mieux + 0.15 or degage(x, cote, large) != x or R.chutes.any(func(c): return x > c[0] - 3.0 and x < c[0] + c[2] + 2.0): continue
		if passages.any(func(p: Vector4): return absf(x + p.z) < large + 0.5 and R.ecart(p.x, -p.z) * cote + p.w > R.demi_largeur(-p.z) - 0.4): continue   # une porte de lumiere deborde sur cette rive
		mieux = n; r = x
	return r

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
				if not R.tunnels.is_empty() and t < 15.0 and R.tunnel(s) > 0.02: continue
				var q := pt(s, cote, t)
				if not pente_ok(q, 0.85): continue
				q.y = dessine(s, cote, t)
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
				q.y = dessine(s, cote, t) - 0.4   # de loin, un pied enterre ne se voit pas ; un pied en l'air, si
				var e := rng.randi() % esp.size()
				var cc := teinte((esp[e][2] as Color).lerp(b.arbres_loin, 0.65))
				T2[e].append(Transform3D(base_rot(rng.randf_range(1.0, 1.7)), q)); C2[e].append(cc)
			for e in esp.size():
				multi(pres[e], T[e], C[e], "Arbres%d_%d_%d" % [ch, int(cote), e], m_feuil, 0, 85)
				multi(loin[e], T[e], C[e], "ArbresL%d_%d_%d" % [ch, int(cote), e], m_feuil, 85, 0, false)
				multi(loin[e], T2[e], C2[e], "Foret%d_%d_%d" % [ch, int(cote), e], m_feuil, 0, 0, false)
		s0 += 50.0; ch += 1

func rochers() -> void:
	var ms := [Plantes.rocher(3), Plantes.rocher(8), Plantes.rocher(15)]; var po := ms.map(func(q: ArrayMesh) -> PackedVector3Array: return q.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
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
			q.y = minf(q.y, dessine(s, cote, t)) - e * 0.25
			var m := k % 3; var bs := base_rot(e, 0.4)
			if t < 3.0 and not b.has("activites"):   # la coque longe la rive et passait a travers : le rocher recule jusqu'a la laisser passer (a pied, au canyon, l'oeil reste au-dessus)
				var place := true
				for n in 6:   # plus haut sur la rive, il presente un flanc plus large : on recommence tant qu'il deborde
					var y := R.eau_y(s) - q.y; var d := avance(po[m], bs, R.tangente(s).cross(Vector3.UP).normalized() * -cote, y + 1.6, y); var ta := d + passage(s, cote)
					if d <= 0.0 or ta <= t + 0.01: break
					t = ta; q = pt(s, cote, t); place = pente_ok(q, 1.3) and q.y <= R.eau_y(s) + 0.9
					if not place: break
					q.y = minf(q.y, dessine(s, cote, t)) - e * 0.25
				if not place: continue   # au pied d'une paroi, il n'y a pas la place
			var vu := lerpf(0.35, 1.0, au_soleil(q.x, -q.z, q.y)); T[m].append(Transform3D(bs, q)); C[m].append(Color(1.0, vu, vu, 1.0))   # Quest : soleil recu
		for r in R.rochers:
			if r.y >= s0 and r.y < s0 + 50.0:
				T[0].append(Transform3D(Basis(Vector3.UP, r.y).scaled(Vector3(r.z, r.z * 1.35, r.z) * 1.1), Vector3(r.x, R.eau_y(r.y) - 0.35, -r.y))); var vu := lerpf(0.35, 1.0, au_soleil(r.x, r.y, R.eau_y(r.y) + 0.5)); C[0].append(Color(1.0, vu, vu, 1.0))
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
				q.y = dessine(s, cote, t) - 0.04
				T.append(Transform3D(base_rot(rng.randf_range(0.6, 1.5) * (0.75 if t < 1.6 else 1.0), 0.15), q)); C.append(teinte(b.herbe, 0.18))
			for a in 5:
				var cs := s0 + rng.randf() * 20.0; var ct := rng.randf_range(1.5, 12.0); var col: Color = b.fleurs[rng.randi() % b.fleurs.size()]
				for k in 14:
					var fs := cs + rng.randfn() * 1.1; var ft := maxf(1.0, ct + rng.randfn() * 1.1); var q := pt(fs, cote, ft); q.y = dessine(fs, cote, ft)
					if pente_ok(q, 0.9): Tf.append(Transform3D(base_rot(rng.randf_range(0.8, 1.5)), q)); Cf.append(teinte(col, 0.05))
			multi(h, T, C, "Herbe%d_%d" % [ch, int(cote)], m_herbe, 0, 64, false)
			multi(f, Tf, Cf, "Fleurs%d_%d" % [ch, int(cote)], m_herbe, 0, 64, false)
		s0 += 20.0; ch += 1

func bande(pts: Array, lat: Vector3, w0: float, w1: float, nom: String, fondu := false, matiere: Material = null, greve := 0.0) -> void:
	var g := Geo.new(); var d := 0.0; var nu := 9 if greve != 0.0 else 5   # greve : cote de la riviere ou la nappe se pose sur la terre ferme (canyons)
	for j in pts.size():
		if j > 0: d += pts[j].distance_to(pts[j - 1])
		var w := lerpf(w0, w1, float(j) / (pts.size() - 1))
		var al := 1.0 - (smoothstep(0.35, 1.0, float(j) / (pts.size() - 1)) if fondu else 0.0)
		var nor: Vector3 = lat.cross(pts[mini(j + 1, pts.size() - 1)] - pts[maxi(j - 1, 0)]).normalized()
		for i in nu:
			var u := i / float(nu - 1)
			g.p(pts[j] + lat * (u - 0.5) * w + nor * 0.35 * sin(u * PI), nor, Vector2(u, d), Color(1, 1, 1, al))
	if greve != 0.0: ruisseler(g, nu, greve)
	for j in g.v.size() / nu - 1:
		for i in nu - 1:
			var a := j * nu + i
			g.quad(a, a + nu, a + nu + 1, a + 1)
	var mi := MeshInstance3D.new(); mi.mesh = g.maillage(matiere if matiere else m_casc); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ajoute(mi, nom)

## En canyon la chute se pose sur la greve, a cote du marcheur : sa nappe epouse la roche dessinee, puis l'eau ruisselle en eventail jusqu'a la riviere.
func ruisseler(g: Geo, nu: int, cote: float) -> void:
	for a in range(g.v.size() - 15 * nu, g.v.size()):   # les quinze rangs qui tombent (voir jaillir) passent devant les saillies
		var m := paroi(coupe(-g.v[a].z, cote), g.v[a].y)
		if m != Vector3.INF and (m.x - g.v[a].x) * cote < 0.06: g.v[a].x = m.x - cote * 0.06
	var pied := g.v.size() - nu; var mz := g.v[pied + nu / 2].z
	for i in nu: g.v[pied + i].y = relief(g.v[pied + i], cote) + 0.06
	for j in range(1, 9):
		for i in nu:
			var p := g.v[pied + i]; var f := j / 8.0; var q := p; q.z += (p.z - mz) * 0.25 * f; q.x = lerpf(p.x, pt(-q.z, cote, -0.45).x, f); q.y = relief(q, cote) + 0.06
			g.p(q, Vector3.UP, g.u[g.u.size() - nu] + Vector2(0, q.distance_to(g.v[g.v.size() - nu]) * 2.2), Color(1, 1, 1, 1.0 - smoothstep(0.55, 1.0, f)))
	for a in range(pied, g.v.size() - nu):   # entre deux points de la nappe le sol peut depasser : elle se souleve juste ce qu'il faut
		for k in 25 if (a - pied) % nu < nu - 1 else 0:
			var u := (k / 5) * 0.25; var w := (k % 5) * 0.25; var q := g.v[a] * (1.0 - maxf(u, w)) + g.v[a + nu + 1] * minf(u, w) + (g.v[a + nu] if u > w else g.v[a + 1]) * absf(u - w)
			var manque := relief(q, cote) + 0.04 - q.y
			if manque > 0.0: for c: int in [a, a + nu, a + nu + 1, a + 1]: g.v[c].y += manque

## Hauteur du terrain dessine sous un point de la berge (la paroi met parfois le pied dans l'eau) ; au large, celle de l'eau.
func relief(q: Vector3, cote: float) -> float:
	var s := -q.z; var c := coupe(s, cote); var y := R.eau_y(s); c.insert(0, pt(s, cote, -0.25 * R.demi_largeur(s)))
	for k in c.size() - 1: if (q.x - c[k].x) * cote >= 0.0 and (q.x - c[k + 1].x) * cote < 0.0: y = maxf(y, lerpf(c[k].y, c[k + 1].y, (q.x - c[k].x) / (c[k + 1].x - c[k].x)))
	return y

func embrun(p: Vector3, taille: float) -> void:
	var m := Marker3D.new(); m.position = p; m.set_meta("taille", taille); ajoute(m, "Embrun"); m.add_to_group("embrun", true)

## L'eau quitte la derniere marche dans son elan et retombe au bord de la riviere, au lieu de se coucher sur la rive comme une nappe.
## pts : trace qui suit le sol, un point tous les 0,8 m depuis 27 m de la rive. (La lave, elle, coule sur la rive.)
func jaillir(pts: Array, s: float, cote: float) -> Array:
	var t1 := passage(s, cote) + 0.45 if b.has("activites") else 0.25; var ye := R.eau_y(s); var k := pts.size() - 2; var out := []
	while k > 6 and (pts[k].y - pts[k + 1].y < 0.9 or pts[k].y - ye < 3.5): k -= 1   # dans la derniere paroi
	while k > 6 and pts[k - 1].y - pts[k].y > 0.75: k -= 1                           # sa levre
	for essai in 4:   # la paroi avance parfois jusqu'a l'eau : le pied s'ecarte alors un peu plus du bord
		var sec := pt(s, cote, t1).y - ye; var y1 := ye - 0.15 + (sec if sec > 0.0 and sec < 1.5 else 0.0); var gene := maxf(sec - 1.0, 0.0)
		var x1 := 27.0 - 0.8 * k - t1; var h: float = pts[k].y - y1; var p := minf((pts[k - 1].y - pts[k].y) / 0.8 + 0.2, 0.45 * h / x1); out = pts.slice(0, k + 1)
		for i in range(1, 16):
			var x := x1 * pow(i / 15.0, 0.6); var q := pt(s, cote, t1 + x1 - x); var j := k + x / 0.8; var j0 := mini(int(j), pts.size() - 2); var sol := lerpf(pts[j0].y, pts[j0 + 1].y, j - j0) - 0.05
			q.y = pts[k].y - p * x - (h - p * x1) * pow(x / x1, 2.0); gene = maxf(gene, sol - q.y if i < 15 else 0.0); out.append(Vector3(q.x, maxf(q.y, sol) if i < 14 else q.y, q.z))
		if gene < 0.4: break
		t1 -= 0.2
	return out

## Dans le lit d'une cascade ou d'une coulee de la rive : rien n'y pousse, l'eau sortirait du feuillage.
func dans_coulee(p: Vector3) -> bool:
	var e := R.ecart(p.x, -p.z)
	return absf(e) - R.demi_largeur(-p.z) < 27.0 and coulees.any(func(q): return q[1] == signf(e) and absf(-p.z - q[0]) < q[2] * 0.5 + 0.4)

func cascades() -> void:
	var sites := []
	for g in R.gorges:
		var s: float = g[0] + 18.0
		while s < g[1] - 12.0:
			if R.tunnel(s) < 0.02: sites.append(s)
			s += 23.0
	var n := 0
	for k in b.cascades + int(b.get("laves", 0)):
		if sites.is_empty(): break
		var feu: bool = k >= b.cascades
		var s: float = sites.pop_at(rng.randi() % sites.size()); var cote := 1.0 if k % 2 == 0 else -1.0
		for a in b.arches: if absf(s - a) < 9.5: s = a + (9.5 if s >= a else -9.5)   # a cote de l'arche, pas dans son pied
		var l := rng.randf_range(3.4, 5.4); var pts := []; var t := 27.1 if feu else 27.0; coulees.append([s, cote, l])
		var tg := R.tangente(s); var large := [-1.6, 1.6] if feu else [-0.45 * l, -0.22 * l, 0.22 * l, 0.45 * l]
		while t >= (-0.4 if feu else -1.2):
			var q := pt(s, cote, t)
			for o in large: q.y = maxf(q.y, R.sol(q.x + tg.x * o, s - tg.z * o))   # aucune bosse ne perce la nappe
			q.y = maxf(q.y, R.eau_y(s)) + 0.30
			if pts.size() > 0: q.y = minf(q.y, pts[-1].y - 0.02)
			pts.append(q); t -= 0.8
		if feu: var q := pt(s, cote, -0.25); q.y = R.eau_y(s) - 0.4; pts.append(q)   # la lave plonge au bord : jamais dans les yeux de qui longe la rive
		else: pts = jaillir(pts, s, cote)
		if feu: for q in range(0, pts.size(), 3): eclairer(pts[q] + Vector3.UP * 1.5, Vector3(2.6, 0.75, 0.16), 9.0)
		if feu:   # elle passe la berge en s'arrondissant, sans arete
			var e := pts.size() - 2; var c: Vector3 = pts[e]; var c0 := c.lerp(pts[e - 1], 0.6); var c1 := c.lerp(pts[e + 1], 0.6); pts.remove_at(e)
			for q in 4: pts.insert(e + q, c0.lerp(c, q / 3.0).lerp(c.lerp(c1, q / 3.0), q / 3.0))
		bande(pts, tg * cote, l * (0.45 if feu else 0.75), l * (0.8 if feu else 1.0), ("Lave%d" if feu else "Cascade%d") % n, false, m_lave if feu else m_casc, cote if b.has("activites") and not feu else 0.0); n += 1
		var bas: Vector3 = pts[-1] - tg.cross(Vector3.UP).normalized() * cote * (0.0 if feu else 0.8); bas.y = maxf(R.sol(bas.x, s), R.eau_y(s)) + 0.3; embrun(bas, 2.6)
	for lot in racine.get_children():   # les arbres sont plantes avant les cascades : ceux qui sont dans leur lit s'effacent
		if not (lot is MultiMeshInstance3D and String(lot.name).begins_with("Arbres")): continue
		for k in lot.multimesh.instance_count:
			var o: Vector3 = lot.multimesh.get_instance_transform(k).origin
			if dans_coulee(lot.position + o): lot.multimesh.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), o))
	for c in R.chutes:
		if c[2] < 6.0:
			var s: float = c[0] + c[2]; embrun(Vector3(R.cx(s), R.eau_y(s) + 0.4, -s - 1.0), 2.4)

## Arches de roche : deux piliers evases poses sur les rives, devant les parois, et une voute couverte de mousse.
func arches() -> void:
	var br := FastNoiseLite.new(); br.seed = b.graine; br.frequency = 0.16; br.fractal_octaves = 3
	var n := 0; var garde := 0.9 if b.has("activites") else 0.25   # le pied laisse passer la coque, et en canyon le marcheur
	for s in b.arches:
		var c := R.cx(s); var W := R.demi_largeur(s) + 4.0; var y := R.eau_y(s); var H := 13.0 if W < 12.5 else 16.0
		var lat := R.tangente(s).cross(Vector3.UP).normalized(); var fw := lat.cross(Vector3.UP).normalized(); var g := Geo.new(); var nk := 44; var nq := 20; var rg := reflet(s, -1.0); var rd := reflet(s, 1.0)
		var peau := func(a: float, an: float) -> Vector3:
			var d := (lat * cos(a) + Vector3.UP * sin(a)) * cos(an) + fw * sin(an) * 1.25
			var pos := Vector3(c, y - 2.0, -s) + lat * cos(a) * W + Vector3.UP * sin(a) * (H + 2.0) + d * lerpf(4.6, 1.7, sin(a)); pos += d * br.get_noise_3dv(pos) * 1.8
			var x := absf(R.ecart(pos.x, -pos.z)) - R.demi_largeur(-pos.z) - garde - 0.5 * absf(br.get_noise_3dv(pos * 2.3))
			return pos + lat * signf(cos(a)) * ((sqrt(x * x + 0.16) - x) * 0.5 * smoothstep(5.0, 2.8, pos.y - y))
		for k in nk + 1:
			for q in nq:
				var a := PI * k / nk; var an := TAU * q / nq; var pos: Vector3 = peau.call(a, an); var dy := sin(a) * cos(an)
				var lu := lerpf(0.5, 1.0, smoothstep(-0.8, 0.5, dy)) * lumiere(pos.x, -pos.z, pos.y)
				if b.has("murs") or not lueurs.is_empty():   # l'interieur des pieds recoit aussi la lumiere de la paroi d'en face
					var hl := halo(pos) + rg.lerp(rd, 0.5 + 0.5 * cos(a)) * (1.0 - lu) * (0.75 - 0.25 * cos(an)); g.perso.append_array([hl.x, hl.y, hl.z, 0.0])
				g.p(pos, Vector3.UP, Vector2.ZERO, Color(smoothstep(-0.2, 0.7, dy), 1.0 - smoothstep(0.1, 0.7, pos.y - y), 0.5, lu))
				if k > 0: var i := g.v.size() - 1; var j := i - q + (q + 1) % nq; g.quad(i - nq, j - nq, j, i)
		g.normales()
		if g.n[nk / 2 * nq].y < 0.0:
			for q in g.n.size(): g.n[q] = -g.n[q]
			for q in range(0, g.i.size(), 3): var z := g.i[q]; g.i[q] = g.i[q + 1]; g.i[q + 1] = z
		var mi := MeshInstance3D.new(); mi.mesh = g.maillage(m_sol); ajoute(mi, "Arche%d" % n); n += 1
		var T := []; var C := []; var m := Plantes.herbe()
		for k in 60:   # touffes pendues sous la voute, racines dans la roche
			var a := rng.randf_range(0.5, PI - 0.5); var dz := rng.randf_range(-1.6, 1.6); var tour := rng.randf() * TAU; var e := rng.randf_range(1.5, 5.0); var pos := Vector3.ZERO
			for essai in 12:   # plus haut sous la voute si elle pend dans le passage
				pos = peau.call(a, PI - asin(dz / (1.25 * lerpf(4.6, 1.7, sin(a))))) + Vector3.UP * 0.25
				if pos.y - 0.66 * e > y + 2.9: break
				a = lerpf(a, PI * 0.5, 0.12); e = maxf(e * 0.94, 1.5)
			T.append(Transform3D(Basis(Vector3.RIGHT, PI).rotated(Vector3.UP, tour).scaled(Vector3(1.6, e, 1.6)), pos)); C.append(teinte(b.herbe, 0.1))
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
	var T2 := []; var C2 := []   # un arbre de chaque ile a tour de role : le Quest n'en montre qu'une partie, et les dernieres iles restaient nues
	for a in 9: for k in b.iles: T2.append(T[k * 9 + a]); C2.append(C[k * 9 + a])
	multi(arbre, T2, C2, "ArbresIles", m_feuil, 0, 0, false)

func merveilles() -> void:
	# cristaux
	var cm := Plantes.cristal(rng); var po := pointes_de(cm); var T := []; var C := []
	var cc: Array = b.get("cristaux_c", [Color(0.45, 0.9, 1.0), Color(0.75, 0.5, 1.0), Color(1.0, 0.55, 0.85), Color(0.5, 1.0, 0.8)]); var tc: Array = b.get("cristaux_taille", [0.8, 2.4])
	for k in b.cristaux:
		var q := pt(rng.randf() * R.longueur, -1.0 if rng.randf() < 0.5 else 1.0, rng.randf_range(0.6, 5.0))
		if not pente_ok(q, 1.1): continue
		var cote := signf(R.ecart(q.x, -q.z)); var lat := R.tangente(-q.z).cross(Vector3.UP).normalized() * cote; var ds := degage(-q.z, cote, 1.5) + q.z
		var col: Color = cc[rng.randi() % cc.size()]; col.a = 0.0
		for a in 3:
			var bs := base_rot(lerpf(tc[0], tc[1], pow(rng.randf(), 1.0 if tc[1] < 3.0 else 1.8)), 0.5); var p := q + Vector3(rng.randfn() * 0.6, 0, rng.randfn() * 0.6)
			# hors des chutes et du passage ; le pied suit le sol au bord d'une marche
			if ds != 0.0: p = pied(ds - p.z, cote, absf(R.ecart(p.x, -p.z)) - R.demi_largeur(-p.z))
			var sp := -p.z; p += lat * maxf(avance(po, bs, -lat, R.eau_y(sp) + 2.7 - p.y) + passage(sp, cote) - (absf(R.ecart(p.x, sp)) - R.demi_largeur(sp)), 0.0)
			if R.chutes.any(func(c): return c[2] < 6.0 and sp > c[0] - 1.5 and sp < c[0] + c[2] + 1.0): continue   # il pendrait dans la nappe de la chute
			p.y = minf(p.y, R.sol(p.x, sp)) - 0.15; T.append(Transform3D(bs, p)); C.append(col)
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
			var tr := Transform3D(base_rot(gros * (1.0 if a == 0 else rng.randf_range(0.25, 0.55)), 0.15), q)
			if not dans_coulee(q): T.append(tr); C.append(col)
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
			if b.get("mesas", false):
				var u := 0.5 + 0.55 * br.get_noise_3d(d.x * 2.2 + c * 9, 0, d.z * 2.2)
				h = ray * (0.075 + 0.075 * smoothstep(0.40, 0.45, u) + 0.055 * smoothstep(0.60, 0.64, u) + 0.006 * sin(a * 90.0))
			g.p(d * ray + Vector3(0, -160, 0), -d, Vector2(float(k) / n, 0), Color.WHITE); g.p(d * ray + Vector3(0, h, 0), -d, Vector2(float(k) / n, h / (ray * 0.27)), Color.WHITE)
		for k in n: g.quad(k * 2, k * 2 + 1, k * 2 + 3, k * 2 + 2)
		var t := c / 2.0
		var m := mat("lointain", {"bruit": load("res://assets/bruit.png"), "base": (b.brume as Color).lerp(b.montagnes[0], 0.35 + 0.3 * t), "crete": (b.montagnes[0] as Color).lerp(b.montagnes[1], 0.25 + 0.6 * t), "neige": b.montagnes[2], "neiges": 0.75 - 0.25 * t})
		var mi := MeshInstance3D.new(); mi.mesh = g.maillage(m); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi); mi.owner = racine
	if b.get("volcan", false): volcan(parent)

## Volcan au bout de la vallee, avec son panache.
func volcan(parent: Node3D) -> void:
	var br := FastNoiseLite.new(); br.seed = b.graine + 4; br.frequency = 1.1; br.fractal_octaves = 4
	var g := Geo.new(); var nr := 26; var nt := 96
	for j in nr + 1:
		var h := float(j) / nr
		for k in nt + 1:
			var a := TAU * (k % nt) / nt; var d := Vector3(cos(a), 0, sin(a)); var bb := br.get_noise_3d(d.x * 2.0, h * 1.4, d.z * 2.0)
			var r := lerpf(610.0, 62.0, pow(h, 0.52)) * (1.0 + 0.16 * bb * (1.0 - h * 0.6))
			g.p(Vector3(d.x * r, h * 455.0 * (1.0 + (0.035 * bb if j == nr else 0.0)) - 60.0, d.z * r), d, Vector2(float(k) / nt, h), Color(bb, 0, 0, 1))
	for j in nr:
		for k in nt: var a := j * (nt + 1) + k; g.quad(a, a + 1, a + nt + 2, a + nt + 1)
	var m := mat("volcan", {"bruit": load("res://assets/bruit.png"), "base": (b.brume as Color).lerp(b.montagnes[0], 0.6), "crete": (b.montagnes[1] as Color).darkened(0.35)})
	var mi := MeshInstance3D.new(); mi.name = "Volcan"; mi.mesh = g.maillage(m); mi.position = Vector3(-70, 0, -790); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(mi); mi.owner = racine
	var q := QuadMesh.new(); q.size = Vector2(760, 620); var mp := mat("panache", {"bruit": load("res://assets/bruit.png")}); mp.render_priority = -2; q.material = mp
	var pa := MeshInstance3D.new(); pa.name = "Panache"; pa.mesh = q; pa.position = Vector3(-70, 388.0 + 306.0, -800); pa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(pa); pa.owner = racine

## Portes de lumiere du mode Extreme [centre, rayon] : le decor s'ecarte d'elles.
func anneaux() -> Array:
	var out := []
	if not monde.ends_with("_x"): return out
	var co := Course.new(); co.preparer(R, Biomes.genre(monde), Color.WHITE)
	for p in co.portes: var c: Vector3 = p.n.position; out.append(Vector4(c.x, c.y, c.z, p.r))
	co.free(); return out

## Orgues de basalte : colonnes a six pans, serrees, qui montent en marches vers la falaise.
func orgues() -> void:
	if not b.has("orgues"): return
	var g := Geo.new(); var o := g.p(Vector3(0, 1, 0), Vector3.UP, Vector2.ZERO, Color(0.05, 0, 0.6, 1.0))
	for q in 6:
		var a0 := TAU * q / 6; var a1 := TAU * (q + 1) / 6; var p0 := Vector3(cos(a0), 0, sin(a0)); var p1 := Vector3(cos(a1), 0, sin(a1)); var nn := (p0 + p1).normalized(); var cl := Color(0, 0, 0.35 + 0.3 * (q % 2), 1.0); var cb := Color(0, 0, 0.35, 0.35)
		g.tri(o, g.p(p0 + Vector3.UP, Vector3.UP, Vector2.ZERO, Color(0.05, 0, 0.6, 1.0)), g.p(p1 + Vector3.UP, Vector3.UP, Vector2.ZERO, Color(0.05, 0, 0.6, 1.0)))
		g.quad(g.p(p0, nn, Vector2.ZERO, cb), g.p(p1, nn, Vector2.ZERO, cb), g.p(p1 + Vector3.UP, nn, Vector2.ZERO, cl), g.p(p0 + Vector3.UP, nn, Vector2.ZERO, cl))
	var portes := anneaux(); var mesh := g.maillage(); var br := FastNoiseLite.new(); br.seed = b.graine + 8; br.frequency = 0.028; var idx := 0; var s0 := 0.0
	while s0 < R.longueur + 20.0:
		var T := []; var C := []
		for cote in [-1.0, 1.0]:
			for i in 42:
				var s := s0 + i * 1.19
				if R.gorge(s) < 0.45: continue
				var masque := br.get_noise_2d(s, cote * 300.0)
				if masque < -0.04: continue
				var libre := true
				for q in coulees: if q[1] == cote and absf(q[0] - s) < 3.6: libre = false
				if not libre: continue
				var rec := 0.0   # une anse autour de chaque porte de lumiere
				for p in portes: rec = maxf(rec, (R.ecart(p.x, -p.z) * cote + p.w - R.demi_largeur(-p.z) + 0.55) * smoothstep(4.6, 1.8, absf(s + p.z)))
				for r in 6:
					var t := 0.45 + r * 1.06 + rec; var q := pt(s + 0.6 * (r % 2), cote, t); var eau_ := R.eau_y(s)
					var ht := (0.9 + r * (1.5 + 2.4 * masque) + 1.3 * br.get_noise_2d(s * 9.0 + 70.0, r * 40.0 + cote * 90.0) * (1.0 + r * 0.45) + rng.randf() * 0.35) * smoothstep(-0.04, 0.16, masque)
					var haut := maxf(q.y, eau_) + ht; var bas := minf(q.y, eau_) - 1.0
					if ht < 0.12: continue
					T.append(Transform3D(Basis(Vector3.UP, 0.13).scaled(Vector3(0.70, haut - bas, 0.70)), Vector3(q.x, bas, q.z))); C.append(Color(1.0, au_soleil(q.x, s, lerpf(eau_, haut, 0.25)), au_soleil(q.x, s, haut), 1.0))   # Quest : soleil recu en bas et en haut
		# melange : le Quest n'en garde qu'une partie sans laisser de trou
		multi(mesh, T, C, "Orgues%d" % idx, m_sol, 0, 170); idx += 1; s0 += 50.0

## Cheminees de fee : colonnes de gres coiffees d'une pierre.
func piliers() -> void:
	if not b.has("piliers"): return
	var formes_ := []
	for f in 3:
		var br := FastNoiseLite.new(); br.seed = b.graine + f * 5; br.frequency = 0.35; br.fractal_octaves = 3; var pr := []
		for k in 23:
			var h := k / 22.0; var r := lerpf(0.20, 0.095, smoothstep(0.0, 0.72, h)) * (1.0 + 0.16 * sin(h * 26.0 + f * 2.0))
			if h > 0.80: r = [0.19, 0.165, 0.21][f] * sqrt(maxf(1.0 - pow((h - 0.895) / 0.108, 2.0), 0.0)) + 0.012
			pr.append([r, h, Color(0.25 if h > 0.97 else 0.0, 0, 0.5, lerpf(0.55, 1.0, smoothstep(0.0, 0.25, h)) * (0.75 if h > 0.72 and h < 0.82 else 1.0))])
		var g := Plantes.tour(pr, 16)
		for k in g.v.size(): var q := g.v[k]; var e := 1.0 + 0.55 * br.get_noise_3d(q.x * 14.0, q.y * 9.0, q.z * 14.0); g.v[k] = Vector3(q.x * e, q.y, q.z * e)
		g.normales()
		if g.n[17 * 8].dot(Vector3(g.v[17 * 8].x, 0, g.v[17 * 8].z)) < 0.0:
			for k in g.n.size(): g.n[k] = -g.n[k]
			for k in range(0, g.i.size(), 3): var z := g.i[k]; g.i[k] = g.i[k + 1]; g.i[k + 1] = z
		formes_.append(g.maillage())
	var T := [[], [], []]; var C := [[], [], []]; var poses := 0; var essais := 0
	while poses < int(b.piliers) and essais < 600:
		essais += 1; var s := rng.randf_range(20.0, R.longueur - 20.0); var cote := -1.0 if rng.randf() < 0.5 else 1.0; var t := rng.randf_range(2.6, 15.0)
		if R.gorge(s) > 0.25: continue
		var q := pt(s, cote, t)
		if not pente_ok(q, 0.8): continue
		for a in 1 + rng.randi() % 3:
			var p := pt(s + a * rng.randf_range(2.4, 4.2), cote, t + a * rng.randf_range(-0.8, 2.4)); var h := rng.randf_range(8.0, 19.0) * (1.0 if a == 0 else 0.7); var f := rng.randi() % 3
			T[f].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(h * 0.85, h, h * 0.85)), p - Vector3(0, 0.5, 0))); C[f].append(Color.WHITE)
		poses += 1
	for f in 3: multi(formes_[f], T[f], C[f], "Piliers%d" % f, m_sol)

## Plaques de glace echouees : un bord dans l'eau, le reste couche sur la pente de la rive. Rien dans le passage du canoe.
func glacons() -> void:
	if not b.has("glacons"): return
	var ms := []; var bords := []
	for f in 3:
		var g := Geo.new(); var n := 9; var o := g.p(Vector3(0, 0.13, 0), Vector3.UP, Vector2.ZERO, Color(1.0, 0, 0.9, 1.0)); var h := []; var r2 := RandomNumberGenerator.new(); r2.seed = f + 3
		for k in n: h.append(r2.randf_range(0.68, 1.12))
		for k in n:
			var a0 := TAU * k / n; var a1 := TAU * (k + 1) / n; var p0: Vector3 = Vector3(cos(a0), 0, sin(a0)) * float(h[k]); var p1: Vector3 = Vector3(cos(a1), 0, sin(a1)) * float(h[(k + 1) % n]); var y := Vector3(0, 0.12, 0); var nn := (p0 + p1).normalized(); var cl := Color(0.0, 0, 0.8, 1.0)
			g.tri(o, g.p(p0 * 0.94 + y, Vector3.UP, Vector2.ZERO, Color(1.0, 0, 0.8, 1.0)), g.p(p1 * 0.94 + y, Vector3.UP, Vector2.ZERO, Color(1.0, 0, 0.8, 1.0)))
			g.quad(g.p(p0 - y * 1.6, nn, Vector2.ZERO, cl), g.p(p1 - y * 1.6, nn, Vector2.ZERO, cl), g.p(p1 * 0.94 + y, nn, Vector2.ZERO, cl), g.p(p0 * 0.94 + y, nn, Vector2.ZERO, cl))
		ms.append(g.maillage()); bords.append(g.v)
	var par := {}; var essais := 0; var poses := 0
	while poses < int(b.glacons) and essais < 4000:
		essais += 1; var s := rng.randf_range(4.0, R.longueur - 6.0)
		if R.remous(s) > 0.05 or absf(R.eau_y(s + 6.0) - R.eau_y(s - 6.0)) > 0.4: continue
		var cote := -1.0 if rng.randf() < 0.5 else 1.0; var e := pow(rng.randf(), 1.6) * 1.25 + 0.35; var y := R.eau_y(s); var c := int(s / 60.0) * 3 + poses % 3
		if R.tunnel(s) > 0.02: e = minf(e, 0.85)   # la voute est tout pres
		var tg := R.tangente(s); var lat := tg.cross(Vector3.UP).normalized() * cote; var pente := clampf((pt(s, cote, e * 1.5).y - y) / (e * 1.5), 0.0, 1.2)
		if pente > 0.62 or pt(s, cote, e * 2.0).y - y > e * 1.24 + 0.5: continue   # la paroi tombe droit dans l'eau
		var bs := (Basis(tg, -cote * (atan(pente) + rng.randf_range(-0.05, 0.10))) * Basis(Vector3.UP, rng.randf() * TAU)).scaled_local(Vector3(e, rng.randf_range(0.8, 1.6), e * rng.randf_range(0.7, 1.1)))
		var tc := avance(bords[c % 3], bs, -lat, 99.0) - rng.randf_range(0.02, 0.24); var q := pt(s, cote, tc); q.y = y + pente * tc + 0.04
		if not par.has(c): par[c] = [[], []]
		par[c][0].append(Transform3D(bs, q)); par[c][1].append(Color.WHITE); poses += 1
	for c in par: multi(ms[c % 3], par[c][0], par[c][1], "Glacons%d" % c, m_sol, 0, 110, false)

## Tunnels : une voute au-dessus de l'eau, un toit de roche et deux bouches dechiquetees.
func tunnels() -> void:
	if R.tunnels.is_empty(): return
	var vo: Array = b.voute; var mv := mat("voute", {"bruit": load("res://assets/bruit.png"), "sombre": vo[0], "clair": vo[1], "veine": vo[2], "force": vo[3]})
	var br := FastNoiseLite.new(); br.seed = b.graine + 6; br.frequency = 0.11; br.fractal_octaves = 4; var idx := 0
	for tn in R.tunnels:
		var a: float = tn[0]; var z: float = tn[1]; var H: float = tn[2]; var nq := 46; var ns := int((z - a) / 1.1)
		var g := Geo.new(); var toit := Geo.new()
		var anneau := func(sj: float, q: int, ep: float) -> Vector3:
			var an := lerpf(-0.16, PI + 0.16, float(q) / nq); var w := R.demi_largeur(sj) + 1.9; var c := Vector3(R.cx(sj), R.eau_y(sj), -sj); var lat := R.tangente(sj).cross(Vector3.UP).normalized()
			var d := lat * cos(an) + Vector3.UP * sin(an); var p := c + lat * cos(an) * w + Vector3.UP * sin(an) * H; var bb := br.get_noise_3dv(p * (1.0 if ep < 0.5 else 0.6))
			return p + d * (bb * 2.4 if ep < 0.5 else ep * (0.80 + 0.35 * absf(cos(an))) + bb * 2.6)
		# les bouches ne sont pas droites : elles avancent et reculent selon l'angle
		var bouche := func(q: int, sens: float) -> float: return br.get_noise_2d(q * 1.1 + sens * 50.0, sens * 90.0) * 6.0
		for j in ns + 1:
			var f := float(j) / ns
			for q in nq + 1:
				var sj: float = lerpf(a + bouche.call(q, 1.0), z + bouche.call(q, 2.0), f); var p: Vector3 = anneau.call(sj, q, 0.0); var an := lerpf(-0.16, PI + 0.16, float(q) / nq); var prof := minf(sj - a, z - sj)
				g.p(p, Vector3.UP, Vector2(q * 0.95, sj), Color(1.0 - smoothstep(-3.0, 20.0, prof), clampf(1.0 - sin(an) * 0.85, 0, 1), 0.5, 1.0))
				var t: Vector3 = anneau.call(sj, q, 7.5); toit.p(t, Vector3.UP, Vector2.ZERO, Color(0.9, 0, 0.5, 0.9))
		for j in ns:
			for q in nq: var i := j * (nq + 1) + q; g.quad(i, i + 1, i + nq + 2, i + nq + 1); toit.quad(i, i + 1, i + nq + 2, i + nq + 1)
		g.normales()
		for k in g.n.size(): # relief : la face tournee vers la bouche la plus proche est plus claire
			var sk := -g.v[k].z; var vers := R.tangente(sk) * (1.0 if sk > (a + z) * 0.5 else -1.0); g.c[k].b = clampf(0.5 + 0.9 * absf(g.n[k].dot(vers)) * signf(g.n[k].dot(vers)) + 0.18 * g.n[k].y, 0.0, 1.0)
		toit.normales()
		if toit.n[(ns / 2) * (nq + 1) + nq / 2].y < 0.0:
			for k in toit.n.size(): toit.n[k] = -toit.n[k]
			for k in range(0, toit.i.size(), 3): var u := toit.i[k]; toit.i[k] = toit.i[k + 1]; toit.i[k + 1] = u
		for k in toit.v.size(): toit.c[k] = Color(smoothstep(0.35, 0.8, toit.n[k].y), 0, 0.5, clampf(lumiere(toit.v[k].x, -toit.v[k].z, toit.v[k].y + 9.0) + 0.1, 0.4, 1.0))
		# bouches : le bourrelet de roche entre la voute et le toit
		for sens in [1.0, 2.0]:
			var gb := Geo.new(); var nr := 6; var s0: float = a if sens < 1.5 else z; var dehors := -1.0 if sens < 1.5 else 1.0
			for r in nr + 1:
				var f := float(r) / nr
				for q in nq + 1:
					var sj: float = s0 + bouche.call(q, sens); var p0: Vector3 = anneau.call(sj, q, 0.0); var p1: Vector3 = anneau.call(sj, q, 7.5); var p := p0.lerp(p1, f)
					p += R.tangente(sj) * dehors * (sin(f * PI) * 1.7 + br.get_noise_3dv(p * 2.2) * 1.8 * sin(f * PI)); gb.p(p, Vector3.UP, Vector2.ZERO, Color(0, 0, 0.5, lerpf(0.45, 1.0, f)))
			for r in nr:
				for q in nq: var i := r * (nq + 1) + q; gb.quad(i, i + 1, i + nq + 2, i + nq + 1)
			gb.normales()
			if gb.n[3 * (nq + 1) + nq / 2].dot(R.tangente(s0)) * dehors < 0.0:
				for k in gb.n.size(): gb.n[k] = -gb.n[k]
				for k in range(0, gb.i.size(), 3): var u := gb.i[k]; gb.i[k] = gb.i[k + 1]; gb.i[k + 1] = u
			var mb := MeshInstance3D.new(); mb.mesh = gb.maillage(m_sol); ajoute(mb, "Bouche%d_%d" % [idx, int(sens)])
		var mi := MeshInstance3D.new(); mi.mesh = g.maillage(mv); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ajoute(mi, "Voute%d" % idx)
		var mt := MeshInstance3D.new(); mt.mesh = toit.maillage(m_sol); mt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED; ajoute(mt, "Toit%d" % idx); idx += 1

## Halo de couleur pose sur la roche autour d'une source de lumiere (aussi visible sur Quest, sans lampe).
func eclairer(p: Vector3, c: Vector3, r: float) -> void:
	for k in range(int(floor((-p.z - r) / 12.0)), int(floor((-p.z + r) / 12.0)) + 1):
		if not lueurs.has(k): lueurs[k] = []
		lueurs[k].append([p, c, r])

func halo(q: Vector3) -> Vector3:
	var h := Vector3.ZERO
	for e in lueurs.get(int(floor(-q.z / 12.0)), []):
		var d: float = q.distance_to(e[0]) / float(e[2])
		if d < 1.0: h += (e[1] as Vector3) * (1.0 - d) * (1.0 - d)
	return h.limit_length(3.5)

## Grands cristaux au bord de l'eau, qui colorent la roche autour d'eux. b.gemmes = [ecart moyen, taille min, taille max, force du halo]
func gemmes() -> void:
	if b.has("laves"): lueurs[-1000] = []   # les coulees de lave eclairent aussi
	if not b.has("gemmes"): return
	var gm: Array = b.gemmes; var r2 := RandomNumberGenerator.new(); r2.seed = b.graine + 31; joyaux = [Plantes.cristal(r2), []]; var cc: Array = b.get("cristaux_c", [Color(0.20, 0.85, 1.0), Color(0.68, 0.36, 1.0), Color(1.0, 0.36, 0.78), Color(0.30, 1.0, 0.72)])
	var s := 10.0; var k := 0
	while s < R.longueur - 4.0:
		var cote := -1.0 if k % 2 == 0 else 1.0; var libre := true
		for c in R.chutes: if s > c[0] - 3.0 and s < c[0] + c[2] + 2.0: libre = false
		if libre:
			var ds := abri(s, cote, 1.6, 7.0) - s; var col: Color = cc[r2.randi() % cc.size()]; var cl := col.srgb_to_linear(); col.a = 0.0; var n := 2 + r2.randi() % 3; var t0 := r2.randf_range(0.5, 2.2)
			for a in n:
				var e := lerpf(gm[1], gm[2], pow(r2.randf(), 1.3)) * (1.0 if a == 0 else 0.62); var s1 := s + ds + r2.randfn() * 1.3 * (1 if a else 0); var t := t0 + r2.randfn() * 0.8 * (1 if a else 0); var q := pied(s1, cote, t); var lat := R.tangente(s).cross(Vector3.UP).normalized() * cote
				var pen := r2.randf_range(-0.10, 0.42) * -cote; joyaux[1].append([s1, cote, t, e, pen, r2.randf() * TAU, col, s + ds])
				if a == 0: eclairer(q + Vector3.UP * e * 0.45 - lat * 0.6, Vector3(cl.r, cl.g, cl.b) * float(gm[3]), 4.5 + e * 1.15)
		s += float(gm[0]) * r2.randf_range(0.7, 1.3); k += 1

## Une fois les chutes connues : chaque cristal se range a cote d'elles et penche ses pointes le long de la rive, pas au-dessus du passage.
func poser_gemmes() -> void:
	if joyaux.is_empty(): return
	var po := pointes_de(joyaux[0]); var T := []; var C := []; var c := -99.0; var ds := 0.0; var ft := 1.0
	for x: Array in joyaux[1]:
		var cote: float = x[1]; var e: float = x[3]
		if x[7] != c: c = x[7]; ft = 1.0; ds = 0.0 if degage(c, cote, 1.6) == c else abri(c, cote, 1.6, 16.0) - c   # toute la touffe quitte la chute
		var s := abri(x[0] + ds, cote, 0.35 * e + 0.3, 1.5); var q := pied(s, cote, x[2]); var tg := R.tangente(s); var lat := tg.cross(Vector3.UP).normalized() * cote
		var bs := Basis(); var av := 99.0; var haut := R.eau_y(s) + 2.7 - q.y; var r := largeur_rive(s, cote)
		for k in 36: # douze orientations, puis de moins en moins penche
			var bk := (Basis(tg, float(x[4]) * (1.0 - 0.5 * (k / 12))) * Basis(Vector3.UP, float(x[5]) + k * TAU / 12.0)).scaled_local(Vector3(e, e, e)); var d := avance(po, bk, -lat, haut)
			if d < av - 0.05: av = d; bs = bk
			if av < 0.5 * r: break   # sur une rive large il garde l'allure tiree au sort
		var f := minf(clampf((r + 0.1) / (av + 0.08 * e), 0.4, 1.0), ft); ft = f; av *= f; e *= f; bs = bs.scaled(Vector3(f, f, f))   # trop gros pour cette rive : toute la touffe rapetisse, plutot qu'avalee par la roche
		var bord := passage(s, cote); var d0 := absf(R.ecart(q.x, s)) - R.demi_largeur(s)
		q += lat * (clampf(d0 + 0.35, bord + av, bord + maxf(av, r - 0.1 * e)) - d0) - Vector3(0, e * 0.16, 0)
		for k in 3: # la rive n'est pas droite : mesure exacte le long de chaque arete
			var trop := 0.0
			for i in (po.size() - 1) * 12:
				var w := q + bs * po[i / 12].lerp(po[i / 12 + 1], (i % 12) / 12.0); var dw := absf(R.ecart(w.x, -w.z)) - R.demi_largeur(-w.z)
				if dw < 0.7 and w.y < R.eau_y(-w.z) + 2.7: trop = maxf(trop, passage(-w.z, cote) - dw)
			q += lat * minf(trop, 0.8)
		T.append(Transform3D(bs, q)); C.append(x[6])
	paquets(joyaux[0], T, C, "Gemmes", 220)

## Arcs-en-ciel au pied des chutes. b.arcs = [[s, rayon], ...]
func arcs() -> void:
	var n := 0
	for e in b.get("arcs", []):
		var s: float = e[0]; var r: float = e[1]; var g := Geo.new(); var lat := R.tangente(s).cross(Vector3.UP).normalized()
		for k in 49:
			var an := lerpf(-0.05, PI + 0.05, k / 48.0); var d := lat * cos(an) + Vector3.UP * sin(an)
			for q in 2: g.p(d * r * (0.86 + 0.14 * q), Vector3.BACK, Vector2(k / 48.0, q), Color.WHITE)
			if k > 0: var i := k * 2; g.quad(i - 2, i - 1, i + 1, i)
		var m := mat("arc"); m.render_priority = 3; var mi := MeshInstance3D.new(); mi.mesh = g.maillage(m); mi.position = Vector3(R.cx(s), R.eau_y(s) + 0.6, -s); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ajoute(mi, "Arc%d" % n); n += 1

## Coupe exacte du terrain dessine a la distance s : de la berge vers le large.
func coupe(s: float, cote: float) -> PackedVector3Array:
	var L: Array = trame[0]; var P: PackedVector3Array = trame[1]; var nc: int = trame[2]; var j := clampi(L.bsearch(s) - 1, 0, L.size() - 2); var v := clampf((s - L[j]) / (L[j + 1] - L[j]), 0.0, 1.0)
	var out := PackedVector3Array(); var pas := 1 if cote > 0.0 else -1; var i := (nc - 7) / 2 + (6 if cote > 0.0 else 0); var a := j * nc
	for k in 13:
		out.append(P[a + i].lerp(P[a + nc + i], v)); var g := mini(i, i + pas); out.append(P[a + g].lerp(P[a + nc + g + 1], v)); i += pas
	return out

## Premier point de la coupe a la hauteur y, vu de la riviere. Vector3.INF si la paroi ne monte pas jusque-la.
func paroi(c: PackedVector3Array, y: float) -> Vector3:
	for k in c.size() - 1: if c[k].y <= y and c[k + 1].y > y: return c[k].lerp(c[k + 1], (y - c[k].y) / (c[k + 1].y - c[k].y))
	return Vector3.INF

## Hauteur du bord de la premiere falaise : la ou la pente se couche.
func levre(c: PackedVector3Array) -> float:
	for k in range(1, c.size() - 1):
		var d := c[k + 1] - c[k]; if c[k].y > c[0].y + 4.0 and d.y < 0.9 * Vector2(d.x, d.z).length(): return c[k].y
	return c[-1].y

## Ou tombent les rideaux de feuillage : [abondance 0..1, haut, bas, eau, bord de la falaise, ombre 0..1], hauteurs au-dessus de l'eau. La paroi sombre en recoit davantage.
func rideau(s: float, cote: float) -> Array:
	if R.gorge(s) < 0.35 or R.tunnel(s - 8.0) > 0.02 or R.tunnel(s + 8.0) > 0.02: return []
	var c := coupe(s, cote); var ye := maxf(R.eau_y(s - 3.0), R.eau_y(s + 3.0)); var bord := levre(c) - ye
	if bord < 3.8: return []
	var m := paroi(c, ye + minf(bord * 0.5, 8.0))
	if m == Vector3.INF: return []
	var ombre := 1.0 - lumiere(m.x, s, m.y); var luxe := smoothstep(-0.12, 0.40, voiles.get_noise_2d(s, cote * 400.0) + 0.27 * ombre)
	for a in b.arches: luxe *= smoothstep(6.0, 10.0, absf(s - a))
	var haut := minf(bord, 15.0 + 22.0 * voiles.get_noise_2d(s * 2.6 + 900.0, cote * 400.0))
	return [luxe, haut, maxf(haut - (2.0 + 15.0 * luxe) * (0.75 + 0.9 * voiles.get_noise_2d(s * 11.0, cote * 400.0 + 70.0)), 3.0), ye, bord, ombre]

## Lumiere que la paroi au soleil (ou sous la lune) renvoie sur celle d'en face : la gorge a l'ombre se colore au lieu d'etre noire.
func reflet(s: float, cote: float) -> Vector3:
	var g := smoothstep(0.2, 0.6, R.gorge(s)) * (1.0 - R.tunnel(s)) if b.has("murs") and b.murs.has("reflet") else 0.0; var f := 0.0
	for ds: float in [-18.0, -9.0, 0.0, 9.0, 18.0] if g > 0.0 else []:
		var m := paroi(coupe(s + ds, -cote), R.eau_y(s + ds) + 9.0)
		if m != Vector3.INF: f += maxf(soleil.dot(R.tangente(s + ds).cross(Vector3.UP).normalized() * cote), 0.0) * lumiere(m.x, s + ds, m.y) * 0.3
	return b.murs.reflet * (0.3 + 0.7 * minf(f, 1.0)) * g if g > 0.0 else Vector3.ZERO

## Jardins suspendus : des rideaux de feuillage tombent du bord des falaises, avec des fougeres dans les fissures et des grappes de fleurs.
## b.murs = {feuilles, fougeres, fleurs : gammes de couleurs ; mousse : teinte donnee a la roche ; reflet : lumiere renvoyee par la paroi d'en face ; lueurs : [feuilles, fleurs] ; dense, fleuri : quantites ; glace : stalactites au lieu des feuilles}
func murs() -> void:
	if not b.has("murs"): return
	var j: Dictionary = b.murs; rng = RandomNumberGenerator.new(); rng.seed = b.graine + 11
	var atlas := {"atlas": load("res://assets/feuillage.png"), "jour": 0.40 if b.get("nuit", false) else 1.0, "givre": b.get("givre", 0.0)}
	var mf := mat("feuillage", atlas); mf.set_shader_parameter("lueur", j.lueurs[0]); var mg := mat("feuillage", atlas); mg.set_shader_parameter("lueur", j.lueurs[1])
	var gel: bool = j.get("glace", false)
	var especes := [Plantes.stalactites(rng) if gel else Plantes.lierre(rng), Plantes.fougere(rng), Plantes.grappe(rng)]; var portes := anneaux(); var lots := {}
	for cote: float in [-1.0, 1.0]:
		var s := 6.0
		while s < R.longueur - 6.0:
			s += 1.35
			var r := rideau(s, cote)
			if r.is_empty(): continue
			var luxe: float = r[0]; var y: float = r[1]; var ton := voiles.get_noise_2d(s * 2.6 + 900.0, cote * 400.0); var brin := voiles.get_noise_2d(s * 11.0, cote * 400.0 + 70.0)
			while luxe > 0.10 and y > r[2]:
				var f: float = (r[1] - y) / maxf(r[1] - r[2], 1.0)
				if rng.randf() < smoothstep(0.05, 0.40, luxe) * (1.05 - 0.40 * f) * float(j.dense):
					var s1 := s + rng.randf_range(-0.5, 0.5); var h := y + rng.randf_range(-0.4, 0.4); var e := rng.randf_range(0.85, 1.15) * lerpf(0.75, 1.35, luxe)
					if pousse(lots, especes[0], 0, s1, cote, r[3] + h, e, j.feuilles, 0.6 + ton * 1.1 - 0.45 * f, portes) and rng.randf() < float(j.fleuri) * smoothstep(-0.25, 0.15, brin + ton): pousse(lots, especes[2], 2, s1 + rng.randf_range(-0.5, 0.5), cote, r[3] + h - 0.2, e, j.fleurs, 0.5 + brin, portes)
				y -= 1.7
			if not gel and rng.randf() < (0.07 + 0.17 * float(r[5])) * float(j.dense):   # une fissure en biais : grosses touffes serrees au milieu, petites aux deux bouts
				var h0 := rng.randf_range(2.8, minf(r[4], 15.0)); var pente := rng.randf_range(0.3, 1.0) * (1.0 if rng.randf() < 0.5 else -1.0); var n := 4 + rng.randi() % 5
				for k in n:
					var c := 2.0 * (k + 0.5 + rng.randf_range(-0.4, 0.4)) / n - 1.0; var u := 0.24 * n * signf(c) * pow(absf(c), 1.3); var q := 1 if rng.randf() < 0.75 else 0
					pousse(lots, especes[q], q, s + u, cote, r[3] + h0 + u * pente + rng.randf_range(-0.12, 0.12), lerpf(0.95, 0.38, absf(c)) * rng.randf_range(0.85, 1.15) * (0.7 + 0.3 * q), j.fougeres, 0.5 + brin, portes)
	for c in lots: multi(especes[c % 10], lots[c][0], lots[c][1], "Lianes%d" % c, m_lum if gel else (mg if c % 10 == 2 else mf), 0, 190, false)

## Accroche une plante a la paroi dessinee, si la place est libre. e = taille, ton = 0..1 dans la gamme de couleurs.
func pousse(lots: Dictionary, mesh: Mesh, k: int, s: float, cote: float, y: float, e: float, gamme: Array, ton: float, portes: Array) -> bool:
	for q in coulees: if q[1] == cote and absf(s - q[0]) < q[2] * 0.6 + 1.6 * e: return false
	var g := coupe(s - 0.8 * e, cote); var m := coupe(s, cote); var d := coupe(s + 0.8 * e, cote); var p := paroi(m, y)
	var pg := paroi(g, y); var pd := paroi(d, y); var ph := paroi(m, y + 0.8 * e); var pb := paroi(m, y - 0.8 * e)
	if p == Vector3.INF or pg == Vector3.INF or pd == Vector3.INF or pb == Vector3.INF: return false
	if ph == Vector3.INF: ph = p * 2.0 - pb
	var x := (pd - pg).normalized() * -cote; var z := x.cross(ph - pb).normalized(); var bs := Basis(x, z.cross(x), z)
	if z.y > 0.75: return false
	var o := (p * 2.0 + pg + pd + ph + pb) / 6.0; var eau := maxf(R.eau_y(s - 3.0), R.eau_y(s + 3.0))
	if o.distance_to(p) > 0.30: return false   # angle de la paroi : la plante flotterait
	for a in b.arches: if y < eau + 21.0 and absf(s - a) < 20.0 and absf((o - Vector3(R.cx(a), 0, -a)).dot(R.tangente(a))) < 7.0 + 1.4 * e: return false   # le pied de l'arche
	if o.y + mesh.get_aabb().position.y * e < eau + 2.8 and absf(R.ecart(o.x, s)) - R.demi_largeur(s) - 0.7 * e < 1.3: return false   # jamais a portee de tete
	for r: Vector4 in portes: if Vector3(r.x, r.y, r.z).distance_to(o) < r.w + 1.6 * e: return false
	var c := int(s / 40.0) * 10 + 100 + k; if not lots.has(c): lots[c] = [[], []]
	var u := clampf(ton + rng.randf_range(-0.14, 0.14), 0.0, 0.999) * (gamme.size() - 1); var col: Color = (gamme[int(u)] as Color).lerp(gamme[int(u) + 1], u - int(u)); col = teinte(col, 0.10)
	var l := sqrt(lerpf(0.42, 1.0, lumiere(o.x, -o.z, o.y))) if k < 2 else 1.0
	lots[c][0].append(Transform3D((bs * Basis(Vector3(0, 0, 1), rng.randf_range(-0.22, 0.22))).scaled_local(Vector3(e, e, e)), o)); lots[c][1].append(Color(col.r * l, col.g * l, col.b * l, 0.0 if b.murs.get("glace", false) else 1.0)); return true   # 0 : la glace ne flotte pas
