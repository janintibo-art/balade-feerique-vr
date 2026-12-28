class_name Pagayeur extends Node3D
## Relie les mains du joueur (vraies en VR, simulees sur PC) aux pagaies et aux rames.
var bateau: Embarcation
var joueur: Joueur
var genre := "kayak"
var outils: Array = []
var mains: Array = []
var haute := 1          # canoe : main du haut
var phase := 0.0
var ampli := 0.0
var cote_pc := 0.0
var jet: Array = []
var cd := 1.0           # canoe au clavier : cote de la pagaie, change tous les 4 coups
var coups := 0
var th_avant := 0.0
var repos := false
var porte := false      # stick gauche franchement pousse : le joueur se laisse porter
var facile := false     # conduite facile : gachettes pour avancer et freiner, un stick au choix pour tourner, gestes plus efficaces
var ordre := Vector2.ZERO   # x : tourner, y : avancer ou reculer
var a_avance := false   # le joueur a trouve comment avancer
const AISE := 1.8
const LEVIER := {"kayak": 1.9, "canoe": 2.4, "rafting": 1.1}   # virage des vrais gestes
static func gestes_levier(b: Embarcation) -> float: return 1.8 if b.extreme and b.genre == "canoe" else float(LEVIER[b.genre])
const TOLET := Vector3(0.98, 0.645, -0.42)

func preparer(b: Embarcation, j: Joueur) -> void:
	bateau = b; joueur = j; genre = b.genre
	match genre:
		"kayak": outils = [Formes.pagaie_double()]
		"canoe": outils = [Formes.pagaie_simple()]
		_: outils = [Formes.rame(), Formes.rame()]
	for o in outils: bateau.add_child(o)
	mains = [Formes.main(true), Formes.main(false)]
	for m in mains: bateau.add_child(m)
	for k in 2: jet.append(_gouttes())

func _gouttes() -> GPUParticles3D:
	var p := Eclats.gouttes(26, Vector3(0, 1.9, 0), 46.0, 0.10, 0.75, Vector2(0.020, 0.050)); add_child(p); p.top_level = true
	return p

func eclabousser(k: int, ou: Vector3) -> void:
	var p: GPUParticles3D = jet[k % 2]; p.global_position = Vector3(ou.x, bateau.pos.y + 0.03, ou.z); p.restart(); p.emitting = true

## Rend les pales dans le repere du bateau (cap seul).
func actualiser(dt: float) -> Array:
	# en VR, pousser le stick gauche laisse les gestes se faire tout seuls (balade sans effort)
	_ordonner(dt)
	porte = joueur.vr and ordre.length() > (0.35 if porte else 0.55); repos = porte or (joueur.vr and ampli > 0.02)
	bateau.gouverne = ordre.x * (1.5 if facile and not bateau.extreme else 1.0) if porte or not joueur.vr else 0.0
	bateau.levier = gestes_levier(bateau) if joueur.vr and not repos else 1.0
	bateau.aise = AISE if facile and joueur.vr and not repos else 1.0
	bateau.souple = 0.35 if facile and (repos or not joueur.vr) else 1.0
	if bateau.aise > 1.0: bateau.levier /= 1.4   # des coups plus forts, sans tourner deux fois plus
	a_avance = a_avance or ordre.y > 0.0 or bateau.effort > 0.6
	var h: Array = _mains_vr() if joueur.vr and not repos else _mains_pc(dt)
	match genre:
		"kayak": return _kayak(h)
		"canoe": return _canoe(h)
	return _raft(h)

func _ordonner(dt: float) -> void:
	ordre = joueur.stick(0)
	if not facile: bateau.gaz = 0.0; bateau.frein = 0.0; return
	if joueur.vr: ordre = (ordre + joueur.stick(1)).limit_length(1.0)
	var f := maxf(joueur.frein(), clampf((-ordre.y - 0.4) / 0.5, 0.0, 1.0)); var g := maxf(joueur.gaz(), clampf((ordre.y - 0.3) / 0.6, 0.0, 1.0) * 0.55) if f < 0.05 else 0.0
	bateau.gaz = move_toward(bateau.gaz, g, dt * 2.5); bateau.frein = move_toward(bateau.frein, f, dt * 2.5)   # jamais d'a-coup
	if f >= 0.05: ordre.y = -1.0
	elif g > 0.0: ordre.y = 1.0

func _mains_vr() -> Array:
	var inv := bateau.global_transform.affine_inverse()
	return [inv * joueur.main_monde(0), inv * joueur.main_monde(1)]

func _axe(o: Node3D, pt: Vector3, axe: Vector3, haut: Vector3) -> void:
	var x := axe.normalized(); var z := x.cross(haut)
	if z.length() < 0.01: z = x.cross(Vector3.FORWARD)
	z = z.normalized(); o.transform = Transform3D(Basis(x, z.cross(x), z), pt)

func _poser_main(k: int, pt: Vector3, axe: Vector3) -> void:
	# la manchette part vers le joueur
	var x := axe.normalized(); var coude := (bateau.c.siege as Vector3) + Vector3(-0.24 if k == 0 else 0.24, float(bateau.c.oeil) - 0.55, 0.12)
	var z := coude - pt; z = (z - x * z.dot(x)).normalized()
	(mains[k] as Node3D).transform = Transform3D(Basis(x, z.cross(x), z), pt)

