class_name Vie extends Node3D
## Tout ce qui vit : papillons, oiseaux, carpes de lumiere, lotus a eveiller, esprit-guide.
signal lotus_ouvert(n: int, total: int, ou: Vector3)
var monde: Monde
var R: Riviere
var cle := ""
var lotus: Array = []     # {n, mat, s, x, d, p, ouvert, o} ; d = de combien il s'est ecarte, p = de combien il a plonge
var bateau: Embarcation   # nul au menu et en canyoning
var carpe: ShaderMaterial
var ouverts := 0
var guide: Node3D
var guide_pos := Vector3.ZERO
var guide_t := 0.0
var viser := Vector3.ZERO   # prochaine porte de lumiere, en Extreme
var apres := Vector3.ZERO   # la porte d'apres
var rng := RandomNumberGenerator.new()

func preparer(m: Monde) -> void:
	monde = m; R = m.R; cle = m.cle; rng.seed = int(m.b.graine) + 3
	if monde.b.get("extreme", false): _oiseaux(); _guide(); return   # pas de fleurs fragiles dans les grands remous
	_papillons(); _oiseaux(); _carpes(); _lotus(); _guide()

func _multi(mesh: Mesh, mat: Material, pos: Vector3, coul: Array, fin: float) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = coul.size()
	for k in coul.size(): mm.set_instance_transform(k, Transform3D()); mm.set_instance_color(k, Color.WHITE); mm.set_instance_custom_data(k, coul[k])
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = mat; n.position = pos; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-30, -8, -30), Vector3(60, 16, 60)); n.visibility_range_end = fin; add_child(n)

static func _aile(envergure: float, long: float) -> ArrayMesh:
	var g := Geo.new()
	for s in [-1.0, 1.0]:
		var a := g.p(Vector3(0, 0, -long * 0.25), Vector3.UP, Vector2.ZERO, Color(0.35, 0.30, 0.35)); var b := g.p(Vector3(s * envergure, 0, -long * 0.75), Vector3.UP, Vector2.ZERO, Color(1, 1, 1))
		var c := g.p(Vector3(s * envergure * 0.86, 0, long * 0.10), Vector3.UP, Vector2.ZERO, Color(0.95, 0.9, 0.95)); var d := g.p(Vector3(s * envergure * 0.60, 0, long * 0.75), Vector3.UP, Vector2.ZERO, Color(0.8, 0.75, 0.85)); var e := g.p(Vector3(0, 0, long * 0.30), Vector3.UP, Vector2.ZERO, Color(0.35, 0.30, 0.35))
		g.tri(a, b, c); g.tri(a, c, e); g.tri(e, c, d)
	return g.maillage()

func _papillons() -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/ailes.gdshader"); m.set_shader_parameter("lueur", 0.7 if cle == "canoe" else 0.12)
	var q := _aile(0.075, 0.075); var cs: Array = monde.b.fleurs
	var n := 10 if Monde.mobile else 20
	for k in n:
		var s := R.longueur * (k + rng.randf()) / n; var cote := -1.0 if k % 2 == 0 else 1.0; var x := R.cx(s) + cote * (R.demi_largeur(s) + rng.randf_range(-1.5, 1.8)); var col := []
		for i in 6: var c: Color = cs[rng.randi() % cs.size()]; c.a = rng.randf(); col.append(c)
		_multi(q, m, Vector3(x, R.eau_y(s) + rng.randf_range(1.0, 1.8), -s), col, 38.0)

func _oiseaux() -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/ailes.gdshader"); m.set_shader_parameter("rayon", 26.0); m.set_shader_parameter("vitesse", 5.5); m.set_shader_parameter("battement", 4.2); m.set_shader_parameter("amplitude", 0.55); m.set_shader_parameter("bosse", 2.5); m.set_shader_parameter("lueur", 0.5 if cle == "canoe" else 0.18)
	var q := _aile(0.95, 0.55); var n := 5
	for k in n:
		var s := R.longueur * (k + 0.4) / n + 25.0; var col := []; var base := rng.randf()
		for i in 7: col.append(Color(0.98, 0.97, 1.0, base + 0.035 * i + rng.randf() * 0.012))
		_multi(q, m, Vector3(R.cx(s) + rng.randf_range(-12, 12), R.eau_y(s) + rng.randf_range(20, 32), -s), col, 260.0)

