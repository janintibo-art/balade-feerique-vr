class_name Canyon extends Node3D
## Canyoning : on marche dans l'eau claire, on nage, on saute, on glisse, on descend en rappel.
signal plouf(force: float, ou: Vector3)
signal indice(t: String)
signal pas()
enum E {MARCHE, SAUT, PLONGEE, ACCROCHE, RAPPEL, GLISSE, TYRO}
var R: Riviere
var j: Joueur
var etat := E.MARCHE
var oeil := Vector3.ZERO
var vit := Vector3.ZERO
var cap := 0.0
var idx := 0
var temps := 0.0
var t_etat := 0.0
var arrive := false
var mains: Array = []
var main_avant := [Vector3.ZERO, Vector3.ZERO]
var tenue := [false, false]
var descente := 0.0          # vitesse de rappel, pour le son
var attend := 0.0            # depuis quand on pend a la corde sans descendre
var glisse_v := 0.0
var s_min := 1.0
var distance := 0.0
var pousse := 0.0
var depart_acc := Vector3.ZERO
var cran := false
const PORTEE := 1.7
var tyro_u := 0.0
var tyro_v := 0.0
var chariots := {}

func preparer(r: Riviere, joueur: Joueur, s0: float) -> void:
	R = r; j = joueur; _relever()
	oeil = Vector3(R.cx(s0), R.eau_y(s0) + 1.0, -s0); oeil.y = _pieds(oeil.x, s0) + 1.62
	for k in 2: var m := Formes.main(k == 0); add_child(m); mains.append(m)
	var act: Array = R.cfg.activites
	for i in R.chutes.size():
		if act[i] == "rappel":
			var c: Array = R.chutes[i]; var p := Formes.potence(PORTEE + 0.45 + float(c[2]), 3.0, float(c[1]) + 3.4); add_child(p)
			var sp: float = c[0] - 0.15; p.position = Vector3(_xr(i), R.eau_y(c[0] - 1.0), -sp)

		elif act[i] == "tyrolienne": chariots[i] = Formes.tyrolienne(cable(R, i, 0.0), cable(R, i, 1.0), func(u: float) -> Vector3: return cable(R, i, u)); add_child(chariots[i])

## Point du cable de la tyrolienne i (u de 0 a 1), avec sa fleche.
static func cable(r: Riviere, i: int, u: float) -> Vector3:
	var c0: float = r.chutes[i][0]; var l: float = r.cfg.tyro[str(i)]; var s1 := c0 + l
	var a := Vector3(r.cx(c0 - 0.6), r.eau_y(c0 - 1.0) + 2.02, -(c0 - 0.6)); var b := Vector3(r.cx(s1), r.eau_y(s1) + 2.55, -s1)
	return a.lerp(b, u) + Vector3.DOWN * l * 0.030 * 4.0 * u * (1.0 - u)

## Regard du joueur suspendu : un peu en dessous et en arriere de la poignee.
func _pendu(u: float) -> Vector3:
	var p := cable(R, idx, u); return p - R.tangente(-p.z) * 0.50 + Vector3.DOWN * 0.82

## Jusqu'ou le marcheur peut s'ecarter de l'axe, du cote de e : au moins 60 cm entre l'oeil et la roche, celle du calcul comme celle que l'on voit.
func limite(s: float, e: float) -> float:
	var l: PackedFloat32Array = _limites[int(e > 0.0)]; var i := clampi(floori(s), 0, l.size() - 2); return lerpf(l[i], l[i + 1], clampf(s - i, 0.0, 1.0))
