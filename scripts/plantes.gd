class_name Plantes extends RefCounted
## Arbres, rochers, champignons, cristaux, lanternes : tout est genere.

static func feuillu(rng: RandomNumberGenerator, loin: bool) -> ArrayMesh:
	var g := Geo.new()
	var h := rng.randf_range(4.6, 6.4)
	var dx := rng.randf_range(-0.9, 0.9); var dz := rng.randf_range(-0.9, 0.9)
	var pts := []; var ray := []
	for k in 6:
		var t := k / 5.0
		pts.append(Vector3(dx * t * t + sin(t * 4.0) * 0.22, h * t - 0.4, dz * t * t)); ray.append(lerpf(0.36, 0.10, t) * (1.45 if k == 0 else 1.0))
	g.tube(pts, ray, 4 if loin else 7, Color(0.8, 0.5, 0, 0))
	var amas := [[pts[5] + Vector3(0, 0.7, 0), 1.9]]
	var nb := 6
	for k in nb:
		var a := TAU * k / nb + rng.randf_range(-0.35, 0.35)
		var r := rng.randf_range(1.5, 2.5)
		var c: Vector3 = pts[4] + Vector3(cos(a) * r, rng.randf_range(-0.9, 1.0), sin(a) * r)
		amas.append([c, rng.randf_range(1.15, 1.75)])
		if not loin: g.tube([pts[3], pts[3].lerp(c, 0.55) + Vector3(0, -0.25, 0), c], [0.13, 0.08, 0.03], 4, Color(0.65, 0.5, 0, 0.1))
	var ctr: Vector3 = pts[4] + Vector3(0, -0.4, 0)
	for m in amas:
		var c: Vector3 = m[0]; var R: float = m[1]
		var cartes := 4 if loin else 19
		for k in cartes:
			var y := 1.0 - 2.0 * (k + 0.5) / cartes
			var a := k * 2.39996 + rng.randf()
			var d := Vector3(cos(a) * sqrt(1 - y * y), y, sin(a) * sqrt(1 - y * y))
			var pos := c + d * R * (0.40 if loin else 0.68) * Vector3(1, 0.75, 1)
			var nor := ((pos - ctr).normalized() + d * 0.55 + Vector3(0, 0.25, 0)).normalized()
			var ax := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
			var face := (d * 0.7 + ax * 0.75).normalized()
			var dr := face.cross(Vector3(0.1, 1, 0.2)).normalized(); var up := dr.cross(face)
			var sz := R * (rng.randf_range(0.95, 1.2) if loin else rng.randf_range(0.52, 0.74))
			var lum := clampf(0.50 + 0.30 * d.y + 0.16 * (pos.y - ctr.y) / 2.0 + 0.10 * (pos - ctr).length() / 3.0, 0.12, 1.0)
			var q := rng.randf()
			g.carte(pos, dr * sz, up * sz, nor, Vector2(0, 0), Color(minf(lum + 0.1, 1), q, 1, 1), Color(maxf(lum - 0.1, 0), q, 1, 1))
	return g.maillage()

static func sapin(rng: RandomNumberGenerator, loin: bool) -> ArrayMesh:
	var g := Geo.new()
	var h := rng.randf_range(8.0, 11.0)
	g.tube([Vector3(0, -0.4, 0), Vector3(0.05, h * 0.5, 0), Vector3(0, h * 0.97, 0)], [0.30, 0.16, 0.03], 4 if loin else 6, Color(0.7, 0.4, 0, 0))
	var et := 7 if loin else 13
	for k in et:
		var t := float(k) / (et - 1)
		var y := lerpf(h * 0.14, h * 0.95, t)
		var L := lerpf(2.7, 0.45, pow(t, 0.85)) * rng.randf_range(0.9, 1.1)
		var nb := 4 if loin else 7
		for q in nb:
			var a := TAU * (q + 0.5 * (k % 2)) / nb + rng.randf_range(-0.15, 0.15)
			var d := Vector3(cos(a), -0.38, sin(a)).normalized()
			var side := d.cross(Vector3.UP).normalized().rotated(d, rng.randf_range(-0.5, 0.5))
			var c := Vector3(0, y, 0) + d * L * 0.5
			var nor := (Vector3(cos(a), 0.55, sin(a))).normalized()
			var w := L * (0.62 if loin else 0.46)
			g.carte(c, side * w, -d * L * 0.5, nor, Vector2(1, 0), Color(0.25 + 0.2 * t, rng.randf() * 0.5, 1, 0.1), Color(0.75 + 0.25 * t, rng.randf() * 0.5, 1, 0.8))
	return g.maillage()

