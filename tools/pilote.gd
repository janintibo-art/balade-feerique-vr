extends RefCounted
## Pilote automatique des essais : vise la prochaine porte de lumiere et rend l'ordre du stick gauche.
static func bateau(b: Embarcation, co: Course, appui := 1.0) -> Vector2:
	if appui == 0.0: return Vector2.ZERO   # le joueur se laisse porter
	var R := b.R; var p := b.pos; var s := -p.z; var cible := co.prochaine() if co else Vector3.ZERO; var sv := s + 9.0
	if cible == Vector3.ZERO or -cible.z - s > 60.0: cible = Vector3(R.cx(sv), 0, -sv)
	var ds := maxf(-cible.z - s, 2.0); var ec := R.ecart(cible.x, -cible.z) - R.ecart(p.x, s)   # decalage a rattraper
	var but := atan2(-R.dcx(s + 3.0), 1.0) - clampf(ec * 4.5 / ds * 1.6, -1.1, 1.1); var err := wrapf(b.cap - but, -PI, PI)
	return Vector2(clampf(err * 2.2 + b.rot * 0.9, -appui, appui), 1.0)

static func canyon(ca: Canyon, co: Course, j: Joueur, appui := 1.0) -> Vector2:
	var R := ca.R; var p := ca.oeil; var s := -p.z; var cible := co.prochaine() if co else Vector3.ZERO
	if cible == Vector3.ZERO or -cible.z - s > 14.0 or (ca.idx < R.chutes.size() and -cible.z > float(R.chutes[ca.idx][0]) + 0.5): cible = Vector3(R.cx(s + 3.0), 0, -(s + 3.0))
	var d := cible - p; j.cap = atan2(-d.x, -d.z)
	if ca.etat == Canyon.E.GLISSE and co and co.suivante < co.portes.size(): return Vector2(clampf((co.portes[co.suivante].e - R.ecart(p.x, s)) * 1.6, -appui, appui), 1.0)
	return Vector2(0, 1)

## Mains d'un vrai pagayeur dans le repere du bateau, moins amples que celles du clavier.
## th = phase du geste ; cote : -1 gauche seule, 0 les deux, 1 droite seule.
static func mains(genre: String, c: Dictionary, th: float, cote: int) -> Array:
	var o: Vector3 = (c.siege as Vector3) + Vector3(0, c.oeil, 0); var h := [Vector3.ZERO, Vector3.ZERO]
	match genre:
		"kayak":
			var r := 0.75 * sin(th)
			if cote < 0: r = minf(r, 0.0)
			elif cote > 0: r = maxf(r, 0.0)
			var l := 0.55 * cos(th); var ax := Vector3(cos(r) * cos(l), -sin(r), -cos(r) * sin(l)); var ce := o + Vector3(0, -0.38, -0.42); h = [ce - ax * 0.36, ce + ax * 0.36]
		"canoe":
			var sg := -1.0 if cote < 0 else 1.0; var pale := o + Vector3(sg * 0.72, -0.62 - 0.50 * clampf(sin(th), -0.35, 1.0), -0.70 - 0.45 * cos(th)); var haut := o + Vector3(sg * 0.10, -0.22, -0.55 - 0.08 * cos(th)); var bas := haut + (pale - haut).normalized() * 0.62
			h = [haut, bas] if sg > 0 else [bas, haut]
		_:
			for k in 2:
				var sg := -1.0 if k == 0 else 1.0; var act := cote == 0 or (cote < 0) == (k == 0); var am := 0.85 if act else 0.0
				var piv := Vector3(0.98 * sg, 0.645, -0.42); var ax := Vector3(sg, -0.12 - 0.40 * sin(th) * am + (0.1 if not act else 0.0), -0.62 * cos(th) * am).normalized(); h[k] = piv - ax * 0.62
	return h