func _carpes() -> void:
	if cle == "rafting": return
	var g := Geo.new(); var prev := -1; var rangs := [Vector3(-0.293, 0.0, 0.5), Vector3(-0.288, 0.0115, 0.75), Vector3(-0.280, 0.018, 0.9), Vector3(-0.270, 0.0222, 1.0)]   # le museau, bien rond : place, demi-largeur, eclat
	for k in 11: rangs.append(Vector3(lerpf(-0.26, 0.22, k / 10.0), 0.055 * pow(sin(PI * (0.12 + k * 0.08)), 0.8), 1.0))
	for r: Vector3 in rangs:
		var z := r.x; var w := r.y; var i := g.v.size()
		g.p(Vector3(-w, 0, z), Vector3.UP, Vector2.ZERO, Color(1, 0.9, 0.85, 0.35)); g.p(Vector3(0, 0.02 * r.z, z), Vector3.UP, Vector2.ZERO, Color(1, 1, 1, r.z)); g.p(Vector3(w, 0, z), Vector3.UP, Vector2.ZERO, Color(1, 0.9, 0.85, 0.35))
		if prev >= 0: g.quad(prev, prev + 1, i + 1, i); g.quad(prev + 1, prev + 2, i + 2, i + 1)
		prev = i
	# nageoires et queue en eventail, qui partent du bord du corps : x, z, eclat
	for s in [-1.0, 1.0]:
		var av := g.p(Vector3(s * 0.053, 0, -0.085), Vector3.UP, Vector2.ZERO, Color(1, 1, 1, 0.55))
		_eventail(g, av, s, [Vector3(0.050, -0.118, 0.40), Vector3(0.088, -0.108, 0.30), Vector3(0.120, -0.080, 0.20), Vector3(0.134, -0.042, 0.14), Vector3(0.124, -0.008, 0.14), Vector3(0.094, 0.002, 0.22), Vector3(0.068, -0.022, 0.32), Vector3(0.054, -0.052, 0.40)])
		_eventail(g, prev + 1, s, [Vector3(0.018, 0.22, 0.35), Vector3(0.040, 0.262, 0.40), Vector3(0.072, 0.318, 0.28), Vector3(0.090, 0.372, 0.12), Vector3(0.064, 0.366, 0.14), Vector3(0.030, 0.326, 0.28), Vector3(0.0, 0.302, 0.40)])
	var m := ShaderMaterial.new(); carpe = m; m.shader = load("res://shaders/koi.gdshader"); m.render_priority = 2; m.set_shader_parameter("force", 0.95 if cle != "canoe" else 0.85 if Monde.mobile else 0.5)   # plus fort, la nuit les blanchit
	var pal := [Color(1.0, 0.52, 0.22), Color(1.0, 0.86, 0.62), Color(1.0, 0.36, 0.42)] if cle != "canoe" else [Color(0.35, 1.0, 0.92), Color(1.0, 0.68, 0.34), Color(0.78, 0.55, 1.0)]
	var nb := 9 if cle == "canoe" else 6; var mesh := g.maillage()
	for k in nb:
		var s := R.longueur * (k + 0.35) / nb; var col := []
		while R.remous(s) > 0.02 or R.eau_y(s - 6.0) - R.eau_y(s + 6.0) > 0.2: s -= 1.0   # en eau calme, et pas dans le vide au-dessus d'une chute
		for i in 9: var c: Color = pal[rng.randi() % 3]; c.a = rng.randf(); col.append(c)
		_multi(mesh, m, Vector3(R.cx(s), R.eau_y(s), -s), col, 60.0)