var _limites := []   # gauche, droite : une valeur par metre
## Tout est releve avant le depart. La limite se resserre de 50 cm par metre au plus : on glisse le long de la paroi qui s'avance, sans coup sec et sans y entrer.
func _relever() -> void:
	for cote: float in [-1.0, 1.0]:
		var p := PackedFloat32Array()
		for i in int(R.longueur) + 2:
			var s := float(i); var kk := sqrt(1.0 + pow(R.dcx(s), 2.0)); var lim := minf(R.demi_largeur(s) + 0.35, R.pied(s, cote, 0.75) - 0.6)
			while lim > 0.8 and R.sol(R.cx(s) + cote * (lim + 0.7) * kk, s) > R.eau_y(s) + 0.75: lim -= 0.25
			p.append(lim)
		var l := p.duplicate()
		for i in range(p.size() - 2, -1, -1): l[i] = minf(minf(p[maxi(i - 1, 0)], p[i]), minf(p[i + 1], l[i + 1] + 0.5))
		_limites.append(l)

func _xr(i: int) -> float: return R.cx(R.chutes[i][0])
func _pieds(x: float, s: float) -> float: return maxf(R.sol(x, s), R.eau_y(s) - 1.20)
func type() -> String: return R.cfg.activites[idx] if idx < R.chutes.size() else ""
func sous_eau() -> bool: return j.cam.global_position.y < R.eau_y(-j.cam.global_position.z) - 0.02
func nage() -> bool: return R.eau_y(-oeil.z) - R.sol(oeil.x, -oeil.z) > 1.18

func _va(e: E) -> void: etat = e; t_etat = 0.0

