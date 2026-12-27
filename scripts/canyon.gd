class_name Canyon extends Node3D
## Canyoning : on marche dans l'eau claire, on nage, on saute, on glisse, on descend en rappel.
signal plouf(force: float, ou: Vector3)
signal indice(t: String)
signal pas()
enum E {MARCHE, SAUT, PLONGEE, ACCROCHE, RAPPEL, GLISSE}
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
var glisse_v := 0.0
var s_min := 1.0
var distance := 0.0
var pousse := 0.0
var depart_acc := Vector3.ZERO
var cran := false
const PORTEE := 1.7

func preparer(r: Riviere, joueur: Joueur, s0: float) -> void:
	R = r; j = joueur
	oeil = Vector3(R.cx(s0), R.eau_y(s0) + 1.0, -s0); oeil.y = _pieds(oeil.x, s0) + 1.62
	for k in 2: var m := Formes.main(k == 0); add_child(m); mains.append(m)
	var act: Array = R.cfg.activites
	for i in R.chutes.size():
		if act[i] == "rappel":
			var c: Array = R.chutes[i]; var p := Formes.potence(PORTEE + 0.45 + float(c[2]), 3.0, float(c[1]) + 3.4); add_child(p)
			var sp: float = c[0] - 0.15; p.position = Vector3(_xr(i), R.eau_y(c[0] - 1.0), -sp)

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
			var st := j.stick(0); var cy := j.cam.global_transform.basis.get_euler().y
			var dir := Basis(Vector3.UP, cy) * Vector3(st.x, 0, -st.y)
			var na := nage(); var but := dir * (1.45 if na else 2.1)
			if j.vr and na: but += _brasse(dt)
			but += tg * (0.25 if na else 0.0)
			vit = vit.lerp(but, 1.0 - exp(-(2.2 if na else 7.0) * dt))
			var ox := oeil.x; var oz := oeil.z; oeil.x += vit.x * dt; oeil.z += vit.z * dt; s = -oeil.z
			# parois et retour en arriere
			var lim := R.demi_largeur(s) + 0.35; var e := R.ecart(oeil.x, s); var kk := sqrt(1.0 + pow(R.dcx(s), 2.0))
			# la paroi peut avancer dans l'eau : on garde toujours 60 cm de marge
			while lim > 0.8 and maxf(R.sol(R.cx(s) + signf(e) * (lim + 0.6) * kk, s), R.sol(R.cx(s - 0.5) + signf(e) * (lim + 0.6) * kk, s - 0.5)) > R.eau_y(s) + 0.75: lim -= 0.25
			if absf(e) > lim: oeil.x = R.cx(s) + signf(e) * lim * kk
			if s < s_min: oeil.z = -s_min
			if idx < R.chutes.size():
				var c0: float = R.chutes[idx][0]; var d := c0 - s
				if d < 9.0 and not cran:
					cran = true
					match type():
						"saut": indice.emit("Avancez jusqu'au bord et laissez-vous tomber dans le bassin")
						"rappel": indice.emit("Rappel : avancez jusqu'à la corde, saisissez-la avec les poignées\npuis descendez main après main (ou gardez la gâchette)" if j.vr else "Rappel : avancez jusqu'à la corde, puis gardez la touche avancer pour descendre")
						"toboggan": indice.emit("Toboggan ! Avancez et laissez-vous glisser")
				match type():
					"saut":
						if d < 0.45: _va(E.SAUT); vit = R.tangente(c0) * 2.7 + Vector3.UP * 1.7
					"toboggan":
						if d < 0.2: _va(E.GLISSE); glisse_v = 2.4
					"rappel":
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
			var c: Array = R.chutes[idx]; var k := smoothstep(0.0, 1.0, t_etat / 1.7); var haut := Vector3(_xr(idx), depart_acc.y - 0.25, -(float(c[0]) + float(c[2]) + PORTEE - 0.12))
			oeil = depart_acc.lerp(haut, k) + Vector3.UP * sin(k * PI) * 0.12; tunnel = 0.35
			if k >= 1.0: _va(E.RAPPEL); main_avant = [_mloc(0), _mloc(1)]
		E.RAPPEL:
			var v := 0.0
			if j.vr:
				for k in 2:
					var m := _mloc(k); var tient := j.grip(k) > 0.5
					if tient and tenue[k]: v = maxf(v, (m.y - (main_avant[k] as Vector3).y) / dt)
					if tient and not tenue[k]: j.vibrer(k, 0.5, 0.04)
					tenue[k] = tient; main_avant[k] = m
					v = maxf(v, j.gachette(k) * 1.7 if j.gachette(k) > 0.25 else 0.0)
			else: v = 1.7 if j.stick(0).y > 0.3 or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) else 0.0
			descente = lerpf(vit.y, clampf(v, 0.0, 2.6), 1.0 - exp(-8.0 * dt)); vit = Vector3(0, descente, 0)
			oeil.y -= descente * dt; oeil.x = _xr(idx) + 0.05 * sin(temps * 1.1); tunnel = 0.25 * clampf(descente, 0, 1)
			if oeil.y < eau + 0.55: vit = tg * 0.5 + Vector3.DOWN * 0.9; plouf.emit(0.4, Vector3(oeil.x, eau, oeil.z)); _passer(); _va(E.PLONGEE)
		E.GLISSE:
			var c: Array = R.chutes[idx]; var pe := (R.eau_y(s - 0.4) - R.eau_y(s + 0.4)) / 0.8
			glisse_v = clampf(glisse_v + (9.8 * pe * 0.62 - glisse_v * glisse_v * 0.035) * dt, 2.4, 8.5)
			s += glisse_v * dt / sqrt(1.0 + pe * pe); var cote := j.stick(0).x * 0.8 + 0.9 * sin((s - c[0]) * 0.33) * clampf(glisse_v / 6.0, 0, 1)
			oeil.x = lerpf(oeil.x, R.cx(s) + cote, 1.0 - exp(-4.0 * dt)); oeil.z = -s; oeil.y = lerpf(oeil.y, R.eau_y(s) + 0.72, 1.0 - exp(-9.0 * dt)); tunnel = 0.55
			for k in 2: j.vibrer(k, 0.12 + 0.05 * glisse_v, 0.02)
			if s > c[0] + c[2] - 0.5: vit = R.tangente(s) * glisse_v * 0.8 + Vector3.DOWN * 2.2; plouf.emit(0.8, Vector3(oeil.x, R.eau_y(s), oeil.z)); _passer(); _va(E.PLONGEE)
	# rotation par crans au stick droit (VR)
	if j.vr:
		var sx := j.stick(1).x
		if absf(sx) > 0.7 and not _tourne: _tourne = true; cap -= signf(sx) * deg_to_rad(30.0)
		elif absf(sx) < 0.3: _tourne = false
	j.tunnel = lerpf(j.tunnel, tunnel, 1.0 - exp(-6.0 * dt))
	j.placer(Transform3D(Basis(Vector3.UP, cap), oeil))
	_poser_mains()