static func _eventail(g: Geo, centre: int, cote: float, pts: Array) -> void:
	var prec := -1
	for q: Vector3 in pts:
		var i := g.p(Vector3(cote * q.x, 0, q.y), Vector3.UP, Vector2.ZERO, Color(1, 1, 1, q.z))
		if prec >= 0: g.tri(centre, prec, i)
		prec = i

func _lotus() -> void:
	var g := Geo.new()
	for r in 3:
		var n := 5 + r * 2; var w := 0.075 + 0.015 * r
		for k in n:
			var a := TAU * (k + 0.5 * r) / n; var d := Vector2(cos(a), sin(a)); var st := g.v.size()
			for j in 6:
				var t := j / 5.0; var ww := w * pow(sin(PI * clampf(0.10 + 0.86 * t, 0, 1)), 0.75)
				for i in 3: g.p(Vector3(d.x, t, d.y), Vector3.UP, Vector2((i - 1) * ww, t), Color(t, r / 2.0, 0, 1))
			for j in 5:
				for i in 2: g.quad(st + j * 3 + i, st + j * 3 + i + 1, st + j * 3 + i + 4, st + j * 3 + i + 3)
	# UV2 = direction du petale
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = g.v; arr[Mesh.ARRAY_NORMAL] = g.n; arr[Mesh.ARRAY_TEX_UV] = g.u; arr[Mesh.ARRAY_COLOR] = g.c; arr[Mesh.ARRAY_INDEX] = g.i
	var u2 := PackedVector2Array(); for q in g.v: u2.append(Vector2(q.x, q.z))
	arr[Mesh.ARRAY_TEX_UV2] = u2
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); mesh.custom_aabb = AABB(Vector3(-0.6, -0.1, -0.6), Vector3(1.2, 0.8, 1.2))
	var feu := Geo.new(); var o := feu.p(Vector3.ZERO, Vector3.UP, Vector2.ZERO, Color(0.30, 0.62, 0.34))
	for k in 19:
		var a := TAU * k / 20.0 + 0.16; feu.p(Vector3(cos(a), 0.02 * sin(a * 6.0), sin(a)), Vector3.UP, Vector2.ZERO, Color(0.16, 0.44, 0.26))
		if k > 0: feu.tri(o, feu.v.size() - 2, feu.v.size() - 1)
	var mf := feu.maillage(); var matf := Formes.peinture(0.5); var pal := {"kayak": Color(1.0, 0.50, 0.70), "canoe": Color(0.45, 0.85, 1.0), "rafting": Color(1.0, 0.66, 0.24), "canyoning": Color(1.0, 0.55, 0.85)}
	var pas := 34.0 if cle != "canyoning" else 26.0; var s := 38.0 if cle != "canyoning" else 16.0; var i := 0
	while s < R.longueur - 30.0:
		var ok := true
		for c in R.chutes: if s > c[0] - 4.0 and s < c[0] + c[2] + 4.0: ok = false
		if ok:
			var x := R.cx(s) + 0.36 * R.demi_largeur(s) * sin(i * 1.9 + 0.6); var n := Node3D.new(); add_child(n)
			var m := ShaderMaterial.new(); m.shader = load("res://shaders/petale.gdshader"); m.set_shader_parameter("teinte", pal[cle])
			var fl := Formes.noeud(mesh, m, "Fleur", false); fl.scale = Vector3.ONE * 1.25; fl.visibility_range_end = 110.0; n.add_child(fl)
			for q in 3:
				var fe := Formes.noeud(mf, matf, "Feuille", false); fe.position = Vector3(cos(q * 2.1 + i) * 0.42, 0.015, sin(q * 2.1 + i) * 0.42); fe.rotation.y = q * 1.7 + i; fe.scale = Vector3.ONE * (0.26 + 0.07 * ((q + i) % 3)); fe.visibility_range_end = 70.0; n.add_child(fe)
			n.position = Vector3(x, R.eau_y(s), -s); lotus.append({"n": n, "mat": m, "s": s, "x": x, "d": Vector2.ZERO, "p": 0.0, "ouvert": false, "o": 0.0}); i += 1
		s += pas

