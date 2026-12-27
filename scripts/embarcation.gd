class_name Embarcation extends Node3D
## Kayak, canoe et raft : une petite physique de riviere, sans moteur physique, stable a 72-120 images/s.
signal choc(force: float)
signal coup_de_pagaie(cote: int, force: float, ou: Vector3)

const REGL := {
	"kayak": {"oeil": 0.80, "siege": Vector3(0, 0, 0.18), "kf": 0.16, "kq": 0.10, "kl": 2.4, "pale": 3.2, "iner": 0.56, "amo": 2.0, "assist": 0.40, "rayon": 0.9, "dl": 1.7, "dw": 0.30},
	"canoe": {"oeil": 0.98, "siege": Vector3(0, 0, 0.42), "kf": 0.18, "kq": 0.10, "kl": 2.2, "pale": 2.8, "iner": 0.30, "amo": 2.0, "assist": 0.70, "rayon": 1.0, "dl": 1.9, "dw": 0.40},
	"rafting": {"oeil": 1.16, "siege": Vector3(0, 0, 0.34), "kf": 0.42, "kq": 0.10, "kl": 1.2, "pale": 1.45, "iner": 0.22, "amo": 1.7, "assist": 0.55, "rayon": 1.25, "dl": 1.4, "dw": 0.80},
}
var genre := "kayak"
var c: Dictionary
var R: Riviere
var pos := Vector3.ZERO      # x, y, z monde
var vit := Vector3.ZERO      # horizontale
var cap := 0.0
var rot := 0.0
var assiette := Vector2.ZERO # tangage, roulis
var v_y := 0.0
var temps := 0.0
var assistance := 1.0
var coque: Node3D
var sillage: ShaderMaterial
var lames_avant: Array = []
var immersion := [0.0, 0.0]
var arrive := false
var fantome := 0.0
var bloque := 0.0

func preparer(g: String, riv: Riviere, s0: float) -> void:
	genre = g; c = REGL[g]; R = riv
	match g:
		"kayak": coque = Formes.kayak()
		"canoe": coque = Formes.canoe()
		_: coque = Formes.raft()
	add_child(coque)
	var q := PlaneMesh.new(); q.size = Vector2(5.5, 8.0) if g != "rafting" else Vector2(8.0, 9.0); q.subdivide_depth = 8; q.subdivide_width = 4
	sillage = ShaderMaterial.new(); sillage.shader = load("res://shaders/sillage.gdshader"); sillage.set_shader_parameter("bruit", load("res://assets/bruit.png")); sillage.render_priority = 2
	var n := Formes.noeud(q, sillage, "Sillage", false); n.position = Vector3(0, 0.06, q.size.y * 0.5 - (2.1 if g != "rafting" else 1.7)); add_child(n)
	pos = Vector3(R.cx(s0), 0, -s0); pos.y = R.surface(pos.x, pos.z, 0.0)
	cap = atan2(-R.dcx(s0), 1.0); vit = R.courant(pos.x, s0) * 0.6
	_poser()

func avant() -> Vector3: return Vector3(-sin(cap), 0, -cos(cap))
func droite() -> Vector3: return Vector3(cos(cap), 0, -sin(cap))
func yeux() -> Transform3D:
	var b := Basis(Vector3.UP, cap)
	return Transform3D(b, pos + b * (c.siege as Vector3) + Vector3(0, c.oeil, 0))