func actualiser(dt: float) -> void:
	temps += dt; t_etat += dt
	var s := -oeil.z; var tg := R.tangente(s); var eau := R.eau_y(s)
	var tunnel := 0.0; descente = 0.0
	match etat:
		E.MARCHE:
			var st := j.stick(0); if j.vr: st.y = maxf(st.y, Joueur._appui(j.gachette(1)))   # la gachette droite fait avancer, comme en bateau
			var cy := j.cam.global_transform.basis.get_euler().y
			var dir := Basis(Vector3.UP, cy) * Vector3(st.x, 0, -st.y)
			var na := nage(); var vif: bool = R.cfg.get("extreme", false); var but := dir * ((2.3 if na else 3.2) if vif else (1.45 if na else 2.1))
			if j.vr and na: but += _brasse(dt)
			but += tg * ((float(R.cfg.courant) if vif else 0.25) if na else 0.0)
			if arrive: but = Vector3.ZERO   # la balade est finie : on reste devant le panneau
			vit = vit.lerp(but, 1.0 - exp(-(2.2 if na else 7.0) * dt))
			var ox := oeil.x; var oz := oeil.z; oeil.x += vit.x * dt; oeil.z += vit.z * dt; s = -oeil.z
			# parois et retour en arriere
			var e := R.ecart(oeil.x, s); var lim := limite(s, e)
			if absf(e) > lim: oeil.x = move_toward(oeil.x, R.cx(s) + signf(e) * lim * sqrt(1.0 + pow(R.dcx(s), 2.0)), (vit.length() + 1.0) * dt)
			if s < s_min: oeil.z = -s_min
			if idx < R.chutes.size():
				var c0: float = R.chutes[idx][0]; var d := c0 - s
				if d < 9.0 and not cran:
					cran = true
					match type():
						"saut": indice.emit("Avancez jusqu'au bord et laissez-vous tomber dans le bassin")
						"rappel": indice.emit("Rappel : avancez jusqu'à la corde, saisissez-la avec les poignées\npuis descendez main après main (ou gardez la gâchette)" if j.vr else "Rappel : avancez jusqu'à la corde, puis gardez la touche avancer pour descendre")
						"toboggan": indice.emit("Toboggan ! Avancez et laissez-vous glisser" + (("\nDirigez-vous au stick gauche" if j.vr else "\nDirigez-vous avec Q et D") if vif else ""))
						"tyrolienne": indice.emit("Tyrolienne : avancez jusqu'au bord et saisissez la poignée" if j.vr else "Tyrolienne : avancez jusqu'au bord pour vous élancer")
				match type():
					"saut":
						if d < 0.45: _va(E.SAUT); vit = R.tangente(c0) * 2.7 + Vector3.UP * 1.7
					"toboggan":
						if d < 0.2: _va(E.GLISSE); glisse_v = 2.4
					"rappel", "tyrolienne":
						if d < 0.75:
							oeil.z = -(c0 - 0.75)
							var veut := false
							if j.vr: veut = j.grip(0) > 0.5 or j.grip(1) > 0.5 or j.gachette(0) > 0.5 or j.gachette(1) > 0.5
							pousse = pousse + dt if st.y > 0.5 else 0.0
							if veut or pousse > 0.35: _va(E.ACCROCHE); depart_acc = oeil; pousse = 0.0; plouf.emit(0.05, oeil)
			var pr := Vector2(oeil.x - ox, oeil.z - oz).length(); distance += pr
			if distance > 0.72 and not na: distance = 0.0; pas.emit()
			s = -oeil.z; var ce := _pieds(oeil.x, s) + 1.62
			if nage(): ce += R.vague(oeil.x, oeil.z, temps) * 0.6 + 0.02 * sin(temps * 1.7)
			oeil.y = lerpf(oeil.y, ce, 1.0 - exp(-7.0 * dt))
			tunnel = 0.30 * clampf(vit.length() / 2.0, 0, 1)
			if s > R.longueur - 16.0: arrive = true
		E.SAUT:
			vit.y -= 8.2 * dt; oeil += vit * dt; s = -oeil.z; oeil.x = lerpf(oeil.x, R.cx(s), 1.0 - exp(-1.5 * dt)); tunnel = 0.62
			var c: Array = R.chutes[idx]
			if oeil.y < R.eau_y(s) + 0.30 and s > c[0] + c[2] * 0.7: plouf.emit(1.0, Vector3(oeil.x, R.eau_y(s), oeil.z)); vit.y *= 0.62; _passer(); _va(E.PLONGEE)
		E.PLONGEE:
			var cible := eau + 0.42
			vit.y += ((cible - oeil.y) * 9.5 - vit.y * 3.0) * dt; vit.x *= exp(-1.3 * dt); vit.z *= exp(-1.3 * dt); vit += tg * 0.4 * dt
			oeil += vit * dt; tunnel = 0.35
			if t_etat > 2.4: _va(E.MARCHE)
		E.ACCROCHE:
			var c: Array = R.chutes[idx]; var k := smoothstep(0.0, 1.0, t_etat / 1.7); var ty := type() == "tyrolienne"; var haut := _pendu(0.0) if ty else Vector3(_xr(idx), depart_acc.y - 0.25, -(float(c[0]) + float(c[2]) + PORTEE - 0.12))
			if ty: k = smoothstep(0.0, 1.0, t_etat / 0.9)
			oeil = depart_acc.lerp(haut, k) + Vector3.UP * sin(k * PI) * 0.12; tunnel = 0.35
			if k >= 1.0: _va(E.TYRO if ty else E.RAPPEL); tyro_u = 0.0; tyro_v = 2.0; attend = 0.0; main_avant = [_mloc(0), _mloc(1)]
		E.RAPPEL:
			var v := 0.0
			if j.vr:
				for k in 2:
					var m := _mloc(k); var tient := j.grip(k) > 0.5
					if tient and tenue[k]: v = maxf(v, (m.y - (main_avant[k] as Vector3).y) / dt)
					if tient and not tenue[k]: j.vibrer(k, 0.5, 0.04)
					tenue[k] = tient; main_avant[k] = m
					v = maxf(v, j.gachette(k) * 1.7 if j.gachette(k) > 0.25 else 0.0)
				if j.stick(0).y > 0.5: v = maxf(v, 1.7)   # le stick a mene jusqu'a la corde, il sert aussi a descendre
			else: v = 1.7 if j.stick(0).y > 0.3 or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) else 0.0
			descente = lerpf(vit.y, clampf(v, 0.0, 2.6), 1.0 - exp(-8.0 * dt)); vit = Vector3(0, descente, 0)
			attend = attend + dt if descente < 0.1 else 0.0
			if attend > 2.0: attend = -8.0; indice.emit("Descendez main après main\n(ou gardez la gâchette, ou poussez le stick gauche)" if j.vr else "Gardez la touche avancer pour descendre")   # suspendu sans bouger : la consigne revient
			oeil.y -= descente * dt; oeil.x = _xr(idx) + 0.05 * sin(t_etat * 1.1); tunnel = 0.25 * clampf(descente, 0, 1)
			if oeil.y < eau + 0.55: vit = tg * 0.5 + Vector3.DOWN * 0.9; plouf.emit(0.4, Vector3(oeil.x, eau, oeil.z)); _passer(); _va(E.PLONGEE)
		E.GLISSE:
			var c: Array = R.chutes[idx]; var pe := (R.eau_y(s - 0.4) - R.eau_y(s + 0.4)) / 0.8
			glisse_v = clampf(glisse_v + (9.8 * pe * 0.62 - glisse_v * glisse_v * 0.035) * dt, 2.4, 8.5)
			s += glisse_v * dt / sqrt(1.0 + pe * pe); var cote := j.stick(0).x * 0.8 + 0.9 * sin((s - c[0]) * 0.33) * clampf(glisse_v / 6.0, 0, 1)
			oeil.x = lerpf(oeil.x, R.cx(s) + cote, 1.0 - exp(-4.0 * dt)); oeil.z = -s; oeil.y = lerpf(oeil.y, R.eau_y(s) + 0.72, 1.0 - exp(-9.0 * dt)); tunnel = 0.55
			for k in 2: j.vibrer(k, 0.12 + 0.05 * glisse_v, 0.02)
			if s > c[0] + c[2] - 0.5: vit = R.tangente(s) * glisse_v * 0.8 + Vector3.DOWN * 2.2; plouf.emit(0.8, Vector3(oeil.x, R.eau_y(s), oeil.z)); _passer(); _va(E.PLONGEE)
		E.TYRO:
			var l: float = R.cfg.tyro[str(idx)]; var p0 := cable(R, idx, tyro_u); var p1 := cable(R, idx, minf(tyro_u + 0.01, 1.0)); var pe := (p0.y - p1.y) / maxf(p0.distance_to(p1), 0.01)
			tyro_v = clampf(tyro_v + (9.8 * pe * 0.95 - tyro_v * tyro_v * 0.0095) * dt, 2.0, 15.0); tyro_v = minf(tyro_v, 4.0 + (1.0 - tyro_u) * l * 0.70)
			tyro_u = minf(tyro_u + tyro_v * dt / l, 1.0); oeil = _pendu(tyro_u); tunnel = 0.45
			(chariots[idx].get_node("Chariot") as Node3D).position = cable(R, idx, tyro_u)
			for k in 2: j.vibrer(k, 0.06 + 0.012 * tyro_v, 0.02)
			if tyro_u >= 1.0: vit = R.tangente(-oeil.z) * 3.6 + Vector3.DOWN * 1.0; plouf.emit(0.6, Vector3(oeil.x, eau, oeil.z)); _passer(); s_min = -oeil.z - 1.0; _va(E.PLONGEE)
	# rotation par crans au stick droit (VR)
	if j.vr:
		var sx := j.stick(1).x
		if absf(sx) > 0.7 and not _tourne:   # on tourne autour de la tete, meme si le joueur s'est ecarte de son point de depart
			_tourne = true; var t0 := j.cam.global_position; cap -= signf(sx) * deg_to_rad(30.0); j.placer(Transform3D(Basis(Vector3.UP, cap), oeil))
			if etat == E.MARCHE: var d := t0 - j.cam.global_position; oeil.x += d.x; oeil.z += d.z
		elif absf(sx) < 0.3: _tourne = false
	j.tunnel = lerpf(j.tunnel, tunnel, 1.0 - exp(-6.0 * dt))
	j.placer(Transform3D(Basis(Vector3.UP, cap), oeil))
	_poser_mains()