func _gerbe(p: Vector3) -> void:
	var e := GPUParticles3D.new(); e.amount = 34; e.lifetime = 2.4; e.one_shot = true; e.explosiveness = 0.75; e.position = p + Vector3(0, 0.3, 0)
	var pm := ParticleProcessMaterial.new(); pm.direction = Vector3.UP; pm.spread = 60.0; pm.initial_velocity_min = 0.5; pm.initial_velocity_max = 1.9; pm.gravity = Vector3(0, -0.25, 0); pm.damping_min = 0.4; pm.damping_max = 0.9; pm.scale_min = 0.4; pm.scale_max = 1.5
	var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 1)); gr.set_color(1, Color(1, 1, 1, 0)); var gt := GradientTexture1D.new(); gt.gradient = gr; pm.color_ramp = gt; e.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(0.07, 0.07); q.material = _halo(Color(1.0, 0.86, 0.62), 1.6); e.draw_pass_1 = q; add_child(e); e.emitting = true; e.finished.connect(e.queue_free)

static func _halo(c: Color, f: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.albedo_texture = load("res://assets/halo.png"); m.albedo_color = Color(c.r * f, c.g * f, c.b * f, 1.0)
	m.vertex_color_use_as_albedo = true; m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.billboard_keep_scale = true; m.disable_fog = true; m.render_priority = 6; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _guide() -> void:
	guide = Node3D.new(); add_child(guide); var c := Color(1.0, 0.84, 0.50) if not monde.b.get("nuit", false) else Color(0.70, 1.0, 0.92)
	for e in [[0.16, 2.2], [0.62, 0.55]]:
		var q := QuadMesh.new(); q.size = Vector2(e[0], e[0]); var n := Formes.noeud(q, _halo(c, e[1]), "Halo", false); guide.add_child(n)
	var t := GPUParticles3D.new(); t.amount = 46; t.lifetime = 2.2; t.local_coords = false; var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 0.06; pm.gravity = Vector3(0, -0.10, 0); pm.initial_velocity_min = 0.02; pm.initial_velocity_max = 0.16; pm.spread = 180.0; pm.scale_min = 0.3; pm.scale_max = 1.2
	var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 0.9)); gr.set_color(1, Color(1, 1, 1, 0)); var gt := GradientTexture1D.new(); gt.gradient = gr; pm.color_ramp = gt; t.process_material = pm
	var q2 := QuadMesh.new(); q2.size = Vector2(0.055, 0.055); q2.material = _halo(c, 1.5); t.draw_pass_1 = q2; guide.add_child(t)
	if not Monde.mobile:
		var l := OmniLight3D.new(); l.light_color = c; l.light_energy = 1.6; l.omni_range = 9.0; l.shadow_enabled = false; guide.add_child(l)