## lames : positions des pales dans le repere du bateau (cap seul), eau a y ~ 0.
func avancer(dt: float, lames: Array) -> void:
	temps += dt
	var s := -pos.z
	var b := Basis(Vector3.UP, cap)
	var W := R.courant(pos.x, s)
	var av := avant(); var dr := droite()
	var acc := Vector3.ZERO; var couple := 0.0
	# --- resistance de l'eau
	var rel := vit - W
	var f := rel.dot(av); var l := rel.dot(dr)
	acc -= av * (f * c.kf + f * absf(f) * c.kq)
	acc -= dr * l * c.kl
	# --- pales
	for k in lames.size():
		var p: Vector3 = lames[k]
		var im := clampf(-(p.y - 0.10) / 0.24, 0.0, 1.0)
		var deb: float = immersion[k]
		if k < lames_avant.size():
			var v_loc: Vector3 = (p - lames_avant[k]) / dt
			if v_loc.length() < 14.0 and im > 0.0:
				var bras := b * Vector3(p.x, 0, p.z)
				var v_m := b * Vector3(v_loc.x, 0, v_loc.z) + vit + Vector3(rot * bras.z, 0, -rot * bras.x) - W
				var fa := v_m.dot(av); var la := v_m.dot(dr)
				var F := -(av * fa * absf(fa) + dr * la * absf(la) * 0.45) * float(c.pale) * im
				F = F.limit_length(5.0)
				acc += F
				couple += (bras.z * F.x - bras.x * F.z) * float(c.iner)
				if absf(fa) > 0.9 and im > 0.5 and deb <= 0.5: coup_de_pagaie.emit(k, clampf(absf(fa) / 3.0, 0.2, 1.0), pos + b * p)
		immersion[k] = im
	lames_avant = lames.duplicate()
	# --- aide douce : la riviere aligne le bateau
	var cap_riv := atan2(-R.dcx(s + 6.0), 1.0)
	couple += wrapf(cap_riv - cap, -PI, PI) * float(c.assist) * assistance
	couple -= rot * float(c.amo)
	# --- berges : l'eau repousse doucement
	var hw := R.demi_largeur(s); var e := R.ecart(pos.x, s); var lim := hw - float(c.dw) - 0.55
	var tg := R.tangente(s); var lat := Vector3(-tg.z, 0, tg.x)
	var bord := clampf((absf(e) - lim * 0.72) / maxf(lim * 0.28, 0.1), 0.0, 1.5)
	acc -= lat * signf(e) * bord * bord * 2.4 * lerpf(0.5, 1.0, assistance)
	# le nez glisse le long de la berge au lieu de s'y planter
	if av.dot(lat) * signf(e) > 0.0: couple += wrapf(cap_riv - cap, -PI, PI) * bord * 1.8
	# l'eau contourne les rochers et emporte le bateau avec elle
	for r in R.rochers:
		var dd := Vector3(pos.x - r.x, 0, pos.z + r.y); var dist := dd.length(); var pr := float(r.z) * 1.05 + float(c.rayon)
		if fantome <= 0.0 and dist < pr + 4.5 and dist > 0.01 and dd.dot(tg) < pr * 0.6:
			# toujours du cote ou il y a la place de passer
			acc -= lat * signf(R.ecart(r.x, r.y)) * 3.4 * (1.0 - clampf((dist - pr) / 4.5, 0.0, 1.0))
	# jamais coince : apres 4 s sans avancer dans le courant, les rochers s'effacent un instant
	fantome = maxf(fantome - dt, 0.0)
	bloque = bloque + dt if vit.length() < 0.25 and not arrive and s > 4.0 else 0.0
	if bloque > 4.0: fantome = 5.0; bloque = 0.0
	vit += acc * dt; rot = clampf(rot + couple * dt, -1.4, 1.4)
	pos.x += vit.x * dt; pos.z += vit.z * dt; cap = wrapf(cap + rot * dt, -PI, PI)
	s = -pos.z; e = R.ecart(pos.x, s); hw = R.demi_largeur(s); lim = hw - float(c.dw) - 0.45
	if absf(e) > lim:
		var tt := sqrt(1.0 + pow(R.dcx(s), 2.0)); pos.x = R.cx(s) + signf(e) * lim * tt
		var vn := vit.dot(lat) * signf(e)
		if vn > 0.0:
			vit -= lat * signf(e) * vn * 1.25
			if vn > 0.5: choc.emit(clampf(vn / 2.5, 0.15, 1.0))
	for r in ([] if fantome > 0.0 else R.rochers):
		var d := Vector2(pos.x - r.x, pos.z + r.y); var mini_ := float(r.z) * 1.05 + float(c.rayon)
		if d.length() < mini_ and d.length() > 0.001:
			var n2 := d.normalized(); var n3 := Vector3(n2.x, 0, n2.y); pos.x = r.x + n2.x * mini_; pos.z = -r.y + n2.y * mini_
			var vn := -vit.dot(n3)
			if vn > 0.0:
				vit += n3 * vn * 1.35; rot += signf(n3.dot(dr)) * -0.25
				if vn > 0.4: choc.emit(clampf(vn / 2.5, 0.2, 1.0))
	# --- depart et arrivee
	if s < 2.0: pos.z = -2.0; vit.z = minf(vit.z, 0.0)
	if s > R.longueur - 12.0: arrive = true
	if arrive: vit = vit.lerp(Vector3.ZERO, clampf(dt * 0.8, 0, 1))
	# --- la coque suit les vagues
	var dl: float = c.dl; var dw: float = c.dw
	var ya := R.surface(pos.x + av.x * dl, pos.z + av.z * dl, temps); var yr := R.surface(pos.x - av.x * dl, pos.z - av.z * dl, temps)
	var yd := R.surface(pos.x + dr.x * dw, pos.z + dr.z * dw, temps); var yg := R.surface(pos.x - dr.x * dw, pos.z - dr.z * dw, temps)
	var cible := (ya + yr + yd + yg) * 0.25 + 0.01
	v_y += ((cible - pos.y) * 46.0 - v_y * 9.0) * dt; pos.y += v_y * dt
	pos.y = clampf(pos.y, cible - 0.12, cible + 0.45)
	var but := Vector2(atan2(ya - yr, 2.0 * dl), atan2(yd - yg, 2.0 * dw) * 0.6 - l * 0.02)
	assiette = assiette.lerp(but, 1.0 - exp(-5.0 * dt))
	_poser()

func _poser() -> void:
	global_position = pos; rotation = Vector3(0, cap, 0)
	if coque: coque.rotation = Vector3(assiette.x, 0, assiette.y)
	if sillage and R:
		var rel := (vit - R.courant(pos.x, -pos.z)).length()
		sillage.set_shader_parameter("force", clampf(rel * 0.75 - 0.15, 0.0, 1.0))

func progres() -> float: return clampf(-pos.z / (R.longueur - 12.0), 0.0, 1.0)