var _tourne := false

func _passer() -> void: s_min = R.chutes[idx][0] + R.chutes[idx][2] + 0.6; idx += 1; cran = false
func _mloc(k: int) -> Vector3: return j.base.affine_inverse() * j.main_monde(k).origin

## Nager avec les bras : pousser l'eau vers l'arriere fait avancer.
func _brasse(dt: float) -> Vector3:
	var p := Vector3.ZERO; var av := -j.cam.global_transform.basis.z; av.y = 0.0
	for k in 2:
		var m := _mloc(k); var v: Vector3 = (m - main_avant[k]) / maxf(dt, 0.001); main_avant[k] = m
		if (j.base * m).y < R.eau_y(-oeil.z) + 0.08 and v.length() > 0.5 and v.length() < 9.0:
			var w := j.base.basis * Vector3(v.x, 0, v.z); p -= w * (0.2 if w.dot(av) > 0.0 else 1.5); j.vibrer(k, 0.10, 0.02)   # ramener les bras devant soi ne fait pas reculer
	return p.limit_length(3.2)

func _poser_mains() -> void:
	for k in 2:
		var m: Node3D = mains[k]
		if j.vr:
			m.visible = true; var g := j.main_monde(k); m.global_transform = g * Formes.prise(k == 0)
			if etat == E.TYRO or (etat == E.ACCROCHE and type() == "tyrolienne"): m.global_transform = _prise_tyro(k)
			elif (etat == E.RAPPEL or etat == E.ACCROCHE) and j.grip(k) > 0.5:
				# la main serree se pose sur la corde, a sa hauteur reelle
				var co := _corde(); var x := Vector3.UP * (1.0 if k == 0 else -1.0); var z := oeil + Vector3(-0.25 if k == 0 else 0.25, -0.5, 0) - Vector3(co.x, g.origin.y, co.z); z = Vector3(z.x, 0, z.z).normalized()
				m.global_transform = Transform3D(Basis(x, z.cross(x), z), Vector3(co.x, g.origin.y, co.z))
		else:
			m.visible = etat == E.RAPPEL or etat == E.ACCROCHE or etat == E.TYRO
			if m.visible and type() == "tyrolienne": m.global_transform = _prise_tyro(k); continue
			var sg := 1.0 if k == 1 else -1.0; var y := 0.12 * sg + (fposmod(oeil.y * sg * 0.9, 0.5) - 0.25) * 0.6
			m.global_transform = Transform3D(Basis(Vector3.DOWN, Vector3.LEFT * sg, Vector3.FORWARD).orthonormalized(), Vector3(_xr(mini(idx, R.chutes.size() - 1)), oeil.y - 0.28 + y, oeil.z - 0.33))
			if m.global_transform.basis.determinant() < 0: m.global_transform.basis = Basis(Vector3.DOWN, Vector3.RIGHT * sg, Vector3.BACK)

