class_name Motifs extends RefCounted
## Decors peints et petites pieces communes aux bateaux. « pose » depose un sommet : pose.call(u, v, e, couleur), u et v en metres sur la surface, e au-dessus.

## Triangle et quadrilatere tournes du bon cote d'apres la normale du premier sommet.
static func tri(g: Geo, a: int, b: int, c: int) -> void:
	if (g.v[c] - g.v[a]).cross(g.v[b] - g.v[a]).dot(g.n[a]) >= 0.0: g.tri(a, b, c)
	else: g.tri(a, c, b)

static func face(g: Geo, a: int, b: int, c: int, d: int) -> void:
	if (g.v[c] - g.v[a]).cross(g.v[b] - g.v[a]).dot(g.n[a]) >= 0.0: g.quad(a, b, c, d)
	else: g.quad(a, d, c, b)

## Fleur de cerisier : cinq petales echancres et un coeur d'or.
static func fleur(g: Geo, pose: Callable, centre: Vector2, r: float, rot: float, e: float, clair: Color, vif: Color, coeur: Color) -> void:
	var forme := [Vector2(0.10, 0.0), Vector2(0.36, 0.19), Vector2(0.64, 0.33), Vector2(0.88, 0.29), Vector2(1.0, 0.13), Vector2(0.88, 0.0), Vector2(1.0, -0.13), Vector2(0.88, -0.29), Vector2(0.64, -0.33), Vector2(0.36, -0.19)]
	for k in 5:
		var d := Vector2.from_angle(rot + TAU * k / 5.0); var t := d.orthogonal(); var st := g.v.size(); var c := centre + d * r * 0.55
		pose.call(c.x, c.y, e, clair.lerp(vif, 0.25))
		for q: Vector2 in forme:
			var p := centre + (d * q.x + t * q.y) * r; pose.call(p.x, p.y, e, vif if q.x < 0.3 else (clair.lerp(vif, 0.35) if q.x < 0.5 else clair))
		for i in 10: tri(g, st, st + 1 + i, st + 1 + (i + 1) % 10)
	disque(g, pose, centre, r * 0.17, e + 0.0008, coeur)

static func disque(g: Geo, pose: Callable, centre: Vector2, r: float, e: float, col: Color) -> void:
	var st := g.v.size(); pose.call(centre.x, centre.y, e, col)
	for k in 12:
		var p := centre + Vector2.from_angle(TAU * k / 12.0) * r; pose.call(p.x, p.y, e, col)
	for k in 12: tri(g, st, st + 1 + k, st + 1 + (k + 1) % 12)

## Trait de pinceau le long de points (u, v), de largeur l0 puis l1.
static func trace(g: Geo, pose: Callable, pts: Array, l0: float, l1: float, e: float, col: Color) -> void:
	var st := g.v.size(); var n := pts.size()
	for k in n:
		var d: Vector2 = (pts[mini(k + 1, n - 1)] - pts[maxi(k - 1, 0)]).normalized(); var t := d.orthogonal() * lerpf(l0, l1, float(k) / (n - 1)) * 0.5; var p: Vector2 = pts[k]
		pose.call(p.x + t.x, p.y + t.y, e, col); pose.call(p.x - t.x, p.y - t.y, e, col)
	for k in n - 1: face(g, st + k * 2, st + k * 2 + 1, st + k * 2 + 3, st + k * 2 + 2)

## Rondin plein aux bouts adoucis.
static func rondin(g: Geo, a: Vector3, b: Vector3, r: float, cotes: int, col: Color) -> void:
	var d := (b - a).normalized()
	g.tube([a, a + d * 0.0006, a + d * r * 0.28, b - d * r * 0.28, b - d * 0.0006, b], [0.0004, r * 0.74, r, r, r * 0.74, 0.0004], cotes, col)

## Latte de bois aux aretes adoucies, de a vers b ; dl = demi-largeur, de = demi-epaisseur.
static func latte(g: Geo, a: Vector3, b: Vector3, haut: Vector3, dl: float, de: float, col: Color) -> void:
	var d := (b - a).normalized(); var lat := d.cross(haut).normalized(); var ha := lat.cross(d); var st := g.v.size(); var l := a.distance_to(b)
	var rangs := [[0.0, 0.0], [0.0, 0.86], [de * 0.4, 1.0], [l - de * 0.4, 1.0], [l, 0.86], [l, 0.0]]
	for q in rangs:
		for k in 17:
			var an := TAU * k / 16.0; var co := cos(an); var si := sin(an)
			var x: float = signf(co) * pow(absf(co), 0.42) * dl * q[1]; var y: float = signf(si) * pow(absf(si), 0.42) * de * q[1]
			var n := (lat * signf(co) * pow(absf(co), 1.58) / dl + ha * signf(si) * pow(absf(si), 1.58) / de).normalized()
			if q[1] < 1.0: n = (n * 0.4 + d * (-1.0 if q[0] < l * 0.5 else 1.0)).normalized()
			g.p(a + d * q[0] + lat * x + ha * y, n, Vector2(q[0] + a.x * 0.7 + a.z * 1.9, x + y * 0.8 + a.z * 2.3), col)
	for j in 5:
		for k in 16: face(g, st + j * 17 + k, st + j * 17 + k + 1, st + (j + 1) * 17 + k + 1, st + (j + 1) * 17 + k)

## Coussin ou couverture pliee : boite tres arrondie.
static func coussin(g: Geo, c: Vector3, demi: Vector3, col: Color) -> void:
	var st := g.v.size(); var bomb := func(x: float, e: float) -> float: return signf(x) * pow(absf(x), e)
	for i in 9:
		var la := lerpf(-PI / 2.0, PI / 2.0, i / 8.0)
		for k in 25:
			var lo := TAU * k / 24.0; var u := Vector3(bomb.call(cos(la), 0.55) * bomb.call(cos(lo), 0.36), bomb.call(sin(la), 0.8), bomb.call(cos(la), 0.55) * bomb.call(sin(lo), 0.36))
			var n := Vector3(bomb.call(cos(la) * cos(lo), 1.4) / demi.x, bomb.call(sin(la), 1.2) / demi.y, bomb.call(cos(la) * sin(lo), 1.4) / demi.z).normalized()
			g.p(c + u * demi, n, Vector2(u.x * demi.x, u.z * demi.z), col)
	for i in 8:
		for k in 24: face(g, st + i * 25 + k, st + i * 25 + k + 1, st + (i + 1) * 25 + k + 1, st + (i + 1) * 25 + k)

## Donne aux sommets a partir de st un fil de bois oriente selon axe.
static func fil(g: Geo, st: int, axe: Vector3) -> void:
	var t := axe.cross(Vector3(0.36, 0.48, 0.8)).normalized(); var b := axe.cross(t)
	for k in range(st, g.v.size()): var p := g.v[k]; g.u[k] = Vector2(p.dot(axe), p.dot(t) + p.dot(b) * 1.3)