static func herbe() -> ArrayMesh:
	var g := Geo.new()
	for k in 3:
		var a := PI * k / 3.0
		var d := Vector3(cos(a), 0, sin(a))
		g.carte(Vector3(0, 0.30, 0), d * 0.42, Vector3(0, 0.34, 0), Vector3.UP, Vector2(0, 1), Color(1, 0.4, 1, 1), Color(0.35, 0.4, 1, 0))
	return g.maillage()

static func fleur(rng: RandomNumberGenerator) -> ArrayMesh:
	var g := Geo.new()
	for k in 5:
		var pos := Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.28, 0.55), rng.randf_range(-0.3, 0.3))
		var f := Vector3(rng.randf_range(-0.6, 0.6), 0.9, rng.randf_range(-0.6, 0.6)).normalized()
		var dr := f.cross(Vector3(0, 0.1, 1)).normalized(); var up := dr.cross(f)
		var s := rng.randf_range(0.07, 0.12)
		g.carte(pos, dr * s, up * s, Vector3.UP, Vector2(1, 1), Color(1, 0, 1, 0.6), Color(0.9, 0, 1, 0.6))
	return g.maillage()

## Plantes de paroi : x le long du mur, y vers le haut, z vers le vide.
## Coussin de feuilles bombe (il se voit aussi de biais, en longeant le mur), d'ou pendent des rameaux.
static func lierre(rng: RandomNumberGenerator) -> ArrayMesh:
	var g := Geo.new(); var coeur := RandomNumberGenerator.new(); coeur.seed = 7   # tirages a part : les plantes deja posees ne changent pas de place
	for k in 7:   # tournees vers la riviere : couchees vers le ciel ou de cote, elles ne montraient que leur tranche
		var a := TAU * k / 6.0 + rng.randf_range(-0.25, 0.25); var r := 0.0 if k == 6 else rng.randf_range(0.52, 0.80); var pos := Vector3(cos(a) * r, sin(a) * r, 0.40 - 0.31 * r + rng.randf_range(-0.04, 0.04))
		_feuilles(g, rng, pos, Vector3(cos(a) * r * 0.95, sin(a) * r * 0.20 + 0.04, 0.62), rng.randf_range(0.48, 0.64), 0.94 - 0.34 * r + 0.20 * sin(a) * r, 0.3)
	for p: Vector3 in [Vector3(-0.26, 0.14, 0.13), Vector3(0.30, -0.06, 0.13), Vector3(-0.10, -0.52, 0.24)]:   # le coeur sombre, contre la roche : sans lui la touffe dessine un fer a cheval
		_feuilles(g, coeur, p, Vector3(p.x * 1.2, 0.08, 0.9), 0.52 if p.y < -0.3 else 0.62, 0.74 if p.y < -0.3 else 0.54, 0.3)
	for k in 4:
		var x := lerpf(-0.80, 0.80, k / 3.0) + rng.randf_range(-0.16, 0.16); var y := rng.randf_range(-0.85, -0.35); var e := rng.randf_range(0.30, 0.42)
		for i in 3:
			_feuilles(g, rng, Vector3(x, y, 0.26 - 0.04 * i), Vector3(rng.randf_range(-0.9, 0.9), 0.1, 0.8), e, 0.66 + 0.12 * i, 0.45 + 0.27 * i)
			y -= e * 0.92; x += rng.randf_range(-0.07, 0.07); e *= 0.78   # chaque touffe recouvre la suivante : pas de boules isolees
	return g.maillage()

static func _feuilles(g: Geo, rng: RandomNumberGenerator, pos: Vector3, vers: Vector3, e: float, l: float, souple: float) -> void:
	var f := vers.normalized(); var dr := f.cross(Vector3(rng.randf_range(-0.6, 0.6), 1.0, 0.1)).normalized(); var q := rng.randf()
	g.carte(pos, dr * e, dr.cross(f) * e, (f + Vector3(0, 0.35, 0)).normalized(), Vector2(0, 0), Color(minf(l + 0.14, 1.0), q, 1, souple), Color(l - 0.24, q, 1, souple))