func _kayak(h: Array) -> Array:
	var g: Vector3 = h[0].origin; var d: Vector3 = h[1].origin
	var axe := d - g
	if axe.length() < 0.12: axe = (outils[0] as Node3D).transform.basis.x * 0.6
	var ctr := (g + d) * 0.5; axe = axe.normalized()
	# faces des pales verticales, un peu tournees par les poignets en VR (+Y d'une manette va des doigts vers le coude)
	var haut := Vector3.UP
	if joueur.vr and not repos:
		var coude: Vector3 = h[0].basis.y + h[1].basis.y; coude -= axe * coude.dot(axe)
		if coude.length() > 0.3: haut = (coude.normalized().cross(axe) * 0.6 + Vector3.UP).normalized()
	_axe(outils[0], ctr, axe, haut)
	_poser_main(0, ctr - axe * clampf((g - ctr).length(), 0.18, 0.55), axe); _poser_main(1, ctr + axe * clampf((d - ctr).length(), 0.18, 0.55), axe)
	return [ctr - axe * 0.95, ctr + axe * 0.95]

func _canoe(h: Array) -> Array:
	var a: Vector3 = h[haute].origin; var b: Vector3 = h[1 - haute].origin
	if b.y > a.y + 0.06: haute = 1 - haute; var t := a; a = b; b = t
	var axe := (b - a)
	if axe.length() < 0.10: axe = (outils[0] as Node3D).transform.basis.x
	axe = axe.normalized()
	_axe(outils[0], a, axe, Vector3(0, 0.05, -1).cross(axe).normalized() if absf(axe.y) > 0.3 else Vector3.UP)
	_poser_main(haute, a, Vector3(outils[0].transform.basis.y)); _poser_main(1 - haute, a + axe * clampf((b - a).length(), 0.35, 0.85), axe * (-1.0 if haute == 1 else 1.0))
	return [a + axe * 1.20]

func _raft(h: Array) -> Array:
	var out := []
	for k in 2:
		var sg := -1.0 if k == 0 else 1.0
		var piv := Vector3(TOLET.x * sg, TOLET.y, TOLET.z); var m: Vector3 = h[k].origin
		var axe := piv - m
		if axe.length() < 0.15 or axe.x * sg < 0.05: axe = Vector3(sg * 0.6, axe.y, axe.z)
		axe = axe.normalized()
		_axe(outils[k], piv, axe, Vector3.UP)
		_poser_main(k, piv - axe * 0.62, axe * sg)
		out.append(piv + axe * 1.62)
	return out

# ------------------------------------------------------------------ gestes simules au clavier
func _mains_pc(dt: float) -> Array:
	var v := ordre if porte or not joueur.vr else Vector2.ZERO
	var actif := v.length() > 0.1
	ampli = move_toward(ampli, 1.0 if actif else 0.0, dt * 2.6)
	cote_pc = move_toward(cote_pc, v.x, dt * 3.5)
	var sens := -1.0 if v.y < -0.3 else 1.0
	if actif or fposmod(phase, 0.5) > 0.03: phase = fposmod(phase + dt * (0.62 + 0.25 * bateau.gaz) * sens, 1.0)
	var o: Vector3 = (bateau.c.siege as Vector3) + Vector3(0, bateau.c.oeil, 0)
	var th := TAU * phase; var i := Basis.IDENTITY
	match genre:
		"kayak":
			# tourner a droite = pagayer a gauche
			var fd := 1.0 - clampf(cote_pc * sens, 0, 1); var fg := 1.0 + clampf(cote_pc * sens, -1, 0)
			var roulis := 0.88 * sin(th) * (fd if sin(th) > 0 else fg) * ampli
			var lacet := 0.62 * cos(th) * ampli
			var ax := Vector3(cos(roulis) * cos(lacet), -sin(roulis), -cos(roulis) * sin(lacet))
			var ct := o + Vector3(0, -0.36, -0.44)
			return [Transform3D(i, ct - ax * 0.34), Transform3D(i, ct + ax * 0.34)]
		"canoe":
			if absf(cote_pc) > 0.15: cd = 1.0 if cote_pc < 0.0 else -1.0; coups = 0
			elif th < th_avant - 3.0:
				coups += 1
				if coups >= 4: cd = -cd; coups = 0
			th_avant = th
			haute = 0 if cd > 0 else 1
			var prop := sin(th); var z := cos(th)
			var pale_ := o + Vector3(cd * 0.74, -0.62 - 0.52 * clampf(prop, -0.35, 1.0) * ampli + 0.10 * (1.0 - ampli), -0.72 - 0.52 * z * ampli)
			var haut := o + Vector3(cd * 0.06, -0.24 + 0.04 * prop, -0.62 - 0.10 * z * ampli)
			var bas := haut + (pale_ - haut).normalized() * 0.60
			return [Transform3D(i, haut), Transform3D(i, bas)] if haute == 0 else [Transform3D(i, bas), Transform3D(i, haut)]
	var res := []
	for k in 2:
		var sg := -1.0 if k == 0 else 1.0
		var am := ampli * clampf(1.0 + cote_pc * (1.0 if k == 0 else -1.0) * 1.2, 0.0, 1.0)
		var piv := Vector3(TOLET.x * sg, TOLET.y, TOLET.z)
		var fz := -0.62 * cos(th) * am; var fy := -0.12 - 0.40 * sin(th) * am
		if am < 0.99: fy += 0.10 * (1.0 - am)
		var ax := Vector3(sg, fy, fz).normalized()
		res.append(Transform3D(i, piv - ax * 0.62))
	return res
