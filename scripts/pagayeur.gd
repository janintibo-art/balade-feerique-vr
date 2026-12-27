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
	var p := GPUParticles3D.new(); p.amount = 22; p.lifetime = 0.75; p.one_shot = true; p.explosiveness = 0.8; p.emitting = false; p.local_coords = false
	var pm := ParticleProcessMaterial.new(); pm.direction = Vector3.UP; pm.spread = 42.0; pm.initial_velocity_min = 0.8; pm.initial_velocity_max = 2.4; pm.gravity = Vector3(0, -7.0, 0); pm.scale_min = 0.4; pm.scale_max = 1.3
	p.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(0.05, 0.05); var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_texture = load("res://assets/halo.png"); sm.albedo_color = Color(0.92, 0.98, 1.0, 0.85); sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; sm.render_priority = 4
	q.material = sm; p.draw_pass_1 = q; add_child(p)
	return p

func eclabousser(k: int, ou: Vector3) -> void:
	var p: GPUParticles3D = jet[k % 2]; p.global_position = Vector3(ou.x, bateau.pos.y + 0.03, ou.z); p.restart(); p.emitting = true

## Rend les pales dans le repere du bateau (cap seul).
func actualiser(dt: float) -> Array:
	# en VR, pousser le stick gauche laisse les gestes se faire tout seuls (balade sans effort)
	repos = joueur.vr and (joueur.stick(0).length() > 0.1 or ampli > 0.02)
	var h: Array = _mains_vr() if joueur.vr and not repos else _mains_pc(dt)
	match genre:
		"kayak": return _kayak(h)
		"canoe": return _canoe(h)
	return _raft(h)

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
	# faces des pales verticales, tournees par les poignets en VR
	var haut := Vector3.UP
	if joueur.vr and not repos: haut = ((h[1].basis.y + h[0].basis.y) * 0.5 + Vector3.UP).normalized()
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
	var v := joueur.stick(0)
	var actif := v.length() > 0.1
	ampli = move_toward(ampli, 1.0 if actif else 0.0, dt * 2.6)
	cote_pc = move_toward(cote_pc, v.x, dt * 3.5)
	var sens := -1.0 if v.y < -0.3 else 1.0
	if actif or fposmod(phase, 0.5) > 0.03: phase = fposmod(phase + dt * 0.62 * sens, 1.0)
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
