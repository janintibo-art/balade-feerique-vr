class_name Embarcation extends Node3D
## Kayak, canoe et raft : une petite physique de riviere, sans moteur physique, stable a 72-120 images/s.
signal choc(force: float)
signal envol()
signal retombee(force: float, ou: Vector3)
signal coup_de_pagaie(cote: int, force: float, ou: Vector3)

const PLONGEE := 0.34   # la coque ne s'enfonce pas davantage a la reception
const REGL := {
	"kayak": {"barre": 0.36, "oeil": 0.80, "siege": Vector3(0, 0, 0.18), "kf": 0.16, "kq": 0.10, "kl": 2.4, "pale": 3.2, "iner": 0.56, "amo": 2.0, "assist": 0.40, "rayon": 0.9, "dl": 1.7, "dw": 0.30},
	"canoe": {"barre": 0.50, "oeil": 0.98, "siege": Vector3(0, 0, 0.42), "kf": 0.18, "kq": 0.10, "kl": 2.2, "pale": 2.8, "iner": 0.30, "amo": 2.0, "assist": 0.70, "rayon": 1.0, "dl": 1.9, "dw": 0.40},
	"rafting": {"barre": 0.10, "oeil": 1.16, "siege": Vector3(0, 0, 0.34), "kf": 0.42, "kq": 0.10, "kl": 1.2, "pale": 1.45, "iner": 0.22, "amo": 1.7, "assist": 0.55, "rayon": 1.25, "dl": 1.4, "dw": 0.80},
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
var t_arrive := 0.0
var levier := 1.0   # les vrais gestes, plus courts que ceux du clavier, font tourner davantage
var fantome := 0.0
var bloque := 0.0
var s_bloque := 0.0
var t_choc := -1.0           # dernier choc signale contre un rocher
var extreme := false         # grandes vagues et chutes : le bateau peut quitter l'eau
var en_air := false
var t_air := 0.0
var tenu := false            # retenu au depart pendant le compte a rebours
var _eau_avant := INF
var gaz := 0.0               # conduite facile, 0 a 1 : avance de lui-meme vers la vitesse ALLURE, en plus du courant
var frein := 0.0             # conduite facile, 0 a 1 : retient le bateau par rapport a la rive
var aise := 1.0              # vrais gestes en conduite facile : chaque coup de pagaie porte davantage
var elan := 0.0              # vrais gestes en conduite facile : le bateau garde sa vitesse entre deux coups de pagaie
var souple := 1.0            # conduite facile : les coups de pagaie montres pendant qu'on appuie tournent le bateau mais ne le secouent plus
var biais := 0.0             # vrais gestes en conduite facile : de quel cote on pagaie le plus
const TOUR := {"kayak": 2.2, "canoe": 0.5, "rafting": 0.7}
const ALLURE := {"kayak": 2.6, "canoe": 2.4, "rafting": 2.2}
var gouverne := 0.0          # au clavier ou en mode repos : la pagaie sert aussi de gouvernail
var effort := 0.0            # 1 = le joueur pagaie, 0 = il se laisse porter
var _fmax := 5.0

func preparer(g: String, riv: Riviere, s0: float) -> void:
	genre = g; c = REGL[g]; R = riv; extreme = riv.cfg.get("extreme", false)
	if extreme: c = c.duplicate(); c.pale *= 1.30; c.iner *= {"kayak": 1.25, "canoe": 2.3, "rafting": 1.6}[g]; c.assist *= 1.8; _fmax = 6.0   # bateau plus vif pour viser les portes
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
	for r in R.rochers:   # entre ce rocher et la rive, la coque ne passe pas, ou avec moins d'un metre de jeu : elle est menee de l'autre cote (voir passage) ; avant, elle s'y coincait
		var e := R.ecart(r.x, r.y); var m := float(r.z) * 1.05 + float(c.rayon)
		if _libre(r.y, signf(e)) - absf(e) < m + 1.0: _ecueils.append(Vector3(r.y, absf(e) - m * 1.05, signf(e)))
	_poser()

var _bords := {}
var _libres := {}
var _ecueils := []
## Jusqu'ou le milieu du bateau peut s'ecarter de l'axe, d'un cote : 45 cm entre la coque et la rive, et jamais dans le pied d'une falaise, de la proue a la poupe.
func bord(s: float, cote: float) -> float:
	var i := floori(s); cote = 1.0 if cote > 0.0 else -1.0; return lerpf(_bord(i, cote), _bord(i + 1, cote), s - i)
## Calcule une fois par metre. La limite se resserre de 30 cm par metre au plus : le bateau glisse le long de la paroi qui s'avance, sans coup sec.
func _bord(i: int, cote: float) -> float:
	var cle := i * 2 + int(cote > 0.0)
	if not _bords.has(cle):
		var l := 99.0
		for d in range(-2, 17):
			var q := cle + d * 2
			if not _libres.has(q): _libres[q] = _libre(i + d, cote)
			l = minf(l, float(_libres[q]) + 0.30 * maxf(d - 2, 0.0))
		_bords[cle] = maxf(l, 0.2)
	return _bords[cle]
## Devant un ecueil, jusqu'ou s'ecarter de l'axe pour passer du bon cote ; « loin » = le chemin que le bateau aura fait d'ici la. Rien n'arrete le bateau ici : il est pousse doucement, en avance.
func passage(s: float, loin: float, cote: float) -> float:
	var l := 99.0
	for r: Vector3 in _ecueils: if r.z == cote and r.x > s - 2.0: l = minf(l, r.y + 0.30 * maxf(r.x - s - loin, 0.0))
	return l
func _libre(s: float, cote: float) -> float: return minf(R.demi_largeur(s) - 0.45, R.pied(s, cote, -0.10) - 0.15) - float(c.dw)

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
	if arrive: t_arrive += dt; W *= maxf(0.0, 1.0 - t_arrive * 0.4)
	var av := avant(); var dr := droite()
	if extreme: # la coque glisse vers ou pointe l'etrave : on va ou l'on regarde
		var t0 := R.tangente(s); var face := av.dot(t0); W += (av - t0 * face) * W.length() * 0.45 * clampf(face * 2.0, 0.0, 1.0)
	var acc := Vector3.ZERO; var couple := 0.0; var pousse := 0.0; var pagaie := 0.0; var tour := 0.0
	# --- resistance de l'eau
	var rel := vit - W
	var f := rel.dot(av); var l := rel.dot(dr)
	acc -= av * (f * c.kf + f * absf(f) * c.kq)
	acc -= dr * l * c.kl
	# --- pales
	for k in lames.size():
		var p: Vector3 = lames[k]
		var im := 0.0 if en_air else clampf(-(p.y - (0.18 if aise > 1.0 else 0.10)) / 0.24, 0.0, 1.0)   # en conduite facile, effleurer l'eau suffit
		var deb: float = immersion[k]
		if k < lames_avant.size():
			var v_loc: Vector3 = (p - lames_avant[k]) / dt
			if v_loc.length() < 14.0 and im > 0.0:
				var bras := b * Vector3(p.x, 0, p.z)
				var v_m := b * Vector3(v_loc.x, 0, v_loc.z) + vit + Vector3(rot * bras.z, 0, -rot * bras.x) - W
				var fa := v_m.dot(av); var la := v_m.dot(dr)
				var F := -(av * fa * absf(fa) + dr * la * absf(la) * 0.45) * float(c.pale) * im
				if aise > 1.0: F *= aise if fa < 0.0 else 0.25   # ramener la pale dans l'eau ne freine presque plus : la gachette est la pour cela
				F = F.limit_length(_fmax * aise)
				acc += F * souple; pousse += F.length(); var tire := clampf(v_loc.z * 0.9, 0.0, 1.0) * minf(im * 2.0, 1.0); pagaie += tire; tour += signf(p.x) * tire
				couple += (bras.z * F.x - bras.x * F.z) * float(c.iner) * levier
				if absf(fa) > 0.9 and im > 0.5 and deb <= 0.5: coup_de_pagaie.emit(k, clampf(absf(fa) / 3.0, 0.2, 1.0), pos + b * p)
		immersion[k] = im
	lames_avant = lames.duplicate()
	elan = lerpf(elan, clampf(pagaie, 0.0, 1.0), 1.0 - exp(-(5.0 if pagaie > elan else 0.6) * dt)) if aise > 1.0 else 0.0
	biais = lerpf(biais, tour, 1.0 - exp(-dt / 1.5)) if aise > 1.0 else 0.0; couple += biais * float(TOUR[genre])   # lance, le bateau suit presque la pale, qui ne le tournerait plus ; des coups alternes ne le font pas zigzaguer
	var allant := maxf(gaz, elan * 0.75)
	if allant > 0.0 and not arrive: acc += av * maxf(float(ALLURE[genre]) * allant - f, 0.0)
	if frein > 0.0: acc -= (vit * 2.5).limit_length(3.5) * frein * (1.0 - 0.7 * R.remous(s))   # dans les rapides, l'eau reste la plus forte
	# --- aide douce : la riviere aligne le bateau
	var cap_riv := atan2(-R.dcx(s + 6.0), 1.0)
	effort = lerpf(effort, clampf(pousse, 0.0, 1.0), 1.0 - exp(-(6.0 if pousse > 0.5 else 0.7) * dt))
	couple += wrapf(cap_riv - cap, -PI, PI) * float(c.assist) * assistance * (1.0 - 0.85 * effort if extreme else 1.0)
	# le stick tient la barre ; jamais a contre-courant : elle mollit en travers
	var dev := wrapf(cap - cap_riv, -PI, PI); couple -= gouverne * (1.5 if extreme else float(c.barre)) * clampf((1.15 + dev * signf(gouverne)) / 0.55, 0.0, 1.0)
	if extreme: # et la riviere redresse le bateau
		effort = maxf(effort, minf(absf(gouverne), 1.0))
		if absf(dev) > 0.95: couple -= signf(dev) * (absf(dev) - 0.95) * 3.5
	couple -= rot * float(c.amo)
	# --- berges : l'eau repousse doucement
	var e := R.ecart(pos.x, s); var lim := bord(s, signf(e)) - 0.10
	var tg := R.tangente(s); var lat := Vector3(-tg.z, 0, tg.x)
	var pres := clampf((absf(e) - lim * 0.72) / maxf(lim * 0.28, 0.1), 0.0, 1.5)
	acc -= lat * signf(e) * pres * pres * 2.4 * lerpf(0.5, 1.0, assistance)
	# ou sera le bateau dans un instant ? la rive qui s'avance et le rocher a contourner l'ecartent d'avance, sans coup sec
	var fuite := vit.dot(lat) * signf(e); var loin := maxf(vit.dot(tg), 0.0) * 0.7
	var trop := maxf(absf(e) + minf(fuite, 0.0) * 0.35 - bord(s + loin, signf(e)), absf(e) + fuite * 0.35 - passage(s, loin + 1.5, signf(e)))
	acc -= lat * signf(e) * clampf(trop * 12.0, 0.0, 25.0)
	# le nez glisse le long de la berge au lieu de s'y planter
	if av.dot(lat) * signf(e) > 0.0: couple += wrapf(cap_riv - cap, -PI, PI) * pres * 1.8
	# l'eau contourne les rochers et emporte le bateau avec elle
	var portee := 4.5 + (vit.length() * 0.7 if extreme else 0.0); var poussee := 3.4 * (1.0 + vit.length() * 0.20 if extreme else 1.0)
	for r in R.rochers:
		var dd := Vector3(pos.x - r.x, 0, pos.z + r.y); var dist := dd.length(); var pr := float(r.z) * 1.05 + float(c.rayon)
		if fantome <= 0.0 and dist < pr + portee and dist > 0.01 and dd.dot(tg) < pr * 0.6:
			# toujours du cote ou il y a la place de passer ; mais tout contre le rocher, du cote de la rive, il n'est plus pousse contre lui
			var er := R.ecart(r.x, r.y); var part := lerpf(clampf(1.0 - (e - er) * signf(er) / 1.2, 0.0, 1.0), 1.0, clampf((dist - pr - 1.0) * 0.5, 0.0, 1.0))
			acc -= lat * signf(er) * part * poussee * (1.0 - clampf((dist - pr) / portee, 0.0, 1.0))
	# jamais coince : apres 4 s sans avancer d'un metre, les rochers s'effacent un instant
	fantome = maxf(fantome - dt, 0.0)
	if arrive or tenu or frein > 0.1 or s < 4.0 or absf(s - s_bloque) > 1.0: s_bloque = s; bloque = 0.0
	else: bloque += dt
	if bloque > 4.0: fantome = 5.0; bloque = 0.0
	if en_air: acc = Vector3.ZERO; couple = wrapf(cap_riv - cap, -PI, PI) * 0.8 - rot * 1.4   # plus d'appui : le bateau file tout droit
	if tenu: acc = Vector3.ZERO; vit = Vector3.ZERO; couple = -rot * 2.0
	vit += acc * dt; rot = clampf(rot + couple * dt, -1.4, 1.4)
	pos.x += vit.x * dt; pos.z += vit.z * dt; cap = wrapf(cap + rot * dt, -PI, PI)
	s = -pos.z; e = R.ecart(pos.x, s); lim = bord(s, signf(e))
	if absf(e) > lim:
		var tt := sqrt(1.0 + pow(R.dcx(s), 2.0)); pos.x = R.cx(s) + signf(e) * lim * tt
		var vn := vit.dot(lat) * signf(e); var serre := clampf((absf(e) - lim) / dt - maxf(vn, 0.0), 0.0, 3.0)   # la rive se resserre : la vitesse suit
		vit -= lat * signf(e) * (maxf(vn, 0.0) * 1.25 + serre)
		if vn > 0.5: choc.emit(clampf(vn / 2.5, 0.15, 1.0))
	# le nez non plus n'entre pas dans la rive : il tourne, sans a-coup, pour glisser le long ; vers le large, le bateau tourne librement
	var vers := avant().dot(lat) * signf(e); var libre := clampf((bord(s + float(c.dl), signf(e)) + 0.20 - absf(e)) / float(c.dl), 0.06, 1.0)
	if vers > libre and avant().dot(tg) > 0.0: rot = lerpf(rot, signf(e) * minf((vers - libre) * 9.0, 1.4), 1.0 - exp(-14.0 * dt))
	var nez := avant(); var au_nez := float(c.dl) * 1.15 - float(c.dw)
	for r in ([] if fantome > 0.0 else R.rochers):
		for bout: float in [0.0, au_nez]:   # le bateau touche un rocher par son milieu ou par son nez : deux ronds
			var d := Vector2(pos.x + nez.x * bout - r.x, pos.z + nez.z * bout + r.y); var mini_ := float(r.z) * 1.05 + float(c.rayon if bout == 0.0 else c.dw)
			if d.length() < mini_ and d.length() > 0.001:
				var n2 := d.normalized(); var n3 := Vector3(n2.x, 0, n2.y); pos += n3 * (mini_ - d.length())
				var vn := -vit.dot(n3)
				if vn > 0.0:   # il tourne selon la force du choc ; appuye contre le rocher, plus de secousses ni de rafale de bruits
					vit += n3 * vn * 1.35; rot += signf(n3.dot(dr)) * -0.25 * minf(vn, 1.0)
					if vn > 0.4 and temps - t_choc > 0.4: t_choc = temps; choc.emit(clampf(vn / 2.5, 0.2, 1.0))
	# --- depart et arrivee
	if s < 2.0: pos.z = -2.0; vit.z = minf(vit.z, 0.0)
	if s > R.longueur - 12.0: arrive = true
	if arrive: vit = vit.lerp(Vector3.ZERO, clampf(dt * 0.8, 0, 1))
	# --- la coque suit les vagues
	var dl: float = c.dl; var dw: float = c.dw
	var ya := R.surface(pos.x + av.x * dl, pos.z + av.z * dl, temps); var yr := R.surface(pos.x - av.x * dl, pos.z - av.z * dl, temps)
	var yd := R.surface(pos.x + dr.x * dw, pos.z + dr.z * dw, temps); var yg := R.surface(pos.x - dr.x * dw, pos.z - dr.z * dw, temps)
	var cible := maxf((ya + yr + yd + yg) * 0.25, R.surface(pos.x, pos.z, temps) - 0.10) + 0.01   # au bord d'une chute, l'avant est dans le vide mais les yeux restent hors de l'eau
	if extreme: _vertical(dt, cible)
	else:
		v_y += ((cible - pos.y) * 46.0 - v_y * 9.0) * dt; pos.y += v_y * dt
		pos.y = clampf(pos.y, cible - 0.12, cible + 0.45)
	var but := Vector2(atan2(ya - yr, 2.0 * dl), atan2(yd - yg, 2.0 * dw) * 0.6 - l * 0.02)
	if extreme: but = Vector2(clampf(atan2(v_y, maxf(vit.length(), 2.0)) * 0.75 * clampf((pos.y - cible) / 4.5, 0.12, 1.0), -0.75, 0.35), assiette.y * 0.6) if en_air else Vector2(clampf(but.x, -0.60, 0.55), clampf(but.y, -0.40, 0.40))
	assiette = assiette.lerp(but, 1.0 - exp(-(8.0 if en_air else 5.0) * dt))   # l'etrave se releve juste avant l'impact
	_poser()

func _poser() -> void:
	global_position = pos; rotation = Vector3(0, cap, 0)
	if coque: coque.rotation = Vector3(assiette.x, 0, assiette.y)
	if sillage and R:
		var rel := (vit - R.courant(pos.x, -pos.z)).length()
		sillage.set_shader_parameter("force", clampf(rel * 0.75 - 0.15, 0.0, 1.0) * (1.0 - smoothstep(0.05, 0.25, maxf(R.remous(-pos.z), R.remous(-pos.z - 3.0)))))   # plat, il serait tranche net par les vagues

## Chute libre des que l'eau se derobe, plongeon et rebond a l'arrivee.
func _vertical(dt: float, eau: float) -> void:
	var v_eau := clampf((eau - _eau_avant) / dt, -14.0, 8.0) if _eau_avant < 1e8 else 0.0
	_eau_avant = eau
	if en_air:
		t_air += dt; v_y -= 9.0 * dt; pos.y += v_y * dt
		if pos.y <= eau:
			en_air = false; var f := clampf(-(v_y - maxf(v_eau, -4.0)) / 10.0, 0.0, 1.0); pos.y = eau; v_y *= 0.32
			# une grosse reception freine, jamais au point de laisser le bateau sans elan
			var v := vit.length(); if v > 0.1: vit *= maxf(lerpf(1.0, 0.72, clampf((t_air - 0.45) / 0.6, 0.0, 1.0)), minf(1.0, 0.8 * R.courant(pos.x, -pos.z).length() / v))
			if t_air > 0.22: retombee.emit(f, pos)
	else:
		v_y += clampf((eau - pos.y) * (46.0 + 260.0 * maxf(eau - pos.y, 0.0)) - (v_y - v_eau) * 9.0, -9.0, 90.0) * dt; pos.y += v_y * dt
		if pos.y > eau + 0.20:
			en_air = true; t_air = 0.0; v_y = minf(v_y, 1.9); envol.emit()   # une vague lance le bateau, sans l'envoyer au ciel
	if pos.y < eau - PLONGEE: pos.y = eau - PLONGEE; v_y = maxf(v_y, v_eau)

## Coup de pouce des portes de lumiere.
func pousser(v: float) -> void: vit += R.tangente(-pos.z) * v

func progres() -> float: return clampf(-pos.z / (R.longueur - 12.0), 0.0, 1.0)