## Fougere des fissures : des palmes qui jaillissent du mur et retombent.
static func fougere(rng: RandomNumberGenerator) -> ArrayMesh:
	var g := Geo.new()
	for k in 8:
		var a := lerpf(-2.5, 2.5, k / 7.0) + rng.randf_range(-0.2, 0.2); var l := lerpf(1.05, 0.55, absf(a) / 2.5) * rng.randf_range(0.85, 1.15); var d := Vector3(sin(a), -cos(a), 0.0); var q := rng.randf() * 0.6
		var p1 := (d * 0.55 + Vector3(0, 0.40, 0.80)) * l * 0.42; var p2 := p1 + (d * 0.55 + Vector3(0, -0.55, 0.40)) * l * 0.40; var p3 := p2 + (d * 0.25 + Vector3(0, -1.0, -0.05)) * l * 0.30
		g.palme([Vector3(0, 0, -0.05), p1, p2, p3], Vector3(cos(a), sin(a), 0.25).normalized() * l * 0.20, Vector3(d.x * 0.5, 0.7, 0.6).normalized(), Vector2(1, 0), Color(0.30, q, 1, 0.0), Color(1.0, q, 1, 0.6))
	return g.maillage()

## Grappe de fleurs pendue, comme une glycine.
static func grappe(rng: RandomNumberGenerator) -> ArrayMesh:
	var g := Geo.new()
	for k in 13:
		var u := k / 12.0; var a := k * 2.4; var r := lerpf(0.30, 0.05, u) * rng.randf_range(0.7, 1.1); var f := Vector3(cos(a) * 0.8, rng.randf_range(-0.3, 0.4), 0.55 + sin(a) * 0.45).normalized()
		var dr := f.cross(Vector3(0.1, 1, 0)).normalized().rotated(f, rng.randf() * TAU); var e := lerpf(0.11, 0.055, u) * rng.randf_range(0.85, 1.15)
		g.carte(Vector3(cos(a) * r, 0.1 - u * 1.05, 0.46 + sin(a) * r * 0.7), dr * e, dr.cross(f) * e, Vector3(0, 0.5, 0.86), Vector2(1, 1), Color(1, 0, 1, 0.3 + 0.7 * u), Color(0.85, 0, 1, 0.3 + 0.7 * u))
	return g.maillage()

## Rideau de stalactites : la glace remplace les plantes la ou tout gele.
static func stalactites(rng: RandomNumberGenerator) -> ArrayMesh:
	var g := Geo.new()
	for k in 15:
		var x := lerpf(-1.05, 1.05, k / 14.0) + rng.randf_range(-0.09, 0.09); var l := rng.randf_range(0.5, 1.1) * (rng.randf_range(1.6, 2.5) if k % 4 == 2 else 1.0); var r := 0.045 + 0.030 * l
		var y := 0.60 - 0.60 * x * x + rng.randf_range(-0.16, 0.16); var z := rng.randf_range(0.03, 0.18); var bout := g.p(Vector3(x + rng.randf_range(-0.04, 0.04), y - l, z + 0.08), Vector3(0, -0.4, 0.9), Vector2.ZERO, Color(1, 1, 1, 1.0)); var prec := 0
		for q in 5:
			var a := TAU * (q + 0.5) / 4.0; var d := Vector3(cos(a), 0, sin(a)); var c := 0.72 + 0.20 * (q % 2); var i := g.p(Vector3(x, y, z - 0.13) + d * r, (d + Vector3(0, 0.1, 0)).normalized(), Vector2.ZERO, Color(c * 0.30, c * 0.62, c, 1.0))
			if q > 0: g.tri(prec, bout, i)
			prec = i
	return g.maillage()