func _corde() -> Vector3: var q := mini(idx, R.chutes.size() - 1); return Vector3(_xr(q), 0.0, -(float(R.chutes[q][0]) - 0.15 + PORTEE + 0.45 + float(R.chutes[q][2])))

## Les deux mains serrees sur la poignee du chariot.
func _prise_tyro(k: int) -> Transform3D:
	var p := cable(R, idx, tyro_u if etat == E.TYRO else 0.0); var av := R.tangente(-p.z); var lat := av.cross(Vector3.UP).normalized(); var x := lat; var z := (Vector3.DOWN * 0.8 - av * 0.6).normalized()
	return Transform3D(Basis(x, z.cross(x), z).orthonormalized(), p + Vector3.DOWN * 0.46 + lat * (-0.13 if k == 0 else 0.13))

## Avant le depart : on peut regarder autour de soi, sans avancer.
func patienter(dt: float) -> void:
	j.tunnel = lerpf(j.tunnel, 0.0, 1.0 - exp(-6.0 * dt)); j.placer(Transform3D(Basis(Vector3.UP, cap), oeil)); _poser_mains()

## Vitesse ressentie, pour le vent.
func allure() -> float:
	match etat:
		E.TYRO: return tyro_v
		E.GLISSE: return glisse_v
		E.SAUT: return absf(vit.y) + 2.0
	return 0.0

func progres() -> float: return clampf(-oeil.z / (R.longueur - 16.0), 0.0, 1.0)