var _tourne := false

func _passer() -> void: s_min = R.chutes[idx][0] + R.chutes[idx][2] + 0.6; idx += 1; cran = false
func _mloc(k: int) -> Vector3: return j.base.affine_inverse() * j.main_monde(k).origin

## Nager avec les bras : pousser l'eau vers l'arriere fait avancer.
func _brasse(dt: float) -> Vector3:
	var p := Vector3.ZERO
	for k in 2:
		var m := _mloc(k); var v: Vector3 = (m - main_avant[k]) / maxf(dt, 0.001); main_avant[k] = m
		if (j.base * m).y < R.eau_y(-oeil.z) + 0.08 and v.length() > 0.5 and v.length() < 9.0:
			var w := j.base.basis * Vector3(v.x, 0, v.z); p -= w * 1.5; j.vibrer(k, 0.10, 0.02)
	return p.limit_length(3.2)

func _poser_mains() -> void:
	for k in 2:
		var m: Node3D = mains[k]
		if j.vr:
			m.visible = true; var g := j.main_monde(k); m.global_transform = g * Formes.prise(k == 0)
			if (etat == E.RAPPEL or etat == E.ACCROCHE) and j.grip(k) > 0.5:
				# la main serree se pose sur la corde, a sa hauteur reelle
				var co := _corde(); var x := Vector3.UP * (1.0 if k == 0 else -1.0); var z := oeil + Vector3(-0.25 if k == 0 else 0.25, -0.5, 0) - Vector3(co.x, g.origin.y, co.z); z = Vector3(z.x, 0, z.z).normalized()
				m.global_transform = Transform3D(Basis(x, z.cross(x), z), Vector3(co.x, g.origin.y, co.z))
		else:
			m.visible = etat == E.RAPPEL or etat == E.ACCROCHE
			var sg := 1.0 if k == 1 else -1.0; var y := 0.12 * sg + (fposmod(oeil.y * sg * 0.9, 0.5) - 0.25) * 0.6
			m.global_transform = Transform3D(Basis(Vector3.DOWN, Vector3.LEFT * sg, Vector3.FORWARD).orthonormalized(), Vector3(_xr(mini(idx, R.chutes.size() - 1)), oeil.y - 0.28 + y, oeil.z - 0.33))
			if m.global_transform.basis.determinant() < 0: m.global_transform.basis = Basis(Vector3.DOWN, Vector3.RIGHT * sg, Vector3.BACK)

func _corde() -> Vector3: var q := mini(idx, R.chutes.size() - 1); return Vector3(_xr(q), 0.0, -(float(R.chutes[q][0]) - 0.15 + PORTEE + 0.45 + float(R.chutes[q][2])))

func progres() -> float: return clampf(-oeil.z / (R.longueur - 16.0), 0.0, 1.0)