static func rocher(graine: int, sub := 3) -> ArrayMesh:
	var g := Geo.icosphere(sub)
	var b := FastNoiseLite.new(); b.seed = graine; b.frequency = 0.55; b.fractal_octaves = 3
	var plans := []
	var r := RandomNumberGenerator.new(); r.seed = graine
	for k in 9: plans.append([Vector3(r.randfn(), r.randfn() * 0.7, r.randfn()).normalized(), r.randf_range(0.62, 0.92)])
	for k in g.v.size():
		var q := g.v[k]
		var pt := q * (1.0 + 0.45 * b.get_noise_3dv(q * 1.5))
		for pl in plans:
			var e: float = pt.dot(pl[0]) - pl[1]
			if e > 0.0: pt -= pl[0] * e * 0.88
		g.v[k] = pt * Vector3(1.0, 0.78, 1.0)
		g.c[k] = Color(0.75 * smoothstep(0.1, 0.6, pt.y), 0, 0.4, lerpf(0.45, 1.0, smoothstep(-0.5, 0.4, pt.y)))
	g.normales()
	return g.maillage()

static func tour(profil: Array, cotes: int) -> Geo:
	# profil : [rayon, y, couleur]
	var g := Geo.new()
	for k in profil.size():
		for q in cotes + 1:
			var a := TAU * q / cotes
			g.p(Vector3(cos(a) * profil[k][0], profil[k][1], sin(a) * profil[k][0]), Vector3.UP, Vector2(float(q) / cotes, float(k) / profil.size()), profil[k][2])
	for k in profil.size() - 1:
		for q in cotes:
			var a := k * (cotes + 1) + q
			g.quad(a, a + cotes + 1, a + cotes + 2, a + 1)
	g.normales()
	return g

static func champignon() -> ArrayMesh:
	var pied := Color(0.85, 0.9, 1.0, 0.12); var sous := Color(1, 1, 1, 1.0); var ch := Color(0.75, 0.75, 0.85, 0.22)
	return tour([[0.16, -0.15, pied], [0.10, 0.2, pied], [0.085, 0.55, pied], [0.10, 0.86, Color(1, 1, 1, 0.7)], [0.34, 0.80, sous], [0.60, 0.72, sous], [0.66, 0.74, Color(1, 1, 1, 0.7)], [0.60, 0.88, ch], [0.42, 1.04, ch], [0.20, 1.13, Color(0.9, 0.9, 1, 0.35)], [0.0, 1.16, Color(0.9, 0.9, 1, 0.35)]], 14).maillage()

static func cristal(rng: RandomNumberGenerator) -> ArrayMesh:
	var g := Geo.new()
	for k in 6:
		var d := (Vector3(rng.randf_range(-0.6, 0.6), 1, rng.randf_range(-0.6, 0.6)) if k > 0 else Vector3(0.05, 1, 0)).normalized()
		var L := (1.0 if k == 0 else rng.randf_range(0.35, 0.75)); var r := L * 0.13
		var a := d.cross(Vector3(0.3, 0, 1)).normalized(); var b := d.cross(a)
		for q in 6:
			var u0 := a * cos(TAU * q / 6) + b * sin(TAU * q / 6); var u1 := a * cos(TAU * (q + 1) / 6) + b * sin(TAU * (q + 1) / 6)
			var nor := (u0 + u1).normalized(); var t := 0.75 + 0.25 * (q % 2)
			var i0 := g.p(u0 * r - d * 0.15, nor, Vector2.ZERO, Color(t, t, t, 0.25)); var i1 := g.p(u1 * r - d * 0.15, nor, Vector2.ZERO, Color(t, t, t, 0.25))
			var i2 := g.p(u1 * r * 1.15 + d * L * 0.75, nor, Vector2.ZERO, Color(t, t, t, 0.7)); var i3 := g.p(u0 * r * 1.15 + d * L * 0.75, nor, Vector2.ZERO, Color(t, t, t, 0.7))
			g.quad(i0, i3, i2, i1)
			var top := g.p(d * L, (nor + d).normalized(), Vector2.ZERO, Color(1, 1, 1, 1.0))
			g.tri(i3, top, i2)
	return g.maillage()

static func lanterne() -> ArrayMesh:
	var f := Color(1, 1, 1, 1); var bo := Color(0.25, 0.14, 0.08, 0.0)
	return tour([[0.0, -0.02, bo], [0.12, 0.0, bo], [0.12, 0.04, bo], [0.15, 0.06, f], [0.20, 0.18, f], [0.20, 0.30, f], [0.15, 0.42, Color(1, 0.9, 0.85, 0.75)], [0.11, 0.44, bo], [0.11, 0.48, bo], [0.0, 0.49, bo]], 10).maillage()