## L'etrave (ou le nageur) pousse doucement les lotus de cote ; ils reviennent ensuite a leur place.
const COQUES := {"kayak": Vector2(0.34, 2.25), "canoe": Vector2(0.48, 2.52), "rafting": Vector2(1.08, 2.03)}   # demi-largeur, demi-longueur
func _ecarter(l: Dictionary, tete: Vector3, dt: float) -> void:
	var d: Vector2 = l.d; var ici := Vector2(l.x + d.x, d.y - l.s); var but := d * exp(-0.25 * dt); var fond := 0.0; var elan := 6.0
	var o := Vector2(bateau.pos.x, bateau.pos.z) if bateau else Vector2(tete.x, tete.z); var q := ici - o
	if bateau:
		var av := Vector2(bateau.avant().x, bateau.avant().z); var dr := Vector2(bateau.droite().x, bateau.droite().z); var c: Vector2 = COQUES[cle]
		var cote := q.dot(dr); var z := absf(q.dot(av)); var nez := 1.5 if cle == "rafting" else 0.8   # le raft est large jusqu'au bout
		var bord := 0.78 * smoothstep(c.y + 2.4, c.y + 0.5, z) + c.x * smoothstep(c.y + 0.7, nez, z)
		if absf(cote) < bord: but = d + dr * ((bord if cote >= 0.0 else -bord) - cote)
		# trop vite pour s'ecarter : il passe sous la coque et remonte derriere
		elan = maxf(elan, bateau.vit.length())
		if z < c.y + 0.6 and absf(cote) < c.x * smoothstep(c.y + 0.7, nez, z) + 0.35: fond = 0.7
	elif q.length() < 1.2 and tete.y - R.eau_y(l.s) < 2.2: but = d + (q.normalized() if q.length() > 0.01 else Vector2.RIGHT) * (1.2 - q.length())
	l.d = d.move_toward(but, elan * dt); l.p = move_toward(l.p, fond, (elan if fond > 0.0 else 1.5) * dt)

func actualiser(dt: float, joueur_pos: Vector3, avance: float) -> void:
	guide_t += dt; var s := -joueur_pos.z + avance
	var but := Vector3(R.cx(s) + sin(guide_t * 0.55) * 1.7, R.eau_y(s) + 1.75 + 0.45 * sin(guide_t * 0.9), -s + cos(guide_t * 0.4) * 1.4)
	if viser != Vector3.ZERO and joueur_pos.distance_to(viser) < 40.0:
		# vers la porte, puis au-dela vers la suivante : jamais arrete sur le passage
		var d := joueur_pos.distance_to(viser); var suite := (apres if apres != Vector3.ZERO else viser + R.tangente(-viser.z) * 30.0) - viser
		but = (joueur_pos.lerp(viser, avance / d) if d > avance else viser + suite.limit_length(avance - d)) + Vector3(0.0, 0.5 + 0.2 * sin(guide_t * 2.0), 0.0)
	if guide_pos == Vector3.ZERO: guide_pos = but
	guide_pos = guide_pos.lerp(but, 1.0 - exp(-2.2 * dt)); guide.global_position = guide_pos
	if carpe:   # aucune carpe sous la coque, ni dans les yeux du nageur
		var ici := Transform3D(Basis(), joueur_pos); var taille := Vector3.ONE * 0.5
		if bateau: var c: Vector2 = COQUES[cle]; ici = bateau.coque.global_transform; taille = Vector3(c.x, 2.0, c.y)
		carpe.set_shader_parameter("coque", ici.scaled_local(taille).affine_inverse())
	for l in lotus:
		var ds := absf(float(l.s) + joueur_pos.z)
		if ds > 90.0: continue
		if ds < 12.0: _ecarter(l, joueur_pos, dt)
		var n: Node3D = l.n; n.position = Vector3(l.x + l.d.x, R.surface(l.x + l.d.x, -l.s + l.d.y, monde.temps) + 0.02 - l.p, -l.s + l.d.y); n.rotation = Vector3(sin(monde.temps * 0.9 + l.s) * 0.05, l.s, cos(monde.temps * 0.8 + l.s) * 0.05)
		if not l.ouvert and Vector2(joueur_pos.x - l.x, joueur_pos.z + l.s).length() < 6.5:
			l.ouvert = true; ouverts += 1; _gerbe(n.position); lotus_ouvert.emit(ouverts, lotus.size(), n.global_position)
		if l.ouvert and l.o < 1.0:
			l.o = minf(l.o + dt / 1.8, 1.0); var o: float = l.o; (l.mat as ShaderMaterial).set_shader_parameter("ouverture", 1.0 - pow(1.0 - o, 3.0) + 0.10 * sin(o * PI))
